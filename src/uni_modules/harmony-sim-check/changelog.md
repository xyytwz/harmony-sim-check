## 1.0.0（首发）

- 新增 `hasActiveSim(): boolean`，同步检测 HarmonyOS Next 设备是否插入 SIM 卡
- 基于 `@kit.TelephonyKit` 的 `sim.hasSimCardSync`，该 API 无 `@permission` 约束，宿主应用零权限接入
- 逐卡槽三态探测（插卡 / 未插卡 / 查询失败），规避单卡设备探测越界卡槽抛 `8300001` 时误吞另一卡槽的插卡事实
- 不确定状态采用 fail-open 语义，防止误判无卡导致有卡用户失去一键登录入口
- 附带 uni-app demo 工程，可直接编译到鸿蒙真机验证返回值
