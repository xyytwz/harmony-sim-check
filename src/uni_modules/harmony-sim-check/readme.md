# harmony-sim-check

鸿蒙 HarmonyOS Next 端一键登录前置判定。**纯同步 API**，提供两个能力：`hasActiveSim()` 检测是否插卡（**零权限**），`hasCellularData()` 检测默认网络是否走蜂窝数据（仅需 normal 级 `GET_NETWORK_INFO`）。任一不满足时直接跳过 univerify、切验证码登录，避免用户在授权页永远等不出来。

## 为什么需要它

HarmonyOS Next 上的 univerify 一键登录靠**运营商蜂窝网关**反查本机号码，因此有两个「拿不到号 → SDK 静默挂死」的坑：

1. **无 SIM 卡**：`univerifyManager.login()` 后授权页起不来，既不回调 `success` 也不回调 `fail`，业务只能靠看门狗超时兜底，用户白等 10 秒以上才知道改用验证码。→ 用 `hasActiveSim()` 提前分流。
2. **有卡但 WiFi 抢占默认网络**（1.1.0 新增覆盖）：卡插着、网也通，但默认网络路由是 WiFi，蜂窝网关同样取不到本机号，univerify 一样挂到 SDK ~10s 超时——这正是「明明有卡却还是超时」的场景，`hasActiveSim()` 判不出来。→ 用 `hasCellularData()` 补上这一层。

本插件在发起 `login` 之前做这两次同步判定，把「等 10 秒」变成「0 毫秒」，同时刻意把权限需求降到最低（插卡判定完全零权限，蜂窝判定仅需一个装即授予、无运行期弹窗的 normal 权限）。

## 特性

- **插卡判定零权限**：`hasActiveSim` 底层 `sim.hasSimCardSync` 在 HarmonyOS SDK 声明中标注 `@since 10` 且**无 `@permission` 约束**，只用它时宿主应用**不需要**在 `module.json5` 声明任何电话类权限，也就无需为上架审核补权限用途说明。
- **蜂窝判定仅需一个 normal 权限**：`hasCellularData` 底层 `connection.getDefaultNetSync` / `getNetCapabilitiesSync` 需要 `ohos.permission.GET_NETWORK_INFO`，但它是 **normal 级、system_grant**——声明即装即授予，**无运行期弹窗、无 ACL、不涉及敏感权限审核**。若不接受这个权限，可只用 `hasActiveSim`，或自行以别的方式判网。
- **纯同步**：两个 API 都直接返回 `boolean`，无回调、无 Promise，不引入异步时序问题。
- **不采集任何订阅者标识**：只读插卡状态与网络承载类型，不读号码、运营商、IMSI/ICCID。
- **双卡兼容**：逐卡槽独立探测，单卡设备查询越界卡槽抛错时不会误吞另一卡槽的插卡事实。

## 环境要求

| 项 | 要求 |
|---|---|
| HBuilderX / uni-app | ≥ 4.31 |
| HBuilderX / uni-app x | ≥ 4.61（1.2.0 起支持，仅鸿蒙端） |
| HarmonyOS API | ≥ 12（`compatibleSdkVersion` 为 `5.0.0(12)` 即可） |
| 端 | 仅 `APP-HARMONY`（uni-app 与 uni-app x 通用） |

## 快速开始

> ⚠️ **必读**：本插件只提供 `app-harmony` 端实现。前端 import **必须**用 `#ifdef APP-HARMONY` 条件编译包裹，否则在安卓 / iOS / H5 / 小程序端会在 import 阶段直接编译失败。uni-app 与 uni-app x（≥ 4.61）工程接入方式相同，下方示例同样适用于 `.uvue` 页面的 `<script setup>`。

