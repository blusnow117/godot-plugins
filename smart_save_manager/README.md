# Smart Save Manager

智能存档系统，一行代码搞定游戏存档，支持多槽位、自动存档和缩略图。

## 功能特性

- 💾 **一行代码存读档**: `SaveManager.save("slot_1")`, `SaveManager.load("slot_1")`
- 📁 **多槽位管理**: 最多10个存档槽位，带元数据查看
- ⏱️ **自动存档**: 可配置间隔的自动保存
- 🖼️ **存档缩略图**: 自动截取当前画面作为存档预览
- 🔐 **数据加密**: 可选 XOR 加密保护存档数据
- 🧩 **可存档对象**: SaveableObject 基类，继承即用
- ⏰ **游戏时长记录**: 自动统计并格式化显示

## 快速开始

### 1. 启用插件
项目 → 项目设置 → 插件 → 启用 Smart Save Manager

### 2. 注册存档数据
```gdscript
# 注册需要存档的数据（带默认值）
SaveManager.register_data("player_hp", 100)
SaveManager.register_data("player_pos", Vector2.ZERO)
SaveManager.register_data("coins", 0)
SaveManager.register_data("level", 1)
SaveManager.register_data("inventory", [])

# 批量注册
SaveManager.register_data_bulk({
    "player_hp": 100,
    "player_pos": Vector2.ZERO,
    "coins": 0,
    "level": 1
})
```

### 3. 保存和读取
```gdscript
# 更新数据
SaveManager.set_data("player_hp", 75)
SaveManager.set_data("coins", 150)

# 保存到槽位
SaveManager.save("slot_1")

# 从槽位读取
SaveManager.load("slot_1")

# 获取数据
var hp = SaveManager.get_data("player_hp")  # 75
var coins = SaveManager.get_data("coins")   # 150
```

### 4. 存档管理
```gdscript
# 检查存档是否存在
if SaveManager.has_slot("slot_1"):
    SaveManager.load("slot_1")

# 获取所有存档的元数据
var slots = SaveManager.get_all_slots_metadata()
for slot_info in slots:
    print("槽位: %s, 时间: %s, 时长: %s" % [
        slot_info.slot, slot_info.timestamp, slot_info.play_time_formatted
    ])

# 删除存档
SaveManager.delete_slot("slot_1")

# 游戏时长
print(SaveManager.get_play_time_formatted())  # "00:05:32"
```

## 使用 SaveableObject 基类

对于需要自动存读档的对象，继承 `SaveableObject`：

```gdscript
extends SaveableObject

@export var health: int = 100
@export var coins: int = 0

func get_save_data() -> Dictionary:
    return {
        "health": health,
        "coins": coins,
        "position": global_position
    }

func apply_load_data(data: Dictionary) -> void:
    health = data.get("health", 100)
    coins = data.get("coins", 0)
    global_position = data.get("position", Vector2.ZERO)
```

## API 参考

### 信号
- `save_completed(slot)` - 保存完成
- `load_completed(slot)` - 读取完成
- `delete_completed(slot)` - 删除完成
- `auto_save_performed(slot)` - 自动存档执行

### 方法
| 方法 | 说明 |
|------|------|
| `register_data(key, default)` | 注册存档数据 |
| `register_data_bulk(data)` | 批量注册 |
| `set_data(key, value)` | 设置数据值 |
| `get_data(key, default)` | 获取数据值 |
| `save(slot)` | 保存到槽位 |
| `load(slot)` | 从槽位读取 |
| `delete_slot(slot)` | 删除存档 |
| `has_slot(slot)` | 检查存档是否存在 |
| `get_all_slots_metadata()` | 获取所有存档元数据 |
| `set_auto_save(enabled, interval)` | 设置自动存档 |

## 许可证
MIT License