## 1.2.0

- 声明支持 uni-app x 鸿蒙端（需 HBuilderX ≥ 4.61），已经 uni-app x 蒸汽模式工程鸿蒙真机回归通过；插件实现代码无改动，`hasActiveSim()` / `hasCellularData()` 在 uni-app x 的 `.uvue` 页面接入方式与 uni-app 一致，import 仍须用 `#ifdef APP-HARMONY` 包裹

## 1.1.1

- 插件功能无任何变更；优化插件标题，突出「一键登录 / univerify / 挂死」等问题关键词，便于遇到同类问题的开发者检索命中

## 1.1.0

- 新增 `hasCellularData(): boolean`，同步检测默认网络承载是否为蜂窝数据（移动数据）
- 覆盖「明明插了卡，一键登录仍 ~10s 超时」的场景：WiFi 抢占默认网络时运营商蜂窝网关取不到本机号，`hasActiveSim` 判不出来，需叠加本判定；推荐 `hasActiveSim() && hasCellularData()` 一起作前置闸门
- 基于 `@ohos.net.connection` 的 `getDefaultNetSync` + `getNetCapabilitiesSync`，读 `bearerTypes` 是否含 `NetBearType.BEARER_CELLULAR`
- 该 API 依赖 `ohos.permission.GET_NETWORK_INFO`（normal 级、system_grant，声明即装即授予、无运行期弹窗、无 ACL）；`hasActiveSim` 仍保持零权限，不用蜂窝判定则宿主无需任何权限
- 沿用 fail-open 语义：网络能力查询异常时返回 `true` 放行，不因探测自挂错杀一键登录
- demo 工程补充蜂窝数据判定按钮，可真机分别验证「插卡 / 移动数据」两种返回值

## 1.0.0（首发）

- 新增 `hasActiveSim(): boolean`，同步检测 HarmonyOS Next 设备是否插入 SIM 卡
- 基于 `@kit.TelephonyKit` 的 `sim.hasSimCardSync`，该 API 无 `@permission` 约束，宿主应用零权限接入
- 逐卡槽三态探测（插卡 / 未插卡 / 查询失败），规避单卡设备探测越界卡槽抛 `8300001` 时误吞另一卡槽的插卡事实
- 不确定状态采用 fail-open 语义，防止误判无卡导致有卡用户失去一键登录入口
- 附带 uni-app demo 工程，可直接编译到鸿蒙真机验证返回值
