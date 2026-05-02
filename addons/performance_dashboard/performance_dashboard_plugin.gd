@tool
extends EditorPlugin

## 性能监控仪表盘 - Performance Dashboard
## 实时监控游戏运行时的关键性能指标，支持阈值告警和历史快照对比

# --- 常量 ---
const SETTINGS_PATH := "user://perf_dashboard_settings.cfg"
const SNAPSHOTS_DIR := "user://perf_snapshots/"

# --- 性能指标 Monitor ID 映射 ---
const METRICS := {
	"fps": {
		"id": Performance.TIME_FPS,
		"label": "FPS",
		"unit": "",
		"warn_below": 55,
		"danger_below": 30,
		"warn_above": 999,
		"danger_above": 999,
		"format": "int",
	},
	"frametime": {
		"id": Performance.TIME_PROCESS,
		"label": "帧时间",
		"unit": "ms",
		"warn_above": 20.0,
		"danger_above": 33.0,
		"warn_below": 0,
		"danger_below": 0,
		"format": "float1",
	},
	"memory_static": {
		"id": Performance.MEMORY_STATIC,
		"label": "静态内存",
		"unit": "MB",
		"warn_above": 512.0,
		"danger_above": 1024.0,
		"warn_below": 0,
		"danger_below": 0,
		"format": "mb",
	},
	"object_count": {
		"id": Performance.OBJECT_COUNT,
		"label": "对象数",
		"unit": "",
		"warn_above": 10000,
		"danger_above": 50000,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"resource_count": {
		"id": Performance.OBJECT_RESOURCE_COUNT,
		"label": "资源数",
		"unit": "",
		"warn_above": 5000,
		"danger_above": 20000,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"node_count": {
		"id": Performance.OBJECT_NODE_COUNT,
		"label": "节点数",
		"unit": "",
		"warn_above": 2000,
		"danger_above": 10000,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"draw_calls": {
		"id": Performance.RENDER_DRAW_CALLS_IN_FRAME,
		"label": "Draw Calls",
		"unit": "",
		"warn_above": 500,
		"danger_above": 1000,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"total_primitives": {
		"id": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,
		"label": "总图元数",
		"unit": "",
		"warn_above": 50000,
		"danger_above": 200000,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"physics_3d_active": {
		"id": Performance.PHYSICS_3D_ACTIVE_OBJECTS,
		"label": "3D物理体",
		"unit": "",
		"warn_above": 200,
		"danger_above": 500,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"physics_2d_active": {
		"id": Performance.PHYSICS_2D_ACTIVE_OBJECTS,
		"label": "2D物理体",
		"unit": "",
		"warn_above": 200,
		"danger_above": 500,
		"warn_below": 0,
		"danger_below": 0,
		"format": "int",
	},
	"audio_output_latency": {
		"id": Performance.AUDIO_OUTPUT_LATENCY,
		"label": "音频延迟",
		"unit": "ms",
		"warn_above": 50.0,
		"danger_above": 100.0,
		"warn_below": 0,
		"danger_below": 0,
		"format": "float1",
	},
}

# --- 内部状态 ---
var _editor_interface: EditorInterface
var _bottom_panel: Control
var _refresh_timer: Timer
var _history: Dictionary = {}  ## 指标历史数据 {metric_name: [values]}
var _max_history_size: int = 300  ## 保留最近300个数据点（约5秒@60fps）
var _paused: bool = false
var _snapshots: Array[Dictionary] = []

# 运行时自动注入的场景节点
var _runtime_overlay: CanvasLayer
var _runtime_label: Label


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	
	DirAccess.make_dir_recursive_absolute(SNAPSHOTS_DIR)
	_load_settings()
	
	# 初始化历史
	for metric_name in METRICS:
		_history[metric_name] = []
	
	_create_bottom_panel()
	_create_refresh_timer()
	
	# 监听游戏运行状态
	get_tree().node_added.connect(_on_node_added)
	
	# 注册菜单
	add_tool_menu_item("性能快照: 保存当前", _save_snapshot)
	add_tool_menu_item("性能快照: 对比报告", _compare_snapshots)
	add_tool_menu_item("性能监控: 打开设置", _show_panel)
	
	print("[PerfDash] 插件已加载")


func _exit_tree() -> void:
	if _refresh_timer:
		_refresh_timer.queue_free()
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	
	if _runtime_overlay:
		_runtime_overlay.queue_free()
	
	remove_tool_menu_item("性能快照: 保存当前")
	remove_tool_menu_item("性能快照: 对比报告")
	remove_tool_menu_item("性能监控: 打开设置")
	
	print("[PerfDash] 插件已卸载")


# ============================================================
# 刷新定时器
# ============================================================

func _create_refresh_timer() -> void:
	_refresh_timer = Timer.new()
	_refresh_timer.name = "PerfDashTimer"
	_refresh_timer.wait_time = 0.2  ## 5次/秒
	_refresh_timer.autostart = true
	_refresh_timer.timeout.connect(_refresh_metrics)
	
	# 编辑器场景树
	_editor_interface.get_base_control().add_child(_refresh_timer)


func _refresh_metrics() -> void:
	if _paused:
		return
	
	var current_values := _collect_metrics()
	
	# 记录历史
	for metric_name in current_values:
		_history[metric_name].append(current_values[metric_name])
		if _history[metric_name].size() > _max_history_size:
			_history[metric_name].pop_front()
	
	# 更新UI
	_update_display(current_values)
	
	# 检查告警
	_check_alerts(current_values)


# ============================================================
# 数据采集
# ============================================================

func _collect_metrics() -> Dictionary:
	var values := {}
	for metric_name in METRICS:
		var monitor_id: int = METRICS[metric_name]["id"]
		var raw: float = Performance.get_monitor(monitor_id)
		values[metric_name] = raw
	return values


func _format_value(raw: float, format_type: String) -> String:
	match format_type:
		"int":
			return "%d" % int(raw)
		"float1":
			return "%.1f" % raw
		"mb":
			return "%.1f" % (raw / 1048576.0)  ## bytes to MB
		"percent":
			return "%.1f%%" % raw
		_:
			return "%.1f" % raw


func _get_status(metric_name: String, value: float) -> String:
	var config: Dictionary = METRICS[metric_name]
	
	# 检查低于阈值
	if config["danger_below"] > 0 and value < config["danger_below"]:
		return "danger"
	if config["warn_below"] > 0 and value < config["warn_below"]:
		return "warn"
	
	# 检查高于阈值
	if config["danger_above"] < 999 and value > config["danger_above"]:
		return "danger"
	if config["warn_above"] < 999 and value > config["warn_above"]:
		return "warn"
	
	return "ok"


func _get_status_color(status: String) -> Color:
	match status:
		"danger":
			return Color(0.9, 0.2, 0.2)
		"warn":
			return Color(1.0, 0.76, 0.03)
		_:
			return Color(0.3, 0.85, 0.4)


func _get_status_icon(status: String) -> String:
	match status:
		"danger":
			return "🔴"
		"warn":
			return "🟡"
		_:
			return "🟢"


# ============================================================
# 统计计算
# ============================================================

func _calc_avg(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var sum := 0.0
	for v in history:
		sum += v
	return sum / history.size()


func _calc_min(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var min_val: float = history[0]
	for v in history:
		if v < min_val:
			min_val = v
	return min_val


func _calc_max(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var max_val: float = history[0]
	for v in history:
		if v > max_val:
			max_val = v
	return max_val


# ============================================================
# 底部面板 UI
# ============================================================

func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.name = "PerfDashboardPanel"
	_bottom_panel.custom_minimum_size.y = 280
	
	# --- 标题栏 ---
	var header := HBoxContainer.new()
	var title := Label.new()
	title.text = "📊 性能监控仪表盘"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	
	header.add_child(HSpacer.new())
	
	var pause_btn := Button.new()
	pause_btn.name = "PauseBtn"
	pause_btn.text = "⏸ 暂停"
	pause_btn.toggle_mode = true
	pause_btn.pressed.connect(_toggle_pause)
	header.add_child(pause_btn)
	
	var reset_btn := Button.new()
	reset_btn.text = "🔄 重置"
	reset_btn.tooltip_text = "清除历史数据"
	reset_btn.pressed.connect(_reset_history)
	header.add_child(reset_btn)
	
	_bottom_panel.add_child(header)
	_bottom_panel.add_child(HSeparator.new())
	
	# --- 指标网格 ---
	var grid := GridContainer.new()
	grid.name = "MetricsGrid"
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# 表头
	var headers := ["指标", "当前值", "平均/范围", "状态"]
	for h in headers:
		var lbl := Label.new()
		lbl.text = h
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		grid.add_child(lbl)
	
	# 指标行
	for metric_name in METRICS:
		_create_metric_row(grid, metric_name)
	
	_bottom_panel.add_child(grid)
	
	# --- 按钮栏 ---
	var btn_bar := HBoxContainer.new()
	
	var snap_btn := Button.new()
	snap_btn.text = "📸 保存快照"
	snap_btn.tooltip_text = "保存当前性能指标快照"
	snap_btn.pressed.connect(_save_snapshot)
	btn_bar.add_child(snap_btn)
	
	var compare_btn := Button.new()
	compare_btn.text = "📊 对比快照"
	compare_btn.tooltip_text = "对比已保存的性能快照"
	compare_btn.pressed.connect(_compare_snapshots)
	btn_bar.add_child(compare_btn)
	
	var suggestions_btn := Button.new()
	suggestions_btn.text = "💡 优化建议"
	suggestions_btn.tooltip_text = "基于当前指标给出优化建议"
	suggestions_btn.pressed.connect(_show_suggestions)
	btn_bar.add_child(suggestions_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	# --- 告警区域 ---
	var alert_label := Label.new()
	alert_label.name = "AlertLabel"
	alert_label.text = "系统正常 🟢"
	alert_label.add_theme_font_size_override("font_size", 13)
	_bottom_panel.add_child(alert_label)
	
	# --- 建议区域 ---
	var suggestion_label := RichTextLabel.new()
	suggestion_label.name = "SuggestionLabel"
	suggestion_label.custom_minimum_size.y = 50
	suggestion_label.scroll_following = true
	suggestion_label.bbcode_enabled = true
	suggestion_label.text = ""
	_bottom_panel.add_child(suggestion_label)
	
	add_control_to_bottom_panel(_bottom_panel, "性能监控")


func _create_metric_row(grid: GridContainer, metric_name: String) -> void:
	var config: Dictionary = METRICS[metric_name]
	
	# 指标名称
	var name_lbl := Label.new()
	name_lbl.name = "label_%s" % metric_name
	name_lbl.text = "%s %s" % [_get_status_icon("ok"), config["label"]]
	name_lbl.tooltip_text = config["label"]
	grid.add_child(name_lbl)
	
	# 当前值
	var val_lbl := Label.new()
	val_lbl.name = "value_%s" % metric_name
	val_lbl.text = "--"
	grid.add_child(val_lbl)
	
	# 平均/范围
	var avg_lbl := Label.new()
	avg_lbl.name = "avg_%s" % metric_name
	avg_lbl.text = "平均: -- | 范围: --"
	avg_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	grid.add_child(avg_lbl)
	
	# 状态指示
	var status_lbl := Label.new()
	status_lbl.name = "status_%s" % metric_name
	status_lbl.text = "🟢 OK"
	status_lbl.add_theme_color_override("font_color", Color(0.3, 0.85, 0.4))
	grid.add_child(status_lbl)


# ============================================================
# 显示更新
# ============================================================

func _update_display(values: Dictionary) -> void:
	if not _bottom_panel:
		return
	
	for metric_name in values:
		var raw: float = values[metric_name]
		var config: Dictionary = METRICS[metric_name]
		var status := _get_status(metric_name, raw)
		var color := _get_status_color(status)
		var formatted := _format_value(raw, config["format"])
		
		# 更新状态图标和名称
		var name_lbl := _bottom_panel.get_node_or_null("MetricsGrid/label_%s" % metric_name) as Label
		if name_lbl:
			name_lbl.text = "%s %s" % [_get_status_icon(status), config["label"]]
		
		# 更新当前值
		var val_lbl := _bottom_panel.get_node_or_null("MetricsGrid/value_%s" % metric_name) as Label
		if val_lbl:
			val_lbl.text = "%s %s" % [formatted, config["unit"]]
			val_lbl.add_theme_color_override("font_color", color)
		
		# 更新平均和范围
		var hist: Array = _history.get(metric_name, [])
		var avg := _calc_avg(hist)
		var min_v := _calc_min(hist)
		var max_v := _calc_max(hist)
		
		var avg_lbl := _bottom_panel.get_node_or_null("MetricsGrid/avg_%s" % metric_name) as Label
		if avg_lbl and not hist.is_empty():
			avg_lbl.text = "平均: %s | 范围: %s~%s" % [
				_format_value(avg, config["format"]),
				_format_value(min_v, config["format"]),
				_format_value(max_v, config["format"]),
			]
		
		# 更新状态
		var status_lbl := _bottom_panel.get_node_or_null("MetricsGrid/status_%s" % metric_name) as Label
		if status_lbl:
			match status:
				"danger":
					status_lbl.text = "🔴 危险"
				"warn":
					status_lbl.text = "🟡 警告"
				_:
					status_lbl.text = "🟢 OK"
			status_lbl.add_theme_color_override("font_color", color)


func _check_alerts(values: Dictionary) -> void:
	if not _bottom_panel:
		return
	
	var alerts: Array[String] = []
	var warnings: Array[String] = []
	
	for metric_name in values:
		var raw: float = values[metric_name]
		var config: Dictionary = METRICS[metric_name]
		var status := _get_status(metric_name, raw)
		
		if status == "danger":
			alerts.append("%s: %s %s" % [
				config["label"],
				_format_value(raw, config["format"]),
				config["unit"]
			])
		elif status == "warn":
			warnings.append("%s: %s %s" % [
				config["label"],
				_format_value(raw, config["format"]),
				config["unit"]
			])
	
	var alert_label := _bottom_panel.get_node_or_null("AlertLabel") as Label
	if alert_label:
		if not alerts.is_empty():
			alert_label.text = "🔴 危险: " + " | ".join(alerts)
			alert_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
		elif not warnings.is_empty():
			alert_label.text = "🟡 警告: " + " | ".join(warnings)
			alert_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.03))
		else:
			alert_label.text = "系统正常 🟢"
			alert_label.add_theme_color_override("font_color", Color(0.3, 0.85, 0.4))


# ============================================================
# 快照系统
# ============================================================

func _save_snapshot() -> void:
	var values := _collect_metrics()
	var snapshot := {
		"timestamp": Time.get_datetime_string_from_system(),
		"scene": _editor_interface.get_current_scene().scene_file_path if _editor_interface.get_current_scene() else "unknown",
		"metrics": {},
	}
	
	for metric_name in METRICS:
		var config: Dictionary = METRICS[metric_name]
		snapshot["metrics"][metric_name] = {
			"raw": values[metric_name],
			"formatted": _format_value(values[metric_name], config["format"]) + " " + config["unit"],
			"avg": _calc_avg(_history.get(metric_name, [])),
			"min": _calc_min(_history.get(metric_name, [])),
			"max": _calc_max(_history.get(metric_name, [])),
		}
	
	_snapshots.append(snapshot)
	
	# 保存到文件
	var file_name := "snapshot_%s.json" % Time.get_unix_time_from_system()
	var path := SNAPSHOTS_DIR + file_name
	var json_string := JSON.stringify(snapshot, "\t")
	FileAccess.open(path, FileAccess.WRITE).store_string(json_string)
	
	print("[PerfDash] 快照已保存: %s" % file_name)
	
	if _bottom_panel:
		make_bottom_panel_item_visible(_bottom_panel)


func _compare_snapshots() -> void:
	if _snapshots.size() < 2:
		print("[PerfDash] 需要至少2个快照才能对比")
		return
	
	var snap_a: Dictionary = _snapshots[_snapshots.size() - 2]
	var snap_b: Dictionary = _snapshots[_snapshots.size() - 1]
	
	var report := "## 性能快照对比\n\n"
	report += "### %s\n" % snap_a["timestamp"]
	report += "vs\n"
	report += "### %s\n\n" % snap_b["timestamp"]
	report += "| 指标 | 之前 | 现在 | 变化 |\n"
	report += "|------|------|------|------|\n"
	
	for metric_name in METRICS:
		var config: Dictionary = METRICS[metric_name]
		var before: float = snap_a["metrics"][metric_name]["raw"]
		var after: float = snap_b["metrics"][metric_name]["raw"]
		var diff: float = after - before
		
		var diff_str: String
		var diff_icon: String
		if abs(diff) < 0.01:
			diff_str = "→ 无变化"
			diff_icon = "➡️"
		elif diff < 0:
			# FPS下降、帧时间上升 = 坏事
			if metric_name == "fps":
				diff_str = "%.1f ↓" % diff
				diff_icon = "🔴"
			else:
				diff_str = "%.1f ↓" % diff
				diff_icon = "🟢"  # 减少是好事
		else:
			if metric_name == "fps":
				diff_str = "+%.1f ↑" % diff
				diff_icon = "🟢"
			else:
				diff_str = "+%.1f ↑" % diff
				diff_icon = "🔴"
		
		report += "| %s | %s | %s | %s %s |\n" % [
			config["label"],
			snap_a["metrics"][metric_name]["formatted"],
			snap_b["metrics"][metric_name]["formatted"],
			diff_icon, diff_str
		]
	
	print("\n" + report)


# ============================================================
# 优化建议
# ============================================================

func _show_suggestions() -> void:
	var values := _collect_metrics()
	var suggestions: Array[String] = []
	
	# FPS 建议
	if values["fps"] < 30:
		suggestions.append("[color=red]🔴 FPS低于30: 严重性能问题！[/color]\n  → 检查是否有大量不必要的节点更新\n  → 考虑使用对象池减少实例化开销\n  → 检查是否有死循环或重计算")
	elif values["fps"] < 55:
		suggestions.append("[color=yellow]🟡 FPS在30-55之间: 存在性能波动[/color]\n  → 检查是否有不均匀的计算负载\n  → 考虑分帧处理耗时操作")
	
	# 帧时间
	if values["frametime"] > 33:
		suggestions.append("[color=red]🔴 帧时间超过33ms: 无法维持30FPS[/color]\n  → 使用 Profiler 定位耗时函数\n  → 检查 _process 和 _physics_process 的逻辑")
	
	# 内存
	var mem_mb: float = values["memory_static"] / 1048576.0
	if mem_mb > 1024:
		suggestions.append("[color=red]🔴 内存超过1GB: 可能导致崩溃[/color]\n  → 检查是否有资源泄漏\n  → 使用 ResourceQueue 管理资源加载\n  → 考虑场景分块加载")
	elif mem_mb > 512:
		suggestions.append("[color=yellow]🟡 内存超过512MB: 移动设备可能有问题[/color]\n  → 检查大图和音频资源\n  → 考虑压缩纹理和音频")
	
	# 节点数
	if values["node_count"] > 10000:
		suggestions.append("[color=red]🔴 节点数超过10000: 可能导致性能下降[/color]\n  → 合并静态节点\n  → 使用 CullInstance 或 VisibleOnScreenEnabler\n  → 考虑 LOD 系统")
	elif values["node_count"] > 2000:
		suggestions.append("[color=yellow]🟡 节点数超过2000: 关注潜在瓶颈[/color]\n  → 检查是否有可合并的节点树")
	
	# Draw Calls
	if values["draw_calls"] > 1000:
		suggestions.append("[color=red]🔴 Draw Calls超过1000: 渲染瓶颈[/color]\n  → 使用 TileMapLayer 合并瓦片\n  → 合并相同材质的 Sprite\n  → 启用批处理")
	elif values["draw_calls"] > 500:
		suggestions.append("[color=yellow]🟡 Draw Calls超过500: 注意渲染效率[/color]\n  → 考虑使用 TextureAtlas 合并图集")
	
	# 总图元数
	if values["total_primitives"] > 200000:
		suggestions.append("[color=red]🔴 总图元数超过20万: GPU过载[/color]\n  → 减少多边形数量\n  → 使用 LOD 降低远处模型精度")
	
	# 物理体
	if values["physics_2d_active"] > 500:
		suggestions.append("[color=red]🔴 2D物理体超过500: 物理计算瓶颈[/color]\n  → 增大物理步长或降低物理帧率\n  → 屏幕外物体禁用物理")
	
	if values["physics_3d_active"] > 500:
		suggestions.append("[color=red]🔴 3D物理体超过500: 物理计算瓶颈[/color]\n  → 考虑使用凹包简化碰撞体\n  → 远处物体禁用物理模拟")
	
	if suggestions.is_empty():
		suggestions.append("[color=green]🟢 当前性能良好，无明显问题！[/color]")
	
	if _bottom_panel:
		var sug_label := _bottom_panel.get_node_or_null("SuggestionLabel") as RichTextLabel
		if sug_label:
			sug_label.text = "\n".join(suggestions)
	
	make_bottom_panel_item_visible(_bottom_panel)


# ============================================================
# 运行时叠加层
# ============================================================

func _on_node_added(node: Node) -> void:
	# 当游戏场景运行时，注入性能叠加层
	if node is Window and node.name == "Root" and not _runtime_overlay:
		_inject_runtime_overlay(node)


func _inject_runtime_overlay(root: Node) -> void:
	if _runtime_overlay and is_instance_valid(_runtime_overlay):
		return
	
	_runtime_overlay = CanvasLayer.new()
	_runtime_overlay.name = "PerfDashOverlay"
	_runtime_overlay.layer = 128
	
	_runtime_label = Label.new()
	_runtime_label.name = "FPSLabel"
	_runtime_label.position = Vector2(10, 10)
	_runtime_label.anchor_left = 0
	_runtime_label.anchor_top = 0
	_runtime_label.add_theme_font_size_override("font_size", 20)
	_runtime_label.add_theme_color_override("font_color", Color.WHITE)
	_runtime_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_runtime_label.add_theme_constant_override("shadow_offset_x", 1)
	_runtime_label.add_theme_constant_override("shadow_offset_y", 1)
	_runtime_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	
	_runtime_overlay.add_child(_runtime_label)
	root.add_child(_runtime_overlay)
	
	print("[PerfDash] 运行时叠加层已注入")


# ============================================================
# 控制
# ============================================================

func _toggle_pause() -> void:
	_paused = not _paused
	if _bottom_panel:
		var btn := _bottom_panel.get_node_or_null("PauseBtn") as Button
		if btn:
			btn.text = "▶ 继续" if _paused else "⏸ 暂停"


func _reset_history() -> void:
	for metric_name in _history:
		_history[metric_name].clear()


func _show_panel() -> void:
	if _bottom_panel:
		make_bottom_panel_item_visible(_bottom_panel)


# ============================================================
# 设置持久化
# ============================================================

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("general", "max_history_size", _max_history_size)
	config.set_value("general", "paused", _paused)
	config.save(SETTINGS_PATH)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_max_history_size = config.get_value("general", "max_history_size", 300)
		_paused = config.get_value("general", "paused", false)
