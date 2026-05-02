## SaveManager - 智能存档管理器单例
## 用法: SaveManager.save("slot_1"), SaveManager.load("slot_1")
extends Node

signal save_completed(slot: String)
signal load_completed(slot: String)
signal delete_completed(slot: String)
signal auto_save_performed(slot: String)

## 存档配置
var max_slots: int = 10
var auto_save_enabled: bool = true
var auto_save_interval: float = 120.0  # 秒
var save_folder: String = "user://saves"
var encryption_key: String = ""  # 留空则不加密
var capture_thumbnail: bool = true

## 存档数据注册
var _registered_data: Dictionary = {}  # key -> Variant
var _timer: Timer
var _is_busy: bool = false

## 内部状态
var _current_slot: String = ""
var _play_time_start: int = 0
var _play_time_accumulated: int = 0


func _ready() -> void:
	# 确保存档目录存在
	if not DirAccess.dir_exists_absolute(save_folder):
		DirAccess.make_dir_recursive_absolute(save_folder)
	
	# 设置自动存档定时器
	if auto_save_enabled:
		_timer = Timer.new()
		_timer.wait_time = auto_save_interval
		_timer.autostart = true
		_timer.timeout.connect(_on_auto_save)
		add_child(_timer)
	
	_play_time_start = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	pass


## ============================================
## 公共 API
## ============================================

## 注册需要存档的数据（键值对）
func register_data(key: String, initial_value: Variant = null) -> void:
	_registered_data[key] = initial_value


## 批量注册数据
func register_data_bulk(data: Dictionary) -> void:
	for key in data:
		_registered_data[key] = data[key]


## 设置数据值
func set_data(key: String, value: Variant) -> bool:
	if _registered_data.has(key):
		_registered_data[key] = value
		return true
	push_warning("SaveManager: 未注册的数据键 '%s'" % key)
	return false


## 获取数据值
func get_data(key: String, default: Variant = null) -> Variant:
	return _registered_data.get(key, default)


## 保存到指定槽位
func save(slot: String = "auto") -> Error:
	if _is_busy:
		push_warning("SaveManager: 存档操作进行中，请稍候")
		return ERR_BUSY
	
	_is_busy = true
	_current_slot = slot
	
	var save_data := _build_save_data(slot)
	var json_string := JSON.stringify(save_data, "\t")
	
	if encryption_key != "":
		json_string = _encrypt(json_string)
	
	var file_path := save_folder.path_join(slot + ".sav")
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		_is_busy = false
		push_error("SaveManager: 无法写入存档文件: %s (错误: %d)" % [file_path, FileAccess.get_open_error()])
		return FileAccess.get_open_error()
	
	file.store_string(json_string)
	file.close()
	
	_is_busy = false
	save_completed.emit(slot)
	
	print("[SaveManager] 存档成功: %s" % slot)
	return OK


## 从指定槽位读取
func load(slot: String = "auto") -> Error:
	if _is_busy:
		return ERR_BUSY
	
	_is_busy = true
	
	var file_path := save_folder.path_join(slot + ".sav")
	if not FileAccess.file_exists(file_path):
		_is_busy = false
		push_warning("SaveManager: 存档不存在: %s" % slot)
		return ERR_FILE_NOT_FOUND
	
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		_is_busy = false
		push_error("SaveManager: 无法读取存档文件: %s" % file_path)
		return FileAccess.get_open_error()
	
	var json_string := file.get_as_text()
	file.close()
	
	if encryption_key != "":
		json_string = _decrypt(json_string)
	
	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		_is_busy = false
		push_error("SaveManager: 存档数据解析失败")
		return error
	
	_apply_save_data(json.data)
	_current_slot = slot
	_play_time_accumulated = json.data.get("play_time", 0)
	_play_time_start = Time.get_ticks_msec()
	
	_is_busy = false
	load_completed.emit(slot)
	
	print("[SaveManager] 读档成功: %s" % slot)
	return OK


## 删除存档槽位
func delete_slot(slot: String) -> Error:
	var file_path := save_folder.path_join(slot + ".sav")
	var thumb_path := save_folder.path_join(slot + ".png")
	
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
	if FileAccess.file_exists(thumb_path):
		DirAccess.remove_absolute(thumb_path)
	
	delete_completed.emit(slot)
	print("[SaveManager] 删除存档: %s" % slot)
	return OK


## 检查存档是否存在
func has_slot(slot: String) -> bool:
	return FileAccess.file_exists(save_folder.path_join(slot + ".sav"))


