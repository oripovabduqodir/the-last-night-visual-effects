## prologue_controller.gd
## THE LAST NIGHT — Stage 3 PROLOGUE-1 & CRASH-1
## O'yin F5 orqali boshlanganda o'yinchini Car A (BrokenCar) haydovchi o'rindig'ida
## qora ekrandan silliq ochilish, atmosfera subtitr va oldindagi siluet + avtohalokat
## (CRASH-1) ketma-ketligi bilan boshqaradi.

class_name PrologueController
extends Node3D

enum CrashState {
	NORMAL_DRIVING,
	INCIDENT,
	LOSS_OF_CONTROL,
	IMPACT,
	BLACKOUT,
	AWAKENING,
	POST_CRASH,
}

signal intro_finished()
signal incident_trigger_reached(vehicle: DriveableVehicle)
signal crash_state_changed(new_state: int)
signal crash_sequence_finished()

@export_group("Prologue Startup")
@export var enabled             : bool     = true
@export var player_path         : NodePath = ^"../Player"
@export var vehicle_path        : NodePath = ^"../BrokenCar"
@export var spawn_marker_path   : NodePath = ^"PrologueCarSpawn"
@export var trigger_area_path   : NodePath = ^"PrologueIncidentTrigger"
@export var crash_obstacle_path : NodePath = ^"../ForestCorridor/CrashObstacle"
@export var crash_target_path   : NodePath = ^"../ForestCorridor/CrashTargetArea"

@export_group("Intro Sequence")
@export var fade_in_duration    : float  = 1.6
@export var control_unlock_delay: float  = 0.9
@export var subtitle_delay      : float  = 0.95
@export var subtitle_duration   : float  = 4.2
@export var intro_subtitle      : String = "This old forest road is darker than I remember... I just need to get home."

@export_group("Automatic Prologue Driving")
@export var automatic_prologue_driving : bool = true
@export var auto_cruise_speed_mps      : float = 8.2
@export var auto_start_delay           : float = 0.35
@export var auto_road_waypoints        : PackedVector3Array = PackedVector3Array([
	Vector3(-1.0, 0.0, 24.0),
	Vector3(-1.0, 0.0, 0.0),
	Vector3(-1.0, 0.0, -18.0),
])

@export_group("CRASH-1 Incident & Crash")
@export var crash_enabled           : bool    = true
@export_file("*.glb", "*.tscn") var silhouette_scene_path : String = "res://assets/models/silhouette/void_walker_otherworldly_energy_wraith.glb"
@export var silhouette_pos          : Vector3 = Vector3(-1.15, 0.0, -23.5)
@export var silhouette_scale        : float   = 2.15
@export var silhouette_tint         : Color   = Color(0.72, 0.75, 0.84)
@export var incident_duration       : float   = 1.15
@export var loss_control_max_time   : float   = 2.8
@export var swerve_waypoint_pos     : Vector3 = Vector3(1.55, 0.0, -27.2)
@export var fallback_crash_pos      : Vector3 = Vector3(3.35, 0.0, -34.5)
@export var impact_shake_duration   : float   = 0.50
@export var blackout_fade_time      : float   = 0.22
@export var blackout_hold_time      : float   = 1.05
@export var awakening_fade_time     : float   = 1.80
@export var incident_subtitle       : String  = "What--?! Someone's standing in the road!"
@export var post_crash_subtitle     : String  = "My head... The car is dead. I need to get out."

var _player              : CharacterBody3D = null
var _vehicle             : DriveableVehicle = null
var _vehicle_interaction : Node = null
var _spawn_marker        : Marker3D = null
var _incident_trigger    : Area3D = null
var _crash_obstacle      : StaticBody3D = null
var _crash_target        : Marker3D = null
var _silhouette_root     : Node3D = null
var _silhouette_rim_light: SpotLight3D = null
var _headlight_beam_l    : SpotLight3D = null
var _headlight_beam_r    : SpotLight3D = null

var _hud_layer      : CanvasLayer = null
var _hud_root       : Control = null
var _fade_rect      : ColorRect = null
var _subtitle_holder: VBoxContainer = null
var _subtitle_panel : PanelContainer = null
var _subtitle_label : Label = null

var _elapsed            : float = 0.0
var _intro_locked       : bool = false
var _fade_done          : bool = false
var _incident_triggered : bool = false
var _trigger_count      : int = 0

