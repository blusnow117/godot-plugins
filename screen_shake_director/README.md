# Screen Shake Director

电影级屏幕震动系统，为游戏添加震撼的视觉反馈。

## 功能特性

- ✨ **7种预设震动**: explosion, earthquake, footstep, heartbeat, hit, ui_error, dramatic
- 🎯 **一键调用**: `ScreenShake.play("explosion")`
- 🔧 **完全自定义**: 强度、持续时间、频率、衰减曲线、旋转
- 📦 **队列系统**: 自动排队，连续震动不冲突
- 🎬 **震动发射器**: 可视化节点，放置即可触发

## 快速开始

### 1. 启用插件
项目 → 项目设置 → 插件 → 启用 Screen Shake Director

### 2. 设置相机
将你的 Camera2D 添加到 "cameras" 组，或手动设置：
```gdscript
ScreenShake.setup($Camera2D)
```

### 3. 触发震动
```gdscript
# 使用预设
ScreenShake.play("explosion")

# 自定义强度倍数
ScreenShake.play("hit", 2.0)

# 完全自定义
ScreenShake.shake(10.0, 0.5, 30.0, 3.0, 0.2)
# 参数: 强度, 持续时间, 频率, 衰减, 旋转

# 立即震动（跳过队列）
ScreenShake.shake_now(8.0, 0.3)

# 停止所有震动
ScreenShake.stop_all()
```

## 预设参数

| 预设 | 强度 | 持续 | 频率 | 衰减 | 旋转 | 用途 |
|------|------|------|------|------|------|------|
| explosion | 12.0 | 0.4s | 40 | 2.5 | 0.15 | 大型爆炸 |
| earthquake | 8.0 | 1.0s | 20 | 1.2 | 0.08 | 地震效果 |
| footstep | 3.0 | 0.15s | 60 | 4.0 | 0.02 | 巨大脚步 |
| heartbeat | 2.0 | 0.1s | 80 | 5.0 | 0.0 | 心跳紧张 |
| hit | 6.0 | 0.12s | 50 | 6.0 | 0.1 | 受击反馈 |
| ui_error | 2.0 | 0.08s | 100 | 8.0 | 0.0 | UI错误提示 |
| dramatic | 20.0 | 0.8s | 30 | 2.0 | 0.25 | 戏剧性时刻 |

## 使用 ShakeEmitter 节点

1. 添加 `ShakeEmitter` 节点到场景
2. 在检查器中选择预设
3. 勾选 `Trigger On Ready` 在场景加载时触发
4. 或通过代码调用 `emitter.trigger()`

## API 参考

### 信号
- `shake_started(preset_name)` - 震动开始时触发
- `shake_ended` - 震动结束时触发

### 方法
- `setup(camera)` - 设置目标相机
- `play(preset, mult)` - 使用预设震动
- `shake(intensity, duration, frequency, decay, rotation)` - 自定义震动
- `shake_now(intensity, duration)` - 立即震动（跳过队列）
- `stop_all()` - 停止所有震动
- `is_shaking()` - 是否正在震动
- `get_presets()` - 获取预设列表
- `add_preset(name, config)` - 添加自定义预设

## 许可证
MIT License