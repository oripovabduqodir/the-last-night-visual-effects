## interaction_manager.gd
## THE LAST NIGHT — Stage 5 INT-1
## Kamera oldiga RayCast3D orqali dunyo interaktivlarini aniqlovchi va
## VehicleInteraction ustuvorligini saqlagan holda minimal HUD ko'rsatuvchi tizim.

class_name InteractionManager
extends Node

const InteractableClass := preload("res://scripts/interactable.gd")

signal target_changed(new_target: Area3D)
signal interaction_executed(target: Area3D)

@export_group("Detection")
@export var max_interact_distance  : float = 2.5
@export var ray_collision_mask     : int   = 1
@export var show_crosshair_on_foot : bool  = true

var _player              : CharacterBody3D = null
var _camera              : Camera3D = null
var _vehicle_interaction : Node = null
var _ray                 : RayCast3D = null
var _prologue_controller : Node = null

var _hud_layer      : CanvasLayer = null
var _hud_root       : Control = null
var _crosshair      : ColorRect = null
var _prompt_holder  : CenterContainer = null
var _prompt_panel   : PanelContainer = null
var _prompt_label   : Label = null

var _current_target : Area3D = null
var _busy           : bool = false


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	if _player == null:
		push_warning("InteractionManager: Player (CharacterBody3D) topilmadi")
		set_process(false)
		set_physics_process(false)
		return
	_camera = _player.get_node_or_null("Camera3D") as Camera3D
	_vehicle_interaction = _player.get_node_or_null("VehicleInteraction")
	if _camera != null:
		_setup_raycast()
	_build_hud()


func _setup_raycast() -> void:
	var existing := _camera.get_node_or_null("InteractionRay") as RayCast3D
	if existing != null:
		_ray = existing
	else:
		_ray = RayCast3D.new()
		_ray.name = "InteractionRay"
		_camera.add_child(_ray)
	_ray.position = Vector3.ZERO
	_ray.target_position = Vector3(0.0, 0.0, -max_interact_distance)
	_ray.collision_mask = ray_collision_mask
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = true
	_ray.enabled = true
	_ray.hit_from_inside = false
	_ray.add_exception(_player)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "InteractionHudLayer"
	_hud_layer.layer = 12
	add_child(_hud_layer)

	_hud_root = Control.new()
	_hud_root.name = "InteractionHudRoot"
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	# Ekran markazida minimal nuqta (krossheyr)
	_crosshair = ColorRect.new()
	_crosshair.name = "CenterCrosshair"
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -2.0
	_crosshair.offset_right = 2.0
	_crosshair.offset_top = -2.0
	_crosshair.offset_bottom = 2.0
	_crosshair.color = Color(0.92, 0.92, 0.88, 0.42)
	_crosshair.visible = false
	_hud_root.add_child(_crosshair)

	# Kontekstli matn markazdan pastroqda joylashadi (VehiclePromptLabel [-180..-134] va
	# SubtitleSafeArea [-130..-56] bilan umuman kesishmaydi).
	_prompt_holder = CenterContainer.new()
	_prompt_holder.name = "InteractionPromptHolder"
	_prompt_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_holder.anchor_left = 0.08
	_prompt_holder.anchor_right = 0.92
	_prompt_holder.anchor_top = 0.5
	_prompt_holder.anchor_bottom = 0.5
	_prompt_holder.offset_top = 24.0
	_prompt_holder.offset_bottom = 68.0
	_hud_root.add_child(_prompt_holder)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "InteractionPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.60)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_prompt_panel.add_theme_stylebox_override("panel", sb)
	_prompt_panel.visible = false
	_prompt_holder.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.name = "InteractionPromptLabel"
	_prompt_label.text = ""
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 20)
	_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt_label)


func _physics_process(_delta: float) -> void:
	if _player == null or _camera == null or _ray == null:
		return

	if _is_world_interaction_suppressed():
		_set_current_target(null)
		_update_hud_visuals(true)
		return

	_ray.target_position = Vector3(0.0, 0.0, -max_interact_distance)
	_ray.force_raycast_update()

	var found : Area3D = null
	if _ray.is_colliding():
		var hit := _ray.get_collider()
		var hit_dist := _camera.global_position.distance_to(_ray.get_collision_point())
		var candidate := _resolve_interactable(hit)
		if candidate != null and candidate.can_interact(_player) and hit_dist <= minf(max_interact_distance, float(candidate.get("max_distance"))):
			found = candidate

	_set_current_target(found)
	_update_hud_visuals(false)


func _is_world_interaction_suppressed() -> bool:
	if _busy:
		return true
	if _player.has_method("is_in_vehicle") and _player.is_in_vehicle():
		return true
	if _player.has_method("is_controls_locked") and _player.is_controls_locked():
		return true
	if _player.get("external_interaction_locked") == true:
		return true
	if _vehicle_interaction != null and _vehicle_interaction.has_method("has_interaction_priority"):
		if _vehicle_interaction.has_interaction_priority():
			return true
	return false