## 获取所有存档的元数据（不加载完整数据）
func get_all_slots_metadata() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(save_folder)
	
	if dir == null:
		return result
	
	dir.list_dir_begin()
	var file_name := dir.get_next()
	
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".sav"):
			var slot_name := file_name.get_basename()
			var metadata := _read_slot_metadata(slot_name)
			result.append(metadata)
		file_name = dir.get_next()
	
	dir.list_dir_end()
	return result


## 获取存档数量
func get_slot_count() -> int:
	return get_all_slots_metadata().size()


## 获取当前游戏时长（毫秒）
func get_play_time() -> int:
	return _play_time_accumulated + (Time.get_ticks_msec() - _play_time_start)


## 获取格式化的游戏时长
func get_play_time_formatted() -> String:
	var ms := get_play_time()
	var total_seconds := ms / 1000
	var hours := total_seconds / 3600
	var minutes := (total_seconds % 3600) / 60
	var seconds := total_seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]


## 清除所有已注册数据
func clear_registered_data() -> void:
	_registered_data.clear()


## 设置自动存档
func set_auto_save(enabled: bool, interval: float = 120.0) -> void:
	auto_save_enabled = enabled
	auto_save_interval = interval
	
	if _timer:
		_timer.autostart = enabled
		_timer.wait_time = interval


## ============================================
## 内部方法
## ============================================

func _build_save_data(slot: String) -> Dictionary:
	var data := {
		"version": "1.0",
		"slot": slot,
		"timestamp": Time.get_datetime_string_from_system(),
		"play_time": get_play_time(),
		"game_data": _registered_data.duplicate(true),
		"system": {
			"godot_version": Engine.get_version_info()["string"],
			"project_name": ProjectSettings.get_setting("application/config/name", "")
		}
	}
	
	# 保存缩略图
	if capture_thumbnail:
		var thumb_path := save_folder.path_join(slot + ".png")
		_capture_screenshot(thumb_path)
	
	return data


func _apply_save_data(data: Dictionary) -> void:
	if not data.has("game_data"):
		push_warning("SaveManager: 存档数据格式不兼容")
		return
	
	var game_data: Dictionary = data["game_data"]
	for key in game_data:
		if _registered_data.has(key):
			_registered_data[key] = game_data[key]
		else:
			# 新加载的数据也注册进去
			_registered_data[key] = game_data[key]


func _read_slot_metadata(slot: String) -> Dictionary:
	var file_path := save_folder.path_join(slot + ".sav")
	var file := FileAccess.open(file_path, FileAccess.READ)
	
	if file == null:
		return {"slot": slot, "exists": false}
	
	var json_string := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return {"slot": slot, "exists": false, "corrupted": true}
	
	var data: Dictionary = json.data
	return {
		"slot": slot,
		"exists": true,
		"timestamp": data.get("timestamp", "unknown"),
		"play_time": data.get("play_time", 0),
		"play_time_formatted": _format_ms(data.get("play_time", 0)),
		"version": data.get("version", "unknown"),
		"has_thumbnail": FileAccess.file_exists(save_folder.path_join(slot + ".png")),
		"game_data_keys": data.get("game_data", {}).keys()
	}


func _format_ms(ms: int) -> String:
	var total_seconds := ms / 1000
	var hours := total_seconds / 3600
	var minutes := (total_seconds % 3600) / 60
	var seconds := total_seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, seconds]


func _capture_screenshot(path: String) -> void:
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	
	# 缩小尺寸作为缩略图
	var thumb_size := Vector2i(256, 144)
	image.resize(thumb_size.x, thumb_size.y, Image.INTERPOLATE_BILINEAR)
	image.save_png(path)


func _encrypt(text: String) -> String:
	# 简单XOR加密（生产环境建议用更安全的方案）
	var key_data := encryption_key.to_utf8_buffer()
	var text_data := text.to_utf8_buffer()
	var encrypted := PackedByteArray()
	
	for i in text_data.size():
		encrypted.append(text_data[i] ^ key_data[i % key_data.size()])
	
	return Marshalls.raw_to_base64(encrypted)


func _decrypt(text: String) -> String:
	var key_data := encryption_key.to_utf8_buffer()
	var encrypted := Marshalls.base64_to_raw(text)
	var decrypted := PackedByteArray()
	
	for i in encrypted.size():
		decrypted.append(encrypted[i] ^ key_data[i % key_data.size()])
	
	return decrypted.get_string_from_utf8()


func _on_auto_save() -> void:
	if auto_save_enabled:
		save("auto")
		auto_save_performed.emit("auto")
		print("[SaveManager] 自动存档完成")