var _sub_active   : bool = false
var _sub_timer    : float = 0.0
var _sub_delay    : float = 0.0
var _sub_hold     : float = 0.0

var _crash_state         : CrashState = CrashState.NORMAL_DRIVING
var _state_timer         : float = 0.0
var _blackout_wrecked    : bool = false
var _awakening_lifted    : bool = false
var _auto_driving_active : bool = false
var _auto_wp_index       : int = 0


func _ready() -> void:
	_build_hud_overlay()
	_resolve_scene_nodes()
	_setup_headlight_beams()
	_setup_incident_trigger()
	_preload_silhouette()

	if not enabled:
		_finish_fade_immediately()
		return

	_start_prologue_in_car_a()


func _resolve_scene_nodes() -> void:
	_player = get_node_or_null(player_path) as CharacterBody3D
	_vehicle = get_node_or_null(vehicle_path) as DriveableVehicle
	if _player:
		_vehicle_interaction = _player.get_node_or_null("VehicleInteraction")
	_spawn_marker = get_node_or_null(spawn_marker_path) as Marker3D
	_incident_trigger = get_node_or_null(trigger_area_path) as Area3D
	_crash_obstacle = get_node_or_null(crash_obstacle_path) as StaticBody3D
	_crash_target = get_node_or_null(crash_target_path) as Marker3D


func _build_hud_overlay() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "PrologueHudLayer"
	_hud_layer.layer = 20
	add_child(_hud_layer)

	_hud_root = Control.new()
	_hud_root.name = "PrologueHudRoot"
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "BlackFadeRect"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0 if enabled else 0.0)
	_fade_rect.visible = enabled
	_hud_root.add_child(_fade_rect)

	# Subtitr uchun xavfsiz pastki hudud (VehiclePromptLabel [-180..-134] dan pastda
	# va ekranning pastki chetidan 56 px yuqorida joylashadi; hech qachon kesilmaydi).
	_subtitle_holder = VBoxContainer.new()
	_subtitle_holder.name = "SubtitleSafeArea"
	_subtitle_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_holder.alignment = BoxContainer.ALIGNMENT_END
	_subtitle_holder.anchor_left = 0.06
	_subtitle_holder.anchor_right = 0.94
	_subtitle_holder.anchor_top = 1.0
	_subtitle_holder.anchor_bottom = 1.0
	_subtitle_holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle_holder.offset_top = -130.0
	_subtitle_holder.offset_bottom = -56.0
	_hud_root.add_child(_subtitle_holder)

	var center := CenterContainer.new()
	center.name = "SubtitleCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_holder.add_child(center)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.name = "SubtitlePanel"
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.02, 0.03, 0.05, 0.64)
	panel_sb.set_corner_radius_all(8)
	panel_sb.content_margin_left = 22.0
	panel_sb.content_margin_right = 22.0
	panel_sb.content_margin_top = 9.0
	panel_sb.content_margin_bottom = 9.0
	_subtitle_panel.add_theme_stylebox_override("panel", panel_sb)
	_subtitle_panel.modulate.a = 0.0
	_subtitle_panel.visible = false
	center.add_child(_subtitle_panel)

	_subtitle_label = Label.new()
	_subtitle_label.name = "IntroSubtitleLabel"
	_subtitle_label.text = intro_subtitle
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 24)
	_subtitle_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.91))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.add_child(_subtitle_label)

	_hud_root.resized.connect(_update_subtitle_layout)
	_update_subtitle_layout()


