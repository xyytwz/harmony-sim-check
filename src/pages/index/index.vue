<template>
  <view class="page">
    <view class="card">
      <view class="title">harmony-sim-check</view>
      <view class="subtitle">零权限 · 同步检测 SIM 插卡状态</view>
    </view>

    <view class="card">
      <view class="row">
        <text class="label">hasActiveSim()</text>
        <text class="value" :class="resultClass">{{ resultText }}</text>
      </view>
      <view class="row">
        <text class="label">当前端</text>
        <text class="value">{{ platformText }}</text>
      </view>
      <button class="btn" @click="check">重新检测</button>
    </view>

    <view class="card">
      <view class="hint">
        判定语义：仅当明确探测到所有卡槽均未插卡时返回 false；卡槽状态不可查询时按
        fail-open 返回 true，避免误判导致有卡用户失去一键登录入口。
      </view>
      <view class="hint">
        真机验证建议：插卡应显示「有卡」；拔掉全部卡应显示「无卡」；双卡机型只留一张卡仍应显示「有卡」。
      </view>
    </view>
  </view>
</template>

<script setup>
import { ref, computed } from 'vue';

// #ifdef APP-HARMONY
import { hasActiveSim } from '@/uni_modules/harmony-sim-check';
// #endif

const checked = ref(false);
const hasSim = ref(false);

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

function check() {
  // #ifdef APP-HARMONY
  hasSim.value = hasActiveSim();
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