func _is_screen_blacked_out() -> bool:
	if _prologue_controller == null or not is_instance_valid(_prologue_controller):
		var cs := get_tree().current_scene
		if cs != null:
			_prologue_controller = cs.get_node_or_null("PrologueController")
	if _prologue_controller != null and _prologue_controller.has_method("get_fade_alpha"):
		return float(_prologue_controller.get_fade_alpha()) > 0.15
	return false


func _resolve_interactable(obj: Object) -> Area3D:
	if obj == null or not (obj is Node):
		return null
	if is_instance_of(obj, InteractableClass):
		return obj as Area3D
	var node := obj as Node
	for c in node.get_children():
		if is_instance_of(c, InteractableClass):
			return c as Area3D
	var parent := node.get_parent()
	if is_instance_of(parent, InteractableClass):
		return parent as Area3D
	return null


func _set_current_target(next_target: Area3D) -> void:
	if _current_target == next_target:
		return
	if _current_target != null and is_instance_valid(_current_target):
		_current_target.unfocused.emit(_player)
	_current_target = next_target
	if _current_target != null and is_instance_valid(_current_target):
		_current_target.focused.emit(_player)
	target_changed.emit(_current_target)


func _update_hud_visuals(suppressed: bool) -> void:
	if _crosshair != null:
		var in_veh : bool = _player != null and _player.has_method("is_in_vehicle") and _player.is_in_vehicle()
		var show_dot := show_crosshair_on_foot and not in_veh and not _is_screen_blacked_out()
		_crosshair.visible = show_dot
		if _current_target != null and not suppressed:
			_crosshair.offset_left = -3.0
			_crosshair.offset_right = 3.0
			_crosshair.offset_top = -3.0
			_crosshair.offset_bottom = 3.0
			_crosshair.color = Color(0.98, 0.96, 0.88, 0.92)
		else:
			_crosshair.offset_left = -2.0
			_crosshair.offset_right = 2.0
			_crosshair.offset_top = -2.0
			_crosshair.offset_bottom = 2.0
			_crosshair.color = Color(0.92, 0.92, 0.88, 0.42)

	if _prompt_panel != null and _prompt_label != null:
		if not suppressed and _current_target != null and is_instance_valid(_current_target):
			var txt : String = str(_current_target.get_prompt_display())
			_prompt_label.text = txt
			_prompt_panel.visible = txt != ""
		else:
			_prompt_label.text = ""
			_prompt_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not _is_interact_press(event):
		return
	if _busy or _current_target == null or not is_instance_valid(_current_target):
		return
	if _is_world_interaction_suppressed():
		return

	get_viewport().set_input_as_handled()
	_execute_interaction(_current_target)


func _is_interact_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return false
		return k.keycode == KEY_E or k.physical_keycode == KEY_E
	return event.is_action_pressed("interact")


func _execute_interaction(target: Area3D) -> void:
	if _busy or target == null or not is_instance_valid(target) or not target.can_interact(_player):
		return
	_busy = true
	if _prompt_panel:
		_prompt_panel.visible = false

	var anim_kind : String = str(target.get("animation_type"))
	var delay : float = clampf(float(target.get("contact_delay")), 0.0, 0.8)
	var played_anim := false
	if _player and _player.has_method("play_interaction_animation") and anim_kind != "none":
		played_anim = bool(_player.play_interaction_animation(anim_kind))

	if played_anim and delay > 0.01:
		await get_tree().create_timer(delay).timeout

	# Transportga o'tib ketilgan bo'lsa dunyo interaksiyasi bekor qilinadi
	var aborted : bool = _player == null or not is_instance_valid(_player) \
		or (_player.has_method("is_in_vehicle") and bool(_player.is_in_vehicle())) \
		or (_vehicle_interaction != null and _vehicle_interaction.has_method("has_interaction_priority") and bool(_vehicle_interaction.has_interaction_priority()))

	if not aborted and is_instance_valid(target) and target.can_interact(_player):
		target.trigger(_player)
		interaction_executed.emit(target)

	# H-2: qo'l animatsiyasi tugashini kutib, qo'llarni xavfsiz yashirin holatga qaytarish
	if played_anim and _player and is_instance_valid(_player) and _player.has_method("is_fp_interaction_active"):
		var guard_t := 0.0
		while _player.is_fp_interaction_active() and guard_t < 2.2:
			await get_tree().process_frame
			guard_t += get_process_delta_time()
		if guard_t >= 2.2 and _player.has_method("clear_interaction_state"):
			_player.clear_interaction_state()
	elif _player and is_instance_valid(_player) and _player.has_method("clear_interaction_state"):
		_player.clear_interaction_state()

	_set_current_target(null)
	_busy = false


# ── Tekshiruv / test interfeysi ─────────────────────────────────────────────
func get_current_target() -> Area3D:
	return _current_target

func get_prompt_text() -> String:
	return _prompt_label.text if (_prompt_panel and _prompt_panel.visible and _prompt_label) else ""

func is_prompt_visible() -> bool:
	return _prompt_panel != null and _prompt_panel.visible

func is_crosshair_visible() -> bool:
	return _crosshair != null and _crosshair.visible

func is_busy() -> bool:
	return _busy