```vue
<script setup>
// #ifdef APP-HARMONY
import { hasActiveSim, hasCellularData } from '@/uni_modules/harmony-sim-check';
// #endif

function oneclickLogin() {
  // #ifdef APP-HARMONY
  // 用 hasCellularData 时宿主需在 module.json5 声明 ohos.permission.GET_NETWORK_INFO
  if (!hasActiveSim() || !hasCellularData()) {
    uni.showToast({ title: '请用移动数据或手机号验证码登录', icon: 'none' });
    // 切到验证码登录分支
    return;
  }
  // #endif

  doUniverifyLogin();
}
</script>
```

## API

### hasActiveSim(): boolean

检测设备当前是否存在至少一张可用 SIM 卡。同步返回。

| 返回值 | 含义 |
|---|---|
| `true` | 任一卡槽已插卡；**或**卡槽状态完全不可查询（fail-open 放行） |
| `false` | 明确探测到所有卡槽均未插卡 |

### hasCellularData(): boolean

检测设备当前默认网络承载是否为蜂窝数据（移动数据）。同步返回。**需要宿主声明 `ohos.permission.GET_NETWORK_INFO`**（normal 级、system_grant，声明即装即授予、无运行期弹窗）。

| 返回值 | 含义 |
|---|---|
| `true` | 默认网络走蜂窝；**或**网络能力查询失败（fail-open 放行） |
| `false` | 明确探测到默认网络非蜂窝（典型为 WiFi 抢占），一键登录大概率取不到本机号 |

> 一键登录真正需要的是「有卡 **且** 走蜂窝」，所以推荐 `hasActiveSim() && hasCellularData()` 一起判断，任一为 `false` 就分流到验证码登录。

## 失败语义（务必理解）

这个 API 只在「明确检测到无卡」时返回 `false`，其余一切不确定情况一律返回 `true`：

- 卡槽 0 或卡槽 1 任一确认插卡 → `true`
- 两个卡槽都查询失败（API 不可用、权限异常等）→ `true`（放行）
- 一个卡槽查询失败、另一个确认未插卡 → `false`

**为什么是 fail-open 而不是 fail-close**：误判成「无卡」会让有 SIM 卡的真实用户彻底失去一键登录入口，这是功能性事故；而误判成「有卡」最多是让无卡用户退回原本「等 SDK 超时」的行为，不引入新故障。两种错误的代价不对等，所以不确定时一律放行。

`hasCellularData` 同理：只有「明确探测到默认网络是蜂窝之外的承载」才返回 `false`；`getDefaultNetSync` / `getNetCapabilitiesSync` 抛异常（无网络、API 不可用、权限未声明等）一律返回 `true` 放行。因为误判成「无蜂窝」会把开着移动数据的正常用户也踢出一键登录，代价同样高于退回原超时行为。

## 关于逐卡槽容错

`hasSimCardSync(slotId)` 在 `slotId` 超出设备实际支持的卡槽数量时会抛 `8300001`。如果对外层做一次整体 `try/catch`，那么**单卡设备**探测 slot1 抛出的异常，会连带把 slot0 已插卡的事实一起吞掉，直接得出「无卡」的错误结论。因此插件对每个卡槽单独做三态探测（`1` 插卡 / `0` 未插卡 / `-1` 查询失败），再做聚合判定。

## 典型集成：给 univerify 加前置闸门

```ts
// #ifdef APP-HARMONY
import { hasActiveSim, hasCellularData } from '@/uni_modules/harmony-sim-check';
// #endif

const doLogin = () => univerifyManager.login({ /* ... */ });

// #ifdef APP-HARMONY
// hasCellularData 需宿主 module.json5 声明 ohos.permission.GET_NETWORK_INFO（normal 级）
if (!hasActiveSim()) {
  uni.hideLoading();
  uni.showToast({ title: '未检测到 SIM 卡，请使用手机号验证码登录', icon: 'none', duration: 3000 });
  setTimeout(() => toggleLoginType(LoginType.MOBILE), 1500);
  return;
}
if (!hasCellularData()) {
  uni.hideLoading();
  uni.showToast({ title: '请关闭 WiFi 或开启移动数据后使用一键登录', icon: 'none', duration: 3000 });
  setTimeout(() => toggleLoginType(LoginType.MOBILE), 1500);
  return;
}
// #endif

doLogin();
```

