@tool
extends EditorPlugin
## Smart Save Manager - 智能存档系统编辑器插件

const AUTOLOAD_NAME := "SaveManager"


func _enter_tree() -> void:
	if not _has_autoload(AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, "res://addons/smart_save_manager/save_manager.gd")


func _exit_tree() -> void:
	if _has_autoload(AUTOLOAD_NAME):
		remove_autoload_singleton(AUTOLOAD_NAME)


func _has_autoload(name: String) -> bool:
	for key in ProjectSettings.get_setting("application/config/autoload", {}):
		if key == name:
			return true
	return false