func _update_subtitle_layout() -> void:
	if _subtitle_label == null or _hud_root == null:
		return
	var root_w : float = _hud_root.size.x
	if root_w <= 1.0:
		root_w = float(get_viewport().get_visible_rect().size.x)
	if root_w <= 1.0:
		root_w = 1920.0
	var max_w : float = minf(maxf(root_w * 0.78, 300.0), 940.0)
	var font : Font = _subtitle_label.get_theme_font("font")
	var font_sz : int = _subtitle_label.get_theme_font_size("font_size")
	var text_w : float = max_w
	if font != null and _subtitle_label.text != "":
		text_w = font.get_string_size(_subtitle_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x + 14.0
	_subtitle_label.custom_minimum_size.x = clampf(text_w, 120.0, max_w)


func _show_subtitle(msg: String, hold_sec: float, delay_sec: float = 0.0) -> void:
	if _subtitle_panel == null or _subtitle_label == null:
		return
	if msg == "":
		_sub_active = false
		_subtitle_panel.modulate.a = 0.0
		_subtitle_panel.visible = false
		return
	_subtitle_label.text = msg
	_update_subtitle_layout()
	_sub_active = true
	_sub_timer = 0.0
	_sub_delay = maxf(delay_sec, 0.0)
	_sub_hold = maxf(hold_sec, 0.2)
	if _sub_delay <= 0.0:
		_subtitle_panel.visible = true
	else:
		_subtitle_panel.visible = false
		_subtitle_panel.modulate.a = 0.0


func _update_subtitle(delta: float) -> void:
	if not _sub_active or _subtitle_panel == null:
		return
	_sub_timer += delta
	var sub_t := _sub_timer - _sub_delay
	if sub_t < 0.0:
		return
	_subtitle_panel.visible = true
	var fade_in_t := 0.35
	var fade_out_t := 0.60
	var total_t := fade_in_t + _sub_hold + fade_out_t
	if sub_t < fade_in_t:
		_subtitle_panel.modulate.a = clampf(sub_t / fade_in_t, 0.0, 1.0)
	elif sub_t < fade_in_t + _sub_hold:
		_subtitle_panel.modulate.a = 1.0
	elif sub_t < total_t:
		_subtitle_panel.modulate.a = clampf(1.0 - (sub_t - fade_in_t - _sub_hold) / fade_out_t, 0.0, 1.0)
	else:
		_subtitle_panel.modulate.a = 0.0
		_subtitle_panel.visible = false
		_sub_active = false


func _setup_incident_trigger() -> void:
	_incident_triggered = false
	_trigger_count = 0
	if _incident_trigger == null:
		push_warning("PrologueController: PrologueIncidentTrigger topilmadi")
		return
	_incident_trigger.collision_layer = 0
	_incident_trigger.collision_mask = 1
	_incident_trigger.monitoring = true
	_incident_trigger.monitorable = false
	if not _incident_trigger.body_entered.is_connected(_on_incident_trigger_body_entered):
		_incident_trigger.body_entered.connect(_on_incident_trigger_body_entered)


# ── CRASH-1: Siluet modelini yuklash (kadr qotmasligi uchun oldindan tayyor) ───
func _preload_silhouette() -> void:
	if _silhouette_root != null and is_instance_valid(_silhouette_root):
		return
	var holder := Node3D.new()
	holder.name = "PrologueSilhouette"
	holder.visible = false
	add_child(holder)

	var loaded := false
	if silhouette_scene_path != "" and ResourceLoader.exists(silhouette_scene_path):
		var res := ResourceLoader.load(silhouette_scene_path)
		if res is PackedScene:
			var model := (res as PackedScene).instantiate() as Node3D
			if model != null:
				model.scale = Vector3(silhouette_scale, silhouette_scale, silhouette_scale)
				_apply_silhouette_material(model)
				holder.add_child(model)
				loaded = true

	if not loaded:
		_build_fallback_silhouette(holder)

	# CRASH-1A: Qorong'i o'rmon fonidan qiyofa ajralib turishi uchun mayin sovuq oy nuri (rim light)
	var rim_spot := SpotLight3D.new()
	rim_spot.name = "SilhouetteRimLight"
	rim_spot.light_color = Color(0.55, 0.68, 0.96)
	rim_spot.light_energy = 2.2
	rim_spot.spot_range = 6.0
	rim_spot.spot_angle = 46.0
	rim_spot.spot_angle_attenuation = 1.4
	rim_spot.shadow_enabled = false
	rim_spot.position = Vector3(0.35, 2.75, -2.35)
	holder.add_child(rim_spot)
	rim_spot.look_at_from_position(holder.to_global(rim_spot.position), holder.to_global(Vector3(0.0, 1.05, 0.0)), Vector3.UP)
	rim_spot.visible = false
	_silhouette_rim_light = rim_spot

	# Yashirin paytda pastda saqlanadi; faqat INCIDENT paytida yo'lda ko'rsatiladi
	holder.global_position = Vector3(silhouette_pos.x, -50.0, silhouette_pos.z)
	_silhouette_root = holder


func _setup_headlight_beams() -> void:
	if _vehicle == null or not is_instance_valid(_vehicle):
		return
	var lights_root := _vehicle.get_node_or_null("Lights")
	var parent_node : Node = lights_root if lights_root != null else _vehicle
	if _headlight_beam_l != null and is_instance_valid(_headlight_beam_l):
		return
	for side_idx in range(2):
		var beam := SpotLight3D.new()
		beam.name = "PrologueBeamL" if side_idx == 0 else "PrologueBeamR"
		beam.position = Vector3(-0.60 if side_idx == 0 else 0.60, 0.70, -2.46)
		beam.rotation_degrees = Vector3(-2.5, 0.0, 0.0)
		beam.light_color = Color(0.95, 0.90, 0.76)
		beam.light_energy = 6.5
		beam.spot_range = 34.0
		beam.spot_angle = 26.0
		beam.spot_angle_attenuation = 1.65
		beam.spot_attenuation = 1.15
		beam.shadow_enabled = false
		parent_node.add_child(beam)
		if side_idx == 0:
			_headlight_beam_l = beam
		else:
			_headlight_beam_r = beam
	_sync_headlight_beams()


func _sync_headlight_beams() -> void:
	if _vehicle == null or not is_instance_valid(_vehicle):
		return
	var hl_l := _vehicle.headlight_l
	var hl_r := _vehicle.headlight_r
	var wrecked := bool(_vehicle.get("is_wrecked"))
	if _headlight_beam_l and is_instance_valid(_headlight_beam_l):
		_headlight_beam_l.visible = hl_l.visible if hl_l else _vehicle.headlights_on
		_headlight_beam_l.light_energy = (hl_l.light_energy * 1.4 if hl_l else 0.8) if wrecked else (hl_l.light_energy * 2.6 if hl_l else 6.5)
		_headlight_beam_l.spot_range = 16.0 if wrecked else 34.0
		_headlight_beam_l.light_color = hl_l.light_color if hl_l else Color(0.95, 0.90, 0.76)
	if _headlight_beam_r and is_instance_valid(_headlight_beam_r):
		_headlight_beam_r.visible = (hl_r.visible if hl_r else _vehicle.headlights_on) and not wrecked
		_headlight_beam_r.light_energy = hl_r.light_energy * 2.6 if hl_r else 6.5
		_headlight_beam_r.spot_range = 34.0
		_headlight_beam_r.light_color = hl_r.light_color if hl_r else Color(0.95, 0.90, 0.76)


func _apply_silhouette_material(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in range(mi.mesh.get_surface_count()):
			var base_m := mi.get_active_material(s)
			if base_m == null:
				base_m = mi.mesh.surface_get_material(s)
			if base_m is StandardMaterial3D:
				var m := (base_m as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.albedo_color = silhouette_tint
				m.metallic = 0.0
				m.metallic_specular = 0.18
				m.roughness = 0.78
				m.rim_enabled = true
				m.rim = 0.55
				m.rim_tint = 0.75
				mi.set_surface_override_material(s, m)
	for c in node.get_children():
		_apply_silhouette_material(c)


func _build_fallback_silhouette(parent: Node3D) -> void:
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.03, 0.03, 0.04)
	dark_mat.roughness = 0.96
	dark_mat.metallic = 0.0
	var body_mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 1.95
	body_mi.mesh = cap
	body_mi.material_override = dark_mat
	body_mi.position = Vector3(0.0, 0.98, 0.0)
	parent.add_child(body_mi)


func _show_silhouette() -> void:
	if _silhouette_root == null:
		_preload_silhouette()
	if _silhouette_root:
		_silhouette_root.global_position = silhouette_pos
		_silhouette_root.rotation = Vector3.ZERO
		_silhouette_root.visible = true
	if _silhouette_rim_light and is_instance_valid(_silhouette_rim_light):
		_silhouette_rim_light.visible = true


func _hide_silhouette() -> void:
	if _silhouette_rim_light and is_instance_valid(_silhouette_rim_light):
		_silhouette_rim_light.visible = false
	if _silhouette_root and is_instance_valid(_silhouette_root):
		_silhouette_root.visible = false


func _start_prologue_in_car_a() -> void:
	if _vehicle == null or _player == null:
		push_warning("PrologueController: BrokenCar yoki Player topilmadi")
		_finish_fade_immediately()
		return

	_crash_state = CrashState.NORMAL_DRIVING
	_state_timer = 0.0
	_blackout_wrecked = false
	_awakening_lifted = false
	_auto_driving_active = automatic_prologue_driving
	_auto_wp_index = 0
	_hide_silhouette()

	if _spawn_marker:
		_vehicle.global_transform = _spawn_marker.global_transform
	_vehicle.velocity = Vector3.ZERO
	_vehicle.set("_speed_mps", 0.0)
	_vehicle.set("_steer_angle", 0.0)
	_vehicle.set_scripted_control(false)
	if _vehicle.is_door_open():
		_vehicle.close_driver_door(0.0)
	_vehicle.set_occupied(true)
	_vehicle.set_driving_active(false)

	var seat_xf : Transform3D = _vehicle.get_driver_seat_transform()
	var eye_h : float = _vehicle.get_driver_seat_eye_height()
	var eye_fwd : float = _vehicle.get_driver_seat_eye_forward()
	if _player.has_method("enter_vehicle_immediate"):
		_player.enter_vehicle_immediate(seat_xf, eye_h, eye_fwd, _vehicle)
	if _player.has_method("clear_camera_shake"):
		_player.clear_camera_shake()

	if _vehicle_interaction and _vehicle_interaction.has_method("set_initial_seated_vehicle"):
		_vehicle_interaction.set_initial_seated_vehicle(_vehicle)
	if _vehicle_interaction and _vehicle_interaction.has_method("set_prologue_intro_active"):
		_vehicle_interaction.set_prologue_intro_active(true)

	_elapsed = 0.0
	_intro_locked = true
	_fade_done = false
	if intro_subtitle != "":
		_show_subtitle(intro_subtitle, subtitle_duration, subtitle_delay)
	if control_unlock_delay <= 0.0:
		_unlock_intro_controls()
	if fade_in_duration <= 0.0:
		_finish_fade_immediately()
	print("[PROLOGUE-1] Started seated inside Car A at %s" % _vehicle.global_position)


func _process(delta: float) -> void:
	if not enabled:
		return

	_elapsed += delta
	_update_subtitle(delta)
	_sync_headlight_beams()

	# 1. Dastlabki qora ekrandan ochilish (faqat NORMAL_DRIVING bosqichida)
	if _crash_state == CrashState.NORMAL_DRIVING:
		if not _fade_done and _fade_rect:
			var fade_start := 0.15
			if _elapsed < fade_start:
				_fade_rect.color.a = 1.0
			else:
				var t := clampf((_elapsed - fade_start) / maxf(fade_in_duration, 0.05), 0.0, 1.0)
				var eased := 1.0 - pow(1.0 - t, 2.6)
				_fade_rect.color.a = clampf(1.0 - eased, 0.0, 1.0)
				if t >= 1.0:
					_fade_rect.color.a = 0.0
					_fade_rect.visible = false
					_fade_done = true
		if _intro_locked and _elapsed >= control_unlock_delay:
			_unlock_intro_controls()
		return

	# 2. CRASH-1 vizual/hud bosqichlari (IMPACT / BLACKOUT / AWAKENING)
	if _crash_state == CrashState.IMPACT:
		_state_timer += delta
		var t_imp := clampf(_state_timer / maxf(impact_shake_duration, 0.05), 0.0, 1.0)
		var decay := pow(1.0 - t_imp, 1.8)
		if _player and _player.has_method("set_camera_shake"):
			var sx := sin(_state_timer * 62.0) * 0.075 * decay
			var sy := cos(_state_timer * 50.0) * 0.052 * decay
			var sroll := sin(_state_timer * 42.0) * 0.068 * decay
			_player.set_camera_shake(Vector3(sx, sy, 0.0), sroll)
		if _state_timer >= impact_shake_duration:
			_enter_crash_state(CrashState.BLACKOUT)

	elif _crash_state == CrashState.BLACKOUT:
		_state_timer += delta
		var alpha := clampf(_state_timer / maxf(blackout_fade_time, 0.05), 0.0, 1.0)
		if _fade_rect:
			_fade_rect.visible = true
			_fade_rect.color.a = alpha
		if _player and _player.has_method("clear_camera_shake"):
			_player.clear_camera_shake()
		if not _blackout_wrecked and _state_timer >= blackout_fade_time + 0.05:
			_blackout_wrecked = true
			_hide_silhouette()
			if _vehicle and is_instance_valid(_vehicle):
				if _vehicle.has_method("set_wrecked"):
					_vehicle.set_wrecked(true)
				else:
					_vehicle.set_drivable(false)
			if _player and _player.has_method("set_look"):
				_player.set_look(-15.0, 0.0, 0.0)
		if _state_timer >= blackout_fade_time + blackout_hold_time:
			_enter_crash_state(CrashState.AWAKENING)

	elif _crash_state == CrashState.AWAKENING:
		_state_timer += delta
		var t_aw := clampf(_state_timer / maxf(awakening_fade_time, 0.05), 0.0, 1.0)
		var eased_aw := pow(t_aw, 1.55)
		if _fade_rect:
			_fade_rect.color.a = clampf(1.0 - eased_aw, 0.0, 1.0)
			_fade_rect.visible = _fade_rect.color.a > 0.001
		if not _awakening_lifted:
			_awakening_lifted = true
			if _player and _player.has_method("set_look"):
				_player.set_look(0.0, 0.0, 1.45)
			if post_crash_subtitle != "":
				_show_subtitle(post_crash_subtitle, 4.5, 0.20)
		if t_aw >= 1.0:
			if _fade_rect:
				_fade_rect.color.a = 0.0
				_fade_rect.visible = false
			_enter_crash_state(CrashState.POST_CRASH)


func _physics_process(delta: float) -> void:
	if not enabled:
		return

	if _crash_state == CrashState.NORMAL_DRIVING:
		if automatic_prologue_driving and _auto_driving_active:
			_update_auto_prologue_driving()
		return

	if _crash_state == CrashState.INCIDENT:
		_state_timer += delta
		if _vehicle and is_instance_valid(_vehicle):
			var spd := _vehicle.get_speed()
			# CRASH-1A: siluetni haydovchi ko'z oldida aniq ushlab qisqa tormoz reaksiya berish
			if spd > 5.4:
				_vehicle.set_scripted_control(true, 0.0, 0.0, 0.52)
			else:
				_vehicle.set_scripted_control(true, 0.48, 0.0, 0.0)
		if _player and _player.has_method("set_camera_shake"):
			_player.set_camera_shake(
				Vector3(sin(_state_timer * 24.0) * 0.004, cos(_state_timer * 20.0) * 0.004, 0.0),
				sin(_state_timer * 14.0) * 0.005
			)
		if _state_timer >= incident_duration:
			_enter_crash_state(CrashState.LOSS_OF_CONTROL)

	elif _crash_state == CrashState.LOSS_OF_CONTROL:
		_state_timer += delta
		if _vehicle == null or not is_instance_valid(_vehicle):
			_enter_crash_state(CrashState.IMPACT)
			return

		var obs_pos := _crash_obstacle.global_position if _crash_obstacle != null else fallback_crash_pos
		var car_pos := _vehicle.global_position
		# Mashina siluet yonidan o'ngga keskin burilib o'tmaguncha qiyofa ko'rinib turadi
		if car_pos.z < silhouette_pos.z - 2.0:
			_hide_silhouette()
		# Avval siluetni chetlab o'ng yelka nuqtasiga, so'ng to'g'ri CrashObstacle ga burilish
		var aim_pt := swerve_waypoint_pos if car_pos.z > (swerve_waypoint_pos.z + 1.2) else obs_pos
		var fwd := -_vehicle.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
		var to_aim := aim_pt - car_pos
		to_aim.y = 0.0
		to_aim = to_aim.normalized() if to_aim.length_squared() > 0.0001 else fwd
		var signed_angle := atan2(fwd.cross(to_aim).y, fwd.dot(to_aim))
		var steer_cmd := clampf(signed_angle / deg_to_rad(18.0), -1.0, 1.0)
		_vehicle.set_scripted_control(true, 1.0, steer_cmd, 0.0)

		if _player and _player.has_method("set_camera_shake"):
			var lean_blend := clampf(_state_timer / 0.25, 0.0, 1.0)
			var lateral_roll := clampf(-steer_cmd, -1.0, 1.0) * 0.036 * lean_blend
			_player.set_camera_shake(
				Vector3(sin(_state_timer * 36.0) * 0.015, cos(_state_timer * 31.0) * 0.012, 0.0),
				lateral_roll + sin(_state_timer * 19.0) * 0.014
			)

		var hit_obstacle := false
		if _vehicle.is_on_wall():
			for ci in range(_vehicle.get_slide_collision_count()):
				var col := _vehicle.get_slide_collision(ci)
				if col != null and _crash_obstacle != null and col.get_collider() == _crash_obstacle:
					hit_obstacle = true
					break
			if not hit_obstacle and Vector2(car_pos.x - obs_pos.x, car_pos.z - obs_pos.z).length() <= 3.35:
				hit_obstacle = true
		if not hit_obstacle and Vector2(car_pos.x - obs_pos.x, car_pos.z - obs_pos.z).length() <= 2.65:
			hit_obstacle = true

		if hit_obstacle or _state_timer >= loss_control_max_time:
			_enter_crash_state(CrashState.IMPACT)


func _enter_crash_state(next_state: CrashState) -> void:
	_crash_state = next_state
	_state_timer = 0.0

	match next_state:
		CrashState.INCIDENT:
			_auto_driving_active = false
			_fade_done = true
			if _fade_rect:
				_fade_rect.color.a = 0.0
				_fade_rect.visible = false
			if _intro_locked:
				_intro_locked = false
			if _vehicle_interaction and _vehicle_interaction.has_method("set_prologue_intro_active"):
				_vehicle_interaction.set_prologue_intro_active(true)
			if _vehicle and is_instance_valid(_vehicle):
				_vehicle.set_scripted_control(false)
				_vehicle.set_driving_active(false)
			_show_silhouette()
			if incident_subtitle != "":
				_show_subtitle(incident_subtitle, 1.6, 0.0)
			print("[CRASH-1] State -> INCIDENT (silhouette shown at %s)" % silhouette_pos)

		CrashState.LOSS_OF_CONTROL:
			print("[CRASH-1] State -> LOSS_OF_CONTROL (swerving toward CrashObstacle)")

		CrashState.IMPACT:
			if _vehicle and is_instance_valid(_vehicle):
				_vehicle.set_scripted_control(false)
				_vehicle.set_driving_active(false)
				_vehicle.set("_speed_mps", 0.0)
				_vehicle.velocity = Vector3.ZERO
			print("[CRASH-1] State -> IMPACT at %s" % (_vehicle.global_position if _vehicle else Vector3.ZERO))

		CrashState.BLACKOUT:
			_blackout_wrecked = false
			print("[CRASH-1] State -> BLACKOUT")

		CrashState.AWAKENING:
			_awakening_lifted = false
			print("[CRASH-1] State -> AWAKENING (Car A wrecked=%s)" % (_vehicle.get("is_wrecked") if _vehicle else true))

		CrashState.POST_CRASH:
			_auto_driving_active = false
			_hide_silhouette()
			if _player and _player.has_method("clear_camera_shake"):
				_player.clear_camera_shake()
			if _vehicle and is_instance_valid(_vehicle):
				if _vehicle.has_method("set_wrecked"):
					_vehicle.set_wrecked(true)
				_vehicle.set_scripted_control(false)
				_vehicle.set_driving_active(false)
			if _vehicle_interaction and _vehicle_interaction.has_method("set_prologue_intro_active"):
				_vehicle_interaction.set_prologue_intro_active(false)
			crash_sequence_finished.emit()
			print("[CRASH-1] State -> POST_CRASH (Car A disabled, exit unlocked)")

	crash_state_changed.emit(int(next_state))


func _update_auto_prologue_driving() -> void:
	if _vehicle == null or not is_instance_valid(_vehicle) or not _vehicle.can_drive():
		return
	if _vehicle.get("_driving_active"):
		_vehicle.set_driving_active(false)

	if _elapsed < auto_start_delay:
		_vehicle.set_scripted_control(true, 0.0, 0.0, 0.25)
		return

	var car_pos := _vehicle.global_position
	var aim_pt := Vector3(-1.0, 0.0, -20.0)
	if not auto_road_waypoints.is_empty():
		while _auto_wp_index < auto_road_waypoints.size() - 1:
			var wp := auto_road_waypoints[_auto_wp_index]
			var flat_dist := Vector2(car_pos.x - wp.x, car_pos.z - wp.z).length()
			if flat_dist <= 3.5 or car_pos.z <= wp.z + 1.5:
				_auto_wp_index += 1
			else:
				break
		aim_pt = auto_road_waypoints[mini(_auto_wp_index, auto_road_waypoints.size() - 1)]

	var fwd := -_vehicle.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD

	var to_aim := aim_pt - car_pos
	to_aim.y = 0.0
	if to_aim.length_squared() < 1.0:
		to_aim = Vector3(-1.0 - car_pos.x, 0.0, -8.0).normalized()
	else:
		to_aim = to_aim.normalized()

	var signed_angle := atan2(fwd.cross(to_aim).y, fwd.dot(to_aim))
	var steer_cmd := clampf(signed_angle / deg_to_rad(20.0), -0.65, 0.65)
	var max_fwd : float = maxf(float(_vehicle.get("max_forward_speed")), 1.0)
	var throttle_cmd := clampf(auto_cruise_speed_mps / max_fwd, 0.15, 1.0)
	_vehicle.set_scripted_control(true, throttle_cmd, steer_cmd, 0.0)


func _unlock_intro_controls() -> void:
	if not _intro_locked:
		return
	_intro_locked = false
	if _crash_state == CrashState.NORMAL_DRIVING:
		if automatic_prologue_driving:
			if _vehicle_interaction and _vehicle_interaction.has_method("set_prologue_intro_active"):
				_vehicle_interaction.set_prologue_intro_active(true)
			if _vehicle and is_instance_valid(_vehicle):
				_vehicle.set_driving_active(false)
			print("[PROLOGUE-AUTO-1] Intro fade revealed (automatic driving active, mouse look free)")
		else:
			if _vehicle_interaction and _vehicle_interaction.has_method("set_prologue_intro_active"):
				_vehicle_interaction.set_prologue_intro_active(false)
			if _vehicle and is_instance_valid(_vehicle):
				_vehicle.set_driving_active(_vehicle.can_drive())
			print("[PROLOGUE-1] Intro control unlocked (manual dev mode)")
	intro_finished.emit()


func _finish_fade_immediately() -> void:
	_fade_done = true
	if _fade_rect:
		_fade_rect.color.a = 0.0
		_fade_rect.visible = false
	_unlock_intro_controls()


func _on_incident_trigger_body_entered(body: Node3D) -> void:
	if _incident_triggered or body == null:
		return
	if body != _vehicle:
		return
	if not (body is DriveableVehicle):
		return
	var dv := body as DriveableVehicle
	if dv.get_vehicle_role() != DriveableVehicle.VehicleRole.CAR_A:
		return
	if not dv.is_occupied() or _player == null or not _player.is_in_vehicle():
		return

	_auto_driving_active = false
	_incident_triggered = true
	_trigger_count += 1
	if _incident_trigger:
		_incident_trigger.set_deferred("monitoring", false)
	print("[PROLOGUE-1] Incident trigger reached by Car A at %s" % dv.global_position)
	incident_trigger_reached.emit(dv)

	if crash_enabled and _crash_state == CrashState.NORMAL_DRIVING:
		_enter_crash_state(CrashState.INCIDENT)


# ── Holat / test / tashqi tekshiruv interfeysi ──────────────────────────────
func is_intro_locked() -> bool:
	return _intro_locked

func is_auto_driving() -> bool:
	return automatic_prologue_driving and _auto_driving_active and _crash_state == CrashState.NORMAL_DRIVING

func has_incident_triggered() -> bool:
	return _incident_triggered

func get_trigger_count() -> int:
	return _trigger_count

func get_fade_alpha() -> float:
	return _fade_rect.color.a if _fade_rect else 0.0

func get_subtitle_text() -> String:
	return _subtitle_label.text if (_subtitle_panel and _subtitle_panel.visible and _subtitle_label) else ""

func get_crash_state() -> CrashState:
	return _crash_state

func is_crash_active() -> bool:
	return _crash_state != CrashState.NORMAL_DRIVING and _crash_state != CrashState.POST_CRASH

func get_silhouette_node() -> Node3D:
	return _silhouette_root