## 真机验证

在两台 HarmonyOS Next 真机上验证（探测逻辑：`hasSimCardSync` 逐卡槽三态 + fail-open 聚合）：

| 设备 | SIM 状态 | 判定 |
|---|---|---|
| 无卡真机（nova 12） | 两卡槽均未插卡 | `false` |
| 有卡真机 | 至少一个卡槽插卡 | `true` |

`hasSimCardSync` 是同步本地查询、无网络往返，单次判定在毫秒级返回，可安全放在登录前的同步路径上。无卡设备接入本判定后立即分流到验证码登录，免去原先 univerify 无回调时最长约 10 秒的看门狗等待。

`hasCellularData` 在同一台有卡真机上验证（探测逻辑：默认网络 `bearerTypes` 是否含 `BEARER_CELLULAR` + fail-open）：

| 网络状态 | 默认网络承载 | 判定 | 一键登录表现 |
|---|---|---|---|
| 只开移动数据（关 WiFi） | 蜂窝 | `true` | 正常弹授权页 |
| WiFi + 移动数据同开，路由走 WiFi | WiFi | `false` | 未接入本判定前会挂 ~10s 超时，接入后立即分流 |

即「有卡但 WiFi 抢占默认网络」时 `hasActiveSim` 仍为 `true`、`hasCellularData` 为 `false`，两者叠加才能拦住这类超时，这正是 1.1.0 补 `hasCellularData` 的动机。

上述能力已于 uni-app x（HBuilderX 5.38 蒸汽模式）鸿蒙真机回归通过：`.uvue` 页面 `#ifdef APP-HARMONY` 包裹 import 后，两 API 同步返回与 uni-app 端行为一致，插件代码零改动兼容 uni-app x。

## 使用限制

- 模拟器、平板等**物理上没有 SIM 卡槽**的设备上，查询行为依机型而异，可能返回未插卡也可能查询失败；后者会按 fail-open 返回 `true`。若你的业务需要在这类设备上强制判定为无卡，请自行结合设备类型判断，不要指望本 API 区分「无卡槽」与「有卡槽但未插卡」。
- 飞行模式不影响本 API 结果——它读的是插卡状态，不是网络状态。
- 返回 `true` 只说明「卡槽里有卡」，不代表运营商取号一定成功（欠费、未开通认证服务等仍会让 univerify 失败），因此业务侧的 `fail` 回调和超时兜底**都要保留**，本插件是优化项而不是替代品。
- `hasCellularData` 读的是**系统默认网络承载**，不是「移动数据开关有没有打开」。个别机型 WiFi 与蜂窝并存时默认路由仍可能是蜂窝，此时返回 `true` 属正常。它也不保证蜂窝一定能连通运营商网关（数据欠费、APN 异常等仍会失败），故 `fail` 回调与超时兜底同样要保留。
- 使用 `hasCellularData` 前请确认宿主 `module.json5` 已声明 `ohos.permission.GET_NETWORK_INFO`；未声明时底层 API 会抛异常，本 API 按 fail-open 返回 `true`（等于不拦），不会崩，但也就失去了分流效果。

## 接入后建议自测

1. 插入 SIM 卡，调用应返回 `true`，一键登录正常弹授权页。
2. 拔掉全部 SIM 卡，调用应返回 `false`，业务立即分流到验证码登录。
3. 双卡机型只留一张卡，确认仍返回 `true`（验证逐卡槽容错没把有卡事实吞掉）。
4. 插卡后只开移动数据（关 WiFi），`hasCellularData()` 应返回 `true`，一键登录正常弹授权页。
5. 插卡后连 WiFi 并让路由走 WiFi，`hasCellularData()` 应返回 `false`，业务立即分流到验证码登录（这正是它相对 `hasActiveSim` 的增量）。记得先在宿主 `module.json5` 声明 `GET_NETWORK_INFO`。
