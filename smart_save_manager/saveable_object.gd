## SaveableObject - 可存档对象基类
## 继承此类的节点可自动注册到 SaveManager
extends Node
class_name SaveableObject

## 存档键前缀（自动附加节点路径）
@export var save_key_prefix: String = ""
## 是否在 ready 时自动加载
@export var auto_load_on_ready: bool = false
## 是否在 tree_exiting 时自动保存
@export var auto_save_on_exit: bool = false

var _unique_key: String


func _ready() -> void:
	_unique_key = _generate_key()
	_register_to_manager()
	
	if auto_load_on_ready and SaveManager.has_slot(SaveManager._current_slot):
		load_data()


func _exit_tree() -> void:
	if auto_save_on_exit:
		save_data()


## 生成唯一存档键
func _generate_key() -> String:
	var path := get_path()
	var clean_path := path.replace("/", "_").replace(":", "_")
	if save_key_prefix != "":
		return save_key_prefix + "_" + clean_path
	return clean_path


## 注册数据到 SaveManager
func _register_to_manager() -> void:
	if SaveManager:
		SaveManager.register_data(_unique_key, get_save_data())


## 获取需要保存的数据（子类覆写）
func get_save_data() -> Dictionary:
	return {}


## 应用加载的数据（子类覆写）
func apply_load_data(data: Dictionary) -> void:
	pass


## 保存当前数据
func save_data() -> void:
	if SaveManager:
		SaveManager.set_data(_unique_key, get_save_data())


## 加载数据
func load_data() -> void:
	if SaveManager:
		var data = SaveManager.get_data(_unique_key)
		if data:
			apply_load_data(data if data is Dictionary else {})
