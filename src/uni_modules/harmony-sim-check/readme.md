# harmony-sim-check

鸿蒙 HarmonyOS Next 端 SIM 卡插卡状态检测。**纯同步 API、零权限**，主要给「手机号一键登录」做前置判定：无卡时直接跳过 univerify、切验证码登录，避免用户在授权页永远等不出来。

## 为什么需要它

HarmonyOS Next 上的 univerify 一键登录在**无 SIM 卡**设备上不是「报错返回」，而是**静默挂死**：运营商取号拿不到结果，SDK 既不回调 `success` 也不回调 `fail`（实测表现为 `operatorType: 0` 后一直无响应）。业务侧只能靠看门狗超时兜底，用户白等 10 秒以上才知道要改用验证码。

本插件在发起 `login` 之前先做一次同步插卡判定，无卡直接分流到验证码登录，把「等 10 秒」变成「0 毫秒」，同时避开为一个检测动作去申请电话类权限。

## 特性

- **零权限**：底层 `sim.hasSimCardSync` 在 HarmonyOS SDK 声明中标注 `@since 10` 且**无 `@permission` 约束**，宿主应用**不需要**在 `module.json5` 声明 `GET_TELEPHONY_STATE` 等任何电话类权限，也就无需为上架审核补权限用途说明。
- **纯同步**：直接返回 `boolean`，无回调、无 Promise，不引入异步时序问题。
- **不采集任何订阅者标识**：只读插卡状态，不读号码、运营商、IMSI/ICCID。
- **双卡兼容**：逐卡槽独立探测，单卡设备查询越界卡槽抛错时不会误吞另一卡槽的插卡事实。

## 环境要求

| 项 | 要求 |
|---|---|
| HBuilderX / uni-app | ≥ 4.31 |
| HarmonyOS API | ≥ 12（`compatibleSdkVersion` 为 `5.0.0(12)` 即可） |
| 端 | 仅 `APP-HARMONY`（uni-app，非 uni-app x） |

## 快速开始

> ⚠️ **必读**：本插件只提供 `app-harmony` 端实现。前端 import **必须**用 `#ifdef APP-HARMONY` 条件编译包裹，否则在安卓 / iOS / H5 / 小程序端会在 import 阶段直接编译失败。

```vue
<script setup>
// #ifdef APP-HARMONY
import { hasActiveSim } from '@/uni_modules/harmony-sim-check';
// #endif

function oneclickLogin() {
  // #ifdef APP-HARMONY
  if (!hasActiveSim()) {
    uni.showToast({ title: '未检测到 SIM 卡，请使用验证码登录', icon: 'none' });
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

## 失败语义（务必理解）

这个 API 只在「明确检测到无卡」时返回 `false`，其余一切不确定情况一律返回 `true`：

- 卡槽 0 或卡槽 1 任一确认插卡 → `true`
- 两个卡槽都查询失败（API 不可用、权限异常等）→ `true`（放行）
- 一个卡槽查询失败、另一个确认未插卡 → `false`

**为什么是 fail-open 而不是 fail-close**：误判成「无卡」会让有 SIM 卡的真实用户彻底失去一键登录入口，这是功能性事故；而误判成「有卡」最多是让无卡用户退回原本「等 SDK 超时」的行为，不引入新故障。两种错误的代价不对等，所以不确定时一律放行。

## 关于逐卡槽容错

`hasSimCardSync(slotId)` 在 `slotId` 超出设备实际支持的卡槽数量时会抛 `8300001`。如果对外层做一次整体 `try/catch`，那么**单卡设备**探测 slot1 抛出的异常，会连带把 slot0 已插卡的事实一起吞掉，直接得出「无卡」的错误结论。因此插件对每个卡槽单独做三态探测（`1` 插卡 / `0` 未插卡 / `-1` 查询失败），再做聚合判定。

## 典型集成：给 univerify 加前置闸门

```ts
// #ifdef APP-HARMONY
import { hasActiveSim } from '@/uni_modules/harmony-sim-check';
// #endif

const doLogin = () => univerifyManager.login({ /* ... */ });

// #ifdef APP-HARMONY
if (!hasActiveSim()) {
  uni.hideLoading();
  uni.showToast({ title: '未检测到 SIM 卡，请使用手机号验证码登录', icon: 'none', duration: 3000 });
  setTimeout(() => toggleLoginType(LoginType.MOBILE), 1500);
  return;
}
// #endif

doLogin();
```

## 实测行为

以下数据来自相同探测逻辑（`hasSimCardSync` 逐卡槽三态 + fail-open 聚合）在两台 HarmonyOS Next 真机的验证，用于说明该 API 的实际可用性与耗时量级：

| 设备 | SIM 状态 | 探测结果 | 判定 | 调用到返回 |
|---|---|---|---|---|
| 无卡机型 | 两卡槽均未插卡 | `slot0=0 slot1=0` | `false` | 约 13 ms |
| 双卡机型 | 两卡槽均插卡 | `slot0=1 slot1=1` | `true` | 约 14 ms |

无卡设备在接入该判定前需要等满 10 秒看门狗才能切到验证码登录，接入后为同步立即分流。

## 使用限制

- 模拟器、平板等**物理上没有 SIM 卡槽**的设备上，查询行为依机型而异，可能返回未插卡也可能查询失败；后者会按 fail-open 返回 `true`。若你的业务需要在这类设备上强制判定为无卡，请自行结合设备类型判断，不要指望本 API 区分「无卡槽」与「有卡槽但未插卡」。
- 飞行模式不影响本 API 结果——它读的是插卡状态，不是网络状态。
- 返回 `true` 只说明「卡槽里有卡」，不代表运营商取号一定成功（欠费、未开通认证服务等仍会让 univerify 失败），因此业务侧的 `fail` 回调和超时兜底**都要保留**，本插件是优化项而不是替代品。

## 接入后建议自测

1. 插入 SIM 卡，调用应返回 `true`，一键登录正常弹授权页。
2. 拔掉全部 SIM 卡，调用应返回 `false`，业务立即分流到验证码登录。
3. 双卡机型只留一张卡，确认仍返回 `true`（验证逐卡槽容错没把有卡事实吞掉）。
