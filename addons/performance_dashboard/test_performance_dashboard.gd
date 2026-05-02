@tool
extends EditorScript

## 性能监控仪表盘 - 自动化测试
## 在Godot编辑器中按 Ctrl+Shift+X 运行此脚本

var _pass_count := 0
var _fail_count := 0


func _run() -> void:
	print("\n" + "=" .repeat(50))
	print("[PerfDash] 开始自动化测试")
	print("=" .repeat(50))
	
	test_value_formatting()
	test_status_detection()
	test_statistics_calculation()
	test_history_management()
	test_snapshot_structure()
	test_alert_detection()
	test_edge_cases()
	
	var total := _pass_count + _fail_count
	print("\n" + "=" .repeat(50))
	print("[PerfDash] 测试完成: %d/%d 通过" % [_pass_count, total])
	if _fail_count > 0:
		print("[PerfDash] ❌ 有 %d 个测试失败!" % _fail_count)
	else:
		print("[PerfDash] ✅ 全部通过!")
	print("=" .repeat(50) + "\n")


func test_value_formatting() -> void:
	var section := "值格式化"
	
	# 整数格式
	assert_eq(_format_value_test(123.456, "int"), "123", section + ": int格式")
	assert_eq(_format_value_test(0.0, "int"), "0", section + ": int零值")
	
	# 浮点1位格式
	assert_eq(_format_value_test(33.333, "float1"), "33.3", section + ": float1格式")
	assert_eq(_format_value_test(0.05, "float1"), "0.0", section + ": float1小值")
	
	# MB格式 (字节转MB)
	var mb := _format_value_test(1048576.0, "mb")  # 1MB
	assert(mb.begins_with("1.0"), section + ": MB格式1字节")
	
	# 百分比格式
	assert_eq(_format_value_test(75.5, "percent"), "75.5%", section + ": 百分比格式")


func test_status_detection() -> void:
	var section := "状态检测"
	
	# FPS: 正常
	assert_eq(_get_status_test("fps", 60.0), "ok", section + ": FPS正常")
	# FPS: 警告
	assert_eq(_get_status_test("fps", 50.0), "warn", section + ": FPS警告")
	# FPS: 危险
	assert_eq(_get_status_test("fps", 25.0), "danger", section + ": FPS危险")
	
	# 帧时间: 正常
	assert_eq(_get_status_test("frametime", 10.0), "ok", section + ": 帧时间正常")
	# 帧时间: 警告
	assert_eq(_get_status_test("frametime", 25.0), "warn", section + ": 帧时间警告")
	# 帧时间: 危险
	assert_eq(_get_status_test("frametime", 40.0), "danger", section + ": 帧时间危险")
	
	# 节点数: 正常
	assert_eq(_get_status_test("node_count", 1000.0), "ok", section + ": 节点数正常")
	# 节点数: 警告
	assert_eq(_get_status_test("node_count", 3000.0), "warn", section + ": 节点数警告")
	# 节点数: 危险
	assert_eq(_get_status_test("node_count", 15000.0), "danger", section + ": 节点数危险")


func test_statistics_calculation() -> void:
	var section := "统计计算"
	
	# 平均值
	var data1 := [10.0, 20.0, 30.0, 40.0, 50.0]
	assert_eq(_calc_avg_test(data1), 30.0, section + ": 平均值")
	
	# 空数组
	assert_eq(_calc_avg_test([]), 0.0, section + ": 空数组平均")
	
	# 最小值
	assert_eq(_calc_min_test(data1), 10.0, section + ": 最小值")
	
	# 最大值
	assert_eq(_calc_max_test(data1), 50.0, section + ": 最大值")
	
	# 单元素
	var single := [42.0]
	assert_eq(_calc_avg_test(single), 42.0, section + ": 单元素平均")
	assert_eq(_calc_min_test(single), 42.0, section + ": 单元素最小")
	assert_eq(_calc_max_test(single), 42.0, section + ": 单元素最大")


func test_history_management() -> void:
	var section := "历史管理"
	
	var history := []
	var max_size := 5
	
	# 添加数据
	for i in range(10):
		history.append(float(i))
		if history.size() > max_size:
			history.pop_front()
	
	# 验证保留最近5个
	assert_eq(history.size(), 5, section + ": 历史大小限制")
	assert_eq(history[0], 5.0, section + ": 最早值")
	assert_eq(history[4], 9.0, section + ": 最新值")


