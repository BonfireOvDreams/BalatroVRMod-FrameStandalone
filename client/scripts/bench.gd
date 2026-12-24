class_name Bench
extends Node
## Measuring, off unless asked for with environment variables:
##  BALATRO_VR_STATS=1        every 5 s a [stats] line with frame times (and the battery's watts on a Linux
##                            headset); [hitch] for a dropped frame, [slow] for a message that caused one
##  BALATRO_VR_NO_HEADSET=1  the VR table in a window (with --xr-mode off)
##  BALATRO_VR_TOUR=8         shows every background for 8 seconds ...
##  BALATRO_VR_TOUR_RUN=1     ... in a NEW RUN (this replaces the saved run: use a throwaway save folder)
##  BALATRO_VR_SHOTS=<folder> ... and saves a picture of each, then quits (without a headset only)
##  BALATRO_VR_TOUR_POWER=20  instead: refresh rate and sharpness steps of 20 seconds each, then quits

var game: Node3D                  # main.gd
var _stats := OS.has_environment("BALATRO_VR_STATS")


func _ready() -> void:
	if OS.has_environment("BALATRO_VR_NO_HEADSET"): # sitting at the table, looking down at it a little
		(func() -> void: game._head.transform = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 1.45, 0.1))).call_deferred()
	if _stats:
		get_tree().process_frame.connect(_frame_began)
		RenderingServer.frame_pre_draw.connect(func() -> void: _scripts = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func() -> void: _drawn = Time.get_ticks_usec())
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		var timer := Timer.new()
		timer.wait_time = 5.0
		timer.autostart = true
		timer.timeout.connect(_print_stats)
		add_child(timer)
	if OS.has_environment("BALATRO_VR_TOUR"):
		get_tree().create_timer(12.0).timeout.connect(_tour)


## What the frame before this one did: [start, scripts done, drawn] in µs, messages, new shader pipelines.
const PIPELINES := {"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
		"draw": Performance.PIPELINE_COMPILATIONS_DRAW, "special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}
var _start := 0
var _scripts := 0
var _drawn := 0
var _messages := ""
var _pipelines := {}


func _frame_began() -> void:
	var now := Time.get_ticks_usec()
	var made := ""
	for k in PIPELINES:
		var n := int(Performance.get_monitor(PIPELINES[k]))
		if n != int(_pipelines.get(k, 0)):
			made += " %s+%d" % [k, n - int(_pipelines.get(k, 0))]
		_pipelines[k] = n
	if _start > 0 and now - _start > 25000:
		printerr("[hitch] %.0f ms  scripts %.0f  drawing %.0f  %s  pipelines%s  messages%s" % [(now - _start) / 1000.0,
				(_scripts - _start) / 1000.0, (_drawn - _scripts) / 1000.0, str(game._state.get("state_name", "")), made, _messages])
	_start = now
	_messages = ""


func message_took(line: String, ms: float) -> void:
	if not _stats:
		return
	if ms > 2.0:
		_messages += " %s %.0f ms," % [line.substr(9, 26).replace('"', ""), ms]
	if ms > 12.0:
		printerr("[slow] %.0f ms  %d kB  %s" % [ms, line.length() / 1024, line.left(60)])


func _print_stats() -> void:
	var rid := get_viewport().get_viewport_rid()
	printerr("[stats] fps %d  script %.1f ms  render cpu %.1f ms  gpu %.1f ms  draws %d  tris %dk%s" % [
		Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), _battery()])


func _battery() -> String:
	const DIR := "/sys/class/power_supply/"
	if not OS.has_feature("linux"):
		return ""
	for d in DirAccess.get_directories_at(DIR):
		if FileAccess.file_exists(DIR + d + "/capacity"):
			var v := {}
			for f in ["capacity", "current_now", "voltage_now", "status"]:
				var file := FileAccess.open(DIR + d + "/" + f, FileAccess.READ)
				v[f] = file.get_line() if file != null else ""
			return "  battery %s%% %.1f W (%s)" % [v["capacity"],
					absf(v["current_now"].to_float() * v["voltage_now"].to_float()) / 1e12, v["status"]]
	return ""


func _tour() -> void:
	if OS.has_environment("BALATRO_VR_TOUR_RUN"):
		game._send({"cmd": "menu", "action": "start", "deck": "b_red", "stake": 1})
		await get_tree().create_timer(8.0).timeout
	if OS.has_environment("BALATRO_VR_TOUR_POWER"):
		await _power_tour(OS.get_environment("BALATRO_VR_TOUR_POWER").to_float())
		return
	var secs := OS.get_environment("BALATRO_VR_TOUR").to_float()
	var shots := OS.get_environment("BALATRO_VR_SHOTS")
	var keep: bool = game._bare
	while secs > 0.0:
		for step in game._available_backdrops() + [-1]: # (-1: Performance: Max)
			game._bare = step == -1
			game._set_backdrop(1 if game._bare else step) # (1: Backdrop.ROOM)
			var title: String = "MAX" if game._bare else game.Backdrop.keys()[step]
			printerr("[tour] ", title)
			await get_tree().create_timer(secs).timeout
			if shots != "":
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, title])
		game._bare = keep
		if shots != "":
			get_tree().quit()
			return


## [name, Performance: Max, background, refresh rate, sharpness]
const POWER_STEPS := [["Max", true, 1, 80.0, 1.5], ["Max", true, 1, 72.0, 1.5], ["Max", true, 1, 80.0, 1.0],
		["Max", true, 1, 72.0, 1.0], ["Casino", false, 1, 80.0, 1.0], ["Dark", false, 0, 80.0, 1.8]]

func _power_tour(secs: float) -> void:
	if not game._xr is OpenXRInterface:
		return
	var xr := game._xr as OpenXRInterface
	printerr("[power] refresh rates: ", xr.get_available_display_refresh_rates(), " now ", xr.display_refresh_rate)
	for s in POWER_STEPS:
		game._bare = s[1]
		game._set_backdrop(s[2])
		xr.render_target_size_multiplier = s[4]
		xr.display_refresh_rate = s[3]
		printerr("[power] %s %d Hz %.1fx" % [s[0], s[3], s[4]])
		await get_tree().create_timer(secs).timeout
	printerr("[power] end")
	get_tree().quit()
