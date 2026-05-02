# Notification Toast

游戏内通知吐司系统，为游戏提供优雅的消息提示界面。

## 功能特性

- 🎨 **多种预设样式**: info, success, warning, error, achievement
- 📝 **一键调用**: `Toast.success("完成！")`
- 📦 **队列管理**: 自动排队，避免重叠
- 🎬 **流畅动画**: 入场/出场动效，点击关闭
- 🎯 **自定义位置**: 顶部/底部，左/中/右
- 🔔 **信号支持**: 完整的事件回调

## 快速开始

### 1. 启用插件
项目 → 项目设置 → 插件 → 启用 Notification Toast

### 2. 显示通知
```gdscript
# 使用快捷方法
Toast.info("提示信息")
Toast.success("操作成功！")
Toast.warning("请注意！")
Toast.error("发生错误！")
Toast.achievement("获得成就：新手入门")

# 自定义持续时间（秒）
Toast.success("保存成功！", 5.0)

# 核心方法
Toast.show("自定义消息", Toast.ToastType.SUCCESS)

# 自定义颜色
Toast.show_custom(
    "特殊奖励！", 
    Color("#e74c3c"),  # 背景色
    Color("#fff"),      # 文字色
    "🎁",               # 图标
    4.0                 # 持续时间
)

# 立即显示（跳过队列）
Toast.show_now("紧急通知！", Toast.ToastType.ERROR)

# 清除所有
Toast.clear_all()
```

### 3. 信号监听
```gdscript
Toast.toast_shown.connect(func(msg, type):
    print("显示通知: %s" % msg)
)

Toast.toast_hidden.connect(func(msg):
    print("通知消失: %s" % msg)
)

Toast.queue_changed.connect(func(count):
    print("队列中还有 %d 条通知" % count)
)
```

## 预设样式

| 类型 | 图标 | 颜色 | 默认时长 |
|------|------|------|----------|
| info | ℹ | #3498db 蓝色 | 3秒 |
| success | ✓ | #2ecc71 绿色 | 3秒 |
| warning | ⚠ | #f39c12 橙色 | 4秒 |
| error | ✗ | #e74c3c 红色 | 5秒 |
| achievement | 🏆 | #9b59b6 紫色 | 4秒 |

## 配置选项

```gdscript
# 最大同时显示数量
Toast.max_visible = 3

# 默认持续时间
Toast.default_duration = 3.0

# 动画时长
Toast.animation_duration = 0.3

# 垂直间距
Toast.vertical_spacing = 10.0

# 边距
Toast.margin = Vector2(20, 20)
```

## 使用 ToastContainer 节点

如果需要自定义吐司显示位置：

1. 添加 `ToastContainer` 节点到场景
2. 设置 `anchor_position` 属性
3. 勾选 `use_as_primary`

## API 参考

### 枚举
- `ToastType.INFO`
- `ToastType.SUCCESS`
- `ToastType.WARNING`
- `ToastType.ERROR`
- `ToastType.ACHIEVEMENT`
- `ToastType.CUSTOM`

### 方法
| 方法 | 说明 |
|------|------|
| `info(msg, duration)` | 显示信息 |
| `success(msg, duration)` | 显示成功 |
| `warning(msg, duration)` | 显示警告 |
| `error(msg, duration)` | 显示错误 |
| `achievement(msg, duration)` | 显示成就 |
| `show(msg, type, duration)` | 核心显示方法 |
| `show_custom(msg, bg, text, icon, duration)` | 自定义样式 |
| `show_now(msg, type)` | 立即显示 |
| `clear_all()` | 清除所有 |
| `get_queue_count()` | 获取队列数量 |
| `get_active_count()` | 获取活动数量 |
| `get_stats()` | 获取统计 |

## 许可证
MIT License