# harmony-sim-check marketplace release packaging (desensitized sample project).
#
# Builds a clean copy of this uni-app project under release\<name> that is safe to
# publish straight from HBuilderX (right-click the plugin dir -> publish to plugin
# marketplace). No zip is produced: HBuilderX packages the copy itself.
#
# Strips build/IDE/dependency dirs and root-level internal notes (*.md except
# README.md). Does NOT auto-rewrite src/manifest.json: if HBuilderX re-injected
# signingConfigs / passwords / a local path into the copy, the sensitive scan FAILS
# the build so a human strips it (keeps the "preserve manifest formatting" rule).
#
# NOTE: keep this file ASCII-only. PowerShell 5.1 reads a BOM-less file as GBK;
# non-ASCII literals then swallow quotes and the script silently does nothing.
#
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\pack-release.ps1
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$root      = Split-Path $PSScriptRoot -Parent
$projName  = 'harmony-sim-check'
$id        = 'harmony-sim-check'
$pluginRel = Join-Path 'src' (Join-Path 'uni_modules' $id)
# internal dev dirs (native workspace copies, tooling) must not ship in the sample
$excludeDirs  = @('unpackage', '.hbuilderx', 'node_modules', 'dist', '.qoder', '.git', 'scripts', 'release')
$excludeFiles = @('package-lock.json', 'pnpm-lock.yaml', 'yarn.lock')

$pkgPath = Join-Path $root (Join-Path $pluginRel 'package.json')
if (-not (Test-Path $pkgPath)) { throw ('plugin package.json not found: ' + $pkgPath) }
$pkgRaw = [System.IO.File]::ReadAllText($pkgPath, [System.Text.Encoding]::UTF8)
$ver = [regex]::Match($pkgRaw, '"version":\s*"([^"]+)"').Groups[1].Value
if (-not $ver) { throw 'version not found in plugin package.json' }
Write-Output ('project=' + $projName + ' id=' + $id + ' version=' + $ver)

$release = Join-Path $root 'release'
$dest    = Join-Path $release $projName
New-Item -ItemType Directory -Force -Path $release | Out-Null
if (Test-Path $dest) {
    Get-ChildItem $dest -Recurse -Force -Directory | Where-Object { $_.LinkType } | ForEach-Object { [System.IO.Directory]::Delete($_.FullName) }
    try { Remove-Item $dest -Recurse -Force -ErrorAction Stop }
    catch { $dest = Join-Path $release ($projName + '-' + (Get-Date -Format 'yyyyMMddHHmmss')); Write-Output ('dest locked, using ' + $dest) }
}
# bare names so robocopy /XD prunes these at ANY depth
$xd = $excludeDirs
robocopy $root $dest /E /XJ /R:1 /W:1 /XD $xd /XF $excludeFiles /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -gt 7) { throw ('robocopy failed exit=' + $LASTEXITCODE) }

Get-ChildItem $dest -File -Filter *.md | Where-Object { $_.Name -ne 'README.md' } | ForEach-Object {
    Write-Output ('strip note: ' + $_.Name); Remove-Item $_.FullName -Force
}

# pure UTS plugin: no native-integration template (unlike harmony-splash-mask, the
# SIM probe needs no WindowStage and no host-side hand merge).
$required = @('package.json', 'readme.md', 'changelog.md', 'utssdk\interface.uts', 'utssdk\app-harmony\index.uts')
foreach ($r in $required) {
    $rp = Join-Path $dest (Join-Path $pluginRel $r)
    if (-not (Test-Path $rp)) { throw ('MISSING plugin file in release copy: ' + $r) }
}

# HBuilderX publishes the release copy directly, so nothing is zipped here.
# Remove zips left over by older runs of this script (pre-HBuilderX flow), otherwise
# a stale package can be picked up for the web-upload path.
Get-ChildItem $release -File -Filter '*.zip' -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Output ('strip stale zip: ' + $_.Name); Remove-Item $_.FullName -Force
}

$patterns = @(
    '[A-Za-z]:\\Users\\',
    'agc-certs',
    '\.ohos\\',
    'certpath\s*[:=]',
    'storeFile\s*[:=]',
    'storePassword\s*[:=]',
    'keyPassword\s*[:=]',
    '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}',
    'SN-[0-9A-Za-z]{6,}',
    'appfreeze-'
)
$scanFiles = @(Get-ChildItem $dest -Recurse -File -Include *.uts, *.ts, *.js, *.vue, *.json, *.json5, *.md, *.html, *.css, *.scss, *.ets, *.ps1 | Where-Object { $_.Name -notmatch 'lock' -and $_.Name -notmatch '\.min\.' })
$hits = @()
$prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
if ($scanFiles.Count -gt 0) {
    foreach ($p in $patterns) {
        $found = Select-String -Path $scanFiles.FullName -Pattern $p -ErrorAction SilentlyContinue
        foreach ($m in $found) { if ("$m" -notmatch 'allow-sensitive') { $hits += "$m" } }
    }
}
$ErrorActionPreference = $prev

Write-Output ('---- sensitive scan: ' + $scanFiles.Count + ' files, hits=' + $hits.Count + ' ----')
foreach ($h in $hits) { $l = "$h"; if ($l.Length -gt 160) { $l = $l.Substring(0,160)+' ...' }; Write-Output ('  ' + $l) }
if ($hits.Count -gt 0) { throw ('SENSITIVE data found in release copy - strip before upload') }

Write-Output ('RELEASE copy ready (publish it from HBuilderX): ' + $dest)
Write-Output 'ALL CHECKS PASSED'