func test_snapshot_structure() -> void:
	var section := "快照结构"
	
	# 模拟快照
	var snapshot := {
		"timestamp": "2026-05-02T15:30:00",
		"scene": "res://test.tscn",
		"metrics": {
			"fps": {"raw": 60.0, "formatted": "60 ", "avg": 59.5, "min": 55.0, "max": 62.0},
			"node_count": {"raw": 1234.0, "formatted": "1234 ", "avg": 1200.0, "min": 1100.0, "max": 1250.0},
		}
	}
	
	# 结构验证
	assert(snapshot.has("timestamp"), section + ": 有时间戳")
	assert(snapshot.has("scene"), section + ": 有场景路径")
	assert(snapshot.has("metrics"), section + ": 有指标数据")
	assert(snapshot["metrics"].has("fps"), section + ": 有FPS")
	assert(snapshot["metrics"]["fps"].has("raw"), section + ": FPS有原始值")
	assert(snapshot["metrics"]["fps"].has("formatted"), section + ": FPS有格式化值")


func test_alert_detection() -> void:
	var section := "告警检测"
	
	# 模拟指标数据
	var critical_values := {
		"fps": 25.0,        # 危险
		"frametime": 40.0,  # 危险
		"node_count": 15000.0,  # 危险
	}
	
	var warning_values := {
		"fps": 50.0,        # 警告
		"frametime": 25.0,  # 警告
		"node_count": 3000.0,  # 警告
	}
	
	# 检测危险
	var danger_count := 0
	for metric_name in critical_values:
		if _get_status_test(metric_name, critical_values[metric_name]) == "danger":
			danger_count += 1
	assert_eq(danger_count, 3, section + ": 检测到3个危险")
	
	# 检测警告
	var warn_count := 0
	for metric_name in warning_values:
		if _get_status_test(metric_name, warning_values[metric_name]) == "warn":
			warn_count += 1
	assert_eq(warn_count, 3, section + ": 检测到3个警告")


func test_edge_cases() -> void:
	var section := "边界情况"
	
	# 负值
	assert_eq(_format_value_test(-10.0, "int"), "-10", section + ": 负值整数")
	
	# 极大值
	var large := _format_value_test(999999.0, "int")
	assert_eq(large, "999999", section + ": 极大值")
	
	# 极小值
	var small := _format_value_test(0.001, "float1")
	assert(small.begins_with("0.0"), section + ": 极小浮点值")
	
	# 零
	assert_eq(_format_value_test(0.0, "int"), "0", section + ": 零值")
	assert_eq(_format_value_test(0.0, "float1"), "0.0", section + ": 零浮点")
	assert_eq(_format_value_test(0.0, "mb"), "0.0", section + ": 零MB")


# ============================================================
# 测试辅助函数（复制插件核心逻辑）
# ============================================================

const TEST_METRICS := {
	"fps": {"danger_below": 30, "warn_below": 55, "danger_above": 999, "warn_above": 999},
	"frametime": {"danger_below": 0, "warn_below": 0, "danger_above": 33.0, "warn_above": 20.0},
	"node_count": {"danger_below": 0, "warn_below": 0, "danger_above": 10000, "warn_above": 2000},
}


func _format_value_test(raw: float, format_type: String) -> String:
	match format_type:
		"int":
			return "%d" % int(raw)
		"float1":
			return "%.1f" % raw
		"mb":
			return "%.1f" % (raw / 1048576.0)
		"percent":
			return "%.1f%%" % raw
		_:
			return "%.1f" % raw


func _get_status_test(metric_name: String, value: float) -> String:
	var config: Dictionary = TEST_METRICS.get(metric_name, {})
	
	if config.get("danger_below", 0) > 0 and value < config["danger_below"]:
		return "danger"
	if config.get("warn_below", 0) > 0 and value < config["warn_below"]:
		return "warn"
	if config.get("danger_above", 999) < 999 and value > config["danger_above"]:
		return "danger"
	if config.get("warn_above", 999) < 999 and value > config["warn_above"]:
		return "warn"
	
	return "ok"


func _calc_avg_test(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var sum := 0.0
	for v in history:
		sum += v
	return sum / history.size()


func _calc_min_test(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var min_val: float = history[0]
	for v in history:
		if v < min_val:
			min_val = v
	return min_val


func _calc_max_test(history: Array) -> float:
	if history.is_empty():
		return 0.0
	var max_val: float = history[0]
	for v in history:
		if v > max_val:
			max_val = v
	return max_val


# ============================================================
# 断言辅助
# ============================================================

func assert_eq(actual: Variant, expected: Variant, context: String) -> void:
	if actual == expected:
		_pass_count += 1
		print("  ✅ PASS: %s" % context)
	else:
		_fail_count += 1
		print("  ❌ FAIL: %s (期望: %s, 实际: %s)" % [context, expected, actual])


func assert(condition: bool, context: String) -> void:
	if condition:
		_pass_count += 1
		print("  ✅ PASS: %s" % context)
	else:
		_fail_count += 1
		print("  ❌ FAIL: %s" % context)
