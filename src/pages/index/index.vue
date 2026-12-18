<template>
  <view class="page">
    <view class="card">
      <view class="title">harmony-sim-check</view>
      <view class="subtitle">一键登录前置判定 · 插卡零权限 + 蜂窝数据（需 GET_NETWORK_INFO）</view>
    </view>

    <view class="card">
      <view class="row">
        <text class="label">hasActiveSim()</text>
        <text class="value" :class="resultClass">{{ resultText }}</text>
      </view>
      <view class="row">
        <text class="label">hasCellularData()</text>
        <text class="value" :class="cellClass">{{ cellText }}</text>
      </view>
      <view class="row">
        <text class="label">当前端</text>
        <text class="value">{{ platformText }}</text>
      </view>
      <button class="btn" @click="check">重新检测</button>
    </view>

    <view class="card">
      <view class="hint">
        判定语义：仅当明确探测到所有卡槽均未插卡时 hasActiveSim 返回 false；仅当默认网络明确非蜂窝
        （如 WiFi 抢占）时 hasCellularData 返回 false；状态不可查询时均按 fail-open 返回 true。
      </view>
      <view class="hint">
        真机验证建议：插卡且只开移动数据应显示「有卡 / 蜂窝」；拔掉全部卡显示「无卡」；插卡但连 WiFi
        让路由走 WiFi 时，蜂窝应显示「非蜂窝」——这正是一键登录会挂 ~10s 超时的场景。
      </view>
      <view class="hint">
        注意：hasCellularData 需宿主在 module.json5 声明 ohos.permission.GET_NETWORK_INFO（normal 级、装即授予）。
      </view>
    </view>
  </view>
</template>

<script setup>
import { ref, computed } from 'vue';

// #ifdef APP-HARMONY
import { hasActiveSim, hasCellularData } from '@/uni_modules/harmony-sim-check';
// #endif

const checked = ref(false);
const hasSim = ref(false);
const hasCell = ref(false);

const platformText = computed(() => {
  // #ifdef APP-HARMONY
  return 'APP-HARMONY';
  // #endif
  // #ifdef APP-PLUS
  return 'APP-PLUS';
  // #endif
  // #ifdef H5
  return 'H5';
  // #endif
  return '其他端（本插件仅提供 app-harmony 实现）';
});

const resultText = computed(() => {
  // #ifndef APP-HARMONY
  return '本端不支持';
  // #endif
  // #ifdef APP-HARMONY
  if (!checked.value) return '未检测';
  return hasSim.value ? '有卡 (true)' : '无卡 (false)';
  // #endif
});

const resultClass = computed(() => {
  // #ifdef APP-HARMONY
  if (!checked.value) return 'muted';
  return hasSim.value ? 'ok' : 'warn';
  // #endif
  return 'muted';
});

const cellText = computed(() => {
  // #ifndef APP-HARMONY
  return '本端不支持';
  // #endif
  // #ifdef APP-HARMONY
  if (!checked.value) return '未检测';
  return hasCell.value ? '蜂窝 (true)' : '非蜂窝 (false)';
  // #endif
});

const cellClass = computed(() => {
  // #ifdef APP-HARMONY
  if (!checked.value) return 'muted';
  return hasCell.value ? 'ok' : 'warn';
  // #endif
  return 'muted';
});

function check() {
  // #ifdef APP-HARMONY
  hasSim.value = hasActiveSim();
  hasCell.value = hasCellularData();
  checked.value = true;
  // #endif
  // #ifndef APP-HARMONY
  uni.showToast({ title: '本插件仅在鸿蒙端生效', icon: 'none' });
  // #endif
}

check();
</script>

<style scoped>
.page {
  padding: 24rpx;
}
.card {
  background: #ffffff;
  border-radius: 16rpx;
  padding: 28rpx;
  margin-bottom: 24rpx;
}
.title {
  font-size: 34rpx;
  font-weight: 600;
}
.subtitle {
  margin-top: 8rpx;
  font-size: 24rpx;
  color: #888888;
}
.row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 14rpx 0;
  font-size: 28rpx;
}
.label {
  color: #555555;
}
.value {
  font-weight: 600;
}
.value.ok {
  color: #17a06b;
}
.value.warn {
  color: #e64340;
}
.value.muted {
  color: #999999;
}
.btn {
  margin-top: 20rpx;
  background: #17a06b;
  color: #ffffff;
  font-size: 28rpx;
  border-radius: 10rpx;
}
.hint {
  font-size: 24rpx;
  color: #777777;
  line-height: 1.7;
  margin-bottom: 14rpx;
}
</style>
