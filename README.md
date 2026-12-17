# harmony-sim-check

DCloud 插件市场 uni_modules 插件：**鸿蒙 HarmonyOS Next 端 SIM 卡插卡检测，零权限、纯同步**。

本仓库是该插件的**主工程**，同时也是可直接编译运行的 uni-app demo 工程（对应市场「完整项目示例」栏）。

## 解决什么问题

HarmonyOS Next 上的 univerify 手机号一键登录，在**无 SIM 卡**设备上不会报错返回，而是**静默挂死**：运营商取号拿不到结果，SDK 既不回调 `success` 也不回调 `fail`。业务侧只能靠超时看门狗兜底，用户要白等十秒以上才知道该改用验证码登录。

本插件在发起 `login` 之前做一次同步插卡判定，无卡立即分流到验证码登录。

```ts
// #ifdef APP-HARMONY
import { hasActiveSim } from '@/uni_modules/harmony-sim-check';
// #endif

// #ifdef APP-HARMONY
if (!hasActiveSim()) {
  uni.showToast({ title: '未检测到 SIM 卡，请使用验证码登录', icon: 'none' });
  return;
}
// #endif
```

> 插件只提供 `app-harmony` 实现，import **必须**用 `#ifdef APP-HARMONY` 包裹，否则其它端在 import 阶段即编译失败。

完整说明（失败语义、逐卡槽容错、使用限制、自测清单）见 [`src/uni_modules/harmony-sim-check/readme.md`](src/uni_modules/harmony-sim-check/readme.md)。

## 零权限的依据

底层 API 是 `@kit.TelephonyKit` 的 `sim.hasSimCardSync(slotId)`，在 HarmonyOS SDK 声明中标注 `@since 10` 且**没有 `@permission` 注解**。因此宿主应用无需在 `module.json5` 声明 `GET_TELEPHONY_STATE` 等电话类权限，也不涉及上架审核的权限用途说明。

注意 `sim` 只从 `@kit.TelephonyKit` 导出，**不存在** `@kit.CoreTelephonyKit`；后者写错会直接编译失败。

## 目录结构

```
harmony-sim-check/
├── src/
│   ├── manifest.json / pages.json / App.vue / main.ts
│   ├── pages/index/index.vue              demo 测试页
│   └── uni_modules/harmony-sim-check/     ← 插件本体（唯一修改入口）
│       ├── package.json                   市场元数据
│       ├── readme.md                      插件文档
│       ├── changelog.md
│       └── utssdk/
│           ├── interface.uts              对外类型定义
│           └── app-harmony/index.uts      鸿蒙实现
├── scripts/pack-release.ps1               生成脱敏发布副本（必含文件校验 + 敏感扫描）
└── release/                               发布出口，不入库
```

## 开发与发布

本仓库遵循 `DcloudPlugin/插件发布规则.md`，核心两条：

1. **`src/uni_modules/harmony-sim-check/` 是唯一修改入口**，禁止直接改 `release/` 副本（重跑打包会被整个覆盖）。
2. **每次改完源头必须立即重跑打包脚本**，再从 `release/` 副本发布——历史上曾因漏跑导致发布方仍是旧元数据，被市场校验连续拒绝。

```powershell
# 本地跑 demo（需先 npm install）
npm install
npm run dev:app-harmony        # 或 HBuilderX 打开后运行到鸿蒙

# 生成脱敏发布副本（不产出 zip）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\pack-release.ps1
```

脚本只做三件事，**打包与上传全部交给 HBuilderX**：

1. robocopy 拷出 `release/harmony-sim-check/` 干净副本（排除 `node_modules` / `dist` / `unpackage` / `scripts` 及 lock 文件，并清掉根级内部笔记 md）；
2. 校验插件必含文件（`package.json` / `readme.md` / `changelog.md` / `utssdk/interface.uts` / `utssdk/app-harmony/index.uts`），缺一项即中止；
3. 全量敏感扫描（本地证书路径、`certpath` / `storePassword` / `keyPassword`、MAC、SN 等），**命中即中止出包**。

同时会删除 `release/` 下历史遗留的 `*.zip`，避免旧包被误传。

发布：**HBuilderX 右键 `release/harmony-sim-check/src/uni_modules/harmony-sim-check` →「发布到插件市场」**。不要用 HBuilderX 打开 release 副本**运行**，那会重新注入本机签名配置、破坏脱敏。

## 环境要求

| 项 | 要求 |
|---|---|
| HBuilderX / uni-app | ≥ 4.31 |
| HarmonyOS API | ≥ 12 |
| 端 | 仅 `APP-HARMONY` |
