## vehicle_interaction.gd
## THE LAST NIGHT — Mashinaga kirish / chiqish interaksiyasi
## Player'ga bola sifatida qo'shiladi (Player controller almashtirilmaydi).
##
## Vazifalari:
##   • Haydovchi eshigi yaqinida "E - Enter Vehicle" ko'rsatish
##   • E bosilganda silliq kirish ketma-ketligi (qo'l animatsiyasi + kamera)
##   • O'tirganda "E - Exit Vehicle" ko'rsatish
##   • E bosilganda eshikdan tashqariga chiqish va harakatni tiklash
##   • Animatsiya davomida takroriy E bosishlarni bloklash
##
## Mashina tomoni barqaror: mashina API'si (broken_car.gd) orqali ishlaydi,
## shuning uchun keyinchalik boshqa mashinalar ham shu tizimga ulanadi.

extends Node

const VEHICLE_GROUP := "vehicles"

@export_group("Interaction")
@export var interact_distance    : float = 2.3   # Eshikdan qancha masofada prompt chiqadi
@export var enter_duration       : float = 1.15  # O'rindiqqa o'tish davomiyligi
@export var exit_duration        : float = 0.95  # Tashqariga chiqish davomiyligi
@export var hand_anim_delay      : float = 0.25  # Qo'l animatsiyasidan keyin tween boshlanishi
@export var door_open_duration   : float = 0.60  # Eshik ochilish davomiyligi
@export var door_close_duration  : float = 0.45  # Eshik yopilish davomiyligi

var _player            : CharacterBody3D
var _inventory         : Node = null
var _current_vehicle   : Node3D = null
var _near_vehicle    : Node3D = null
var _busy            : bool   = false
var _notice_text     : String = ""
var _notice_timer    : float  = 0.0
var _prev_w_down     : bool   = false
var _prologue_intro_active : bool = false

var _prompt_layer : CanvasLayer
var _prompt_label : Label


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	if _player == null:
		push_warning("VehicleInteraction: player (CharacterBody3D) topilmadi")
		set_process(false)
		return
	_inventory = _player.get_node_or_null("PlayerInventory")
	_build_prompt_ui()


# ════════════════════════════════════════════════════════════════════════════
# PROMPT UI (CanvasLayer + Label — ekranning pastki qismida)
# ════════════════════════════════════════════════════════════════════════════
func _build_prompt_ui() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "VehiclePromptLayer"
	_prompt_layer.layer = 10
	add_child(_prompt_layer)

	var root := Control.new()
	root.name = "VehiclePromptRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_layer.add_child(root)

	_prompt_label = Label.new()
	_prompt_label.name = "VehiclePromptLabel"
	_prompt_label.text = ""
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Pastki markazda joylashuv (anchor: 0.5, 1.0)
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_left = -240.0
	_prompt_label.offset_right = 240.0
	_prompt_label.offset_top = -180.0
	_prompt_label.offset_bottom = -134.0
	_prompt_label.visible = false

	root.add_child(_prompt_label)


func _set_prompt(text: String) -> void:
	if _prompt_label == null:
		return
	_prompt_label.text = text
	_prompt_label.visible = text != ""


## PROLOGUE-1: o'yin boshlanganda o'yinchini tashqi animatsiyasiz mavjud mashinaga ulash.
func set_initial_seated_vehicle(vehicle: Node3D) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		return
	_busy = false
	_near_vehicle = null
	_current_vehicle = vehicle
	_notice_text = ""
	_notice_timer = 0.0
	if _player:
		_player.external_interaction_locked = true
	_set_prompt("")


func set_prologue_intro_active(active: bool) -> void:
	_prologue_intro_active = active
	if active:
		_set_prompt("")


func has_interaction_priority() -> bool:
	return _busy or _prologue_intro_active or _current_vehicle != null or _near_vehicle != null


# ════════════════════════════════════════════════════════════════════════════
# HAR KADRDAGI HOLAT
# ════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if _player == null:
		return

	if _notice_timer > 0.0:
		_notice_timer = maxf(0.0, _notice_timer - delta)
		if _notice_timer <= 0.0:
			_notice_text = ""

	var w_down := Input.is_action_pressed("move_forward") \
		or Input.is_key_pressed(KEY_W) \
		or Input.is_physical_key_pressed(KEY_W) \
		or Input.is_key_pressed(KEY_UP)
	var w_just_pressed := w_down and not _prev_w_down
	_prev_w_down = w_down

	# Animatsiya ketayotgan bo'lsa — prompt ham, interaksiya ham yo'q
	if _busy:
		_set_prompt("")
		_player.external_interaction_locked = true
		return

	# Mashina ichida — faqat to'xtaganda chiqishga ruxsat
	if _current_vehicle != null:
		if _prologue_intro_active:
			_set_prompt("")
			_player.external_interaction_locked = true
			return
		if w_just_pressed and _current_vehicle.has_method("can_drive") and not _current_vehicle.can_drive():
			_notice_text = _current_vehicle.get_ignition_fail_message() if _current_vehicle.has_method("get_ignition_fail_message") else "Engine won't start"
			if _notice_text == "":
				_notice_text = "Engine won't start"
			_notice_timer = 1.8

		if _notice_timer > 0.0 and _notice_text != "":
			_set_prompt(_notice_text)
		elif _current_vehicle.has_method("can_exit") and not _current_vehicle.can_exit():
			_set_prompt("Stop vehicle to exit")
		else:
			_set_prompt("E - Exit Vehicle")
		_player.external_interaction_locked = true
		return

	# Tashqarida — yaqin haydovchi eshigini qidiramiz
	_near_vehicle = _find_vehicle_near_driver_door()
	if _near_vehicle != null:
		if _near_vehicle.has_method("is_locked") and _near_vehicle.is_locked():
			if _has_required_key_for(_near_vehicle):
				_set_prompt("E - Unlock & Enter Vehicle")
			else:
				var reason : String = _near_vehicle.get_lock_reason() if _near_vehicle.has_method("get_lock_reason") else ""
				_set_prompt("E - Locked (" + reason + ")" if reason != "" else "E - Locked")
		else:
			_set_prompt("E - Enter Vehicle")
		_player.external_interaction_locked = true
	else:
		_set_prompt("")
		_player.external_interaction_locked = false


func _find_vehicle_near_driver_door() -> Node3D:
	var best : Node3D = null
	var best_dist : float = interact_distance

	for node in get_tree().get_nodes_in_group(VEHICLE_GROUP):
		if not (node is Node3D):
			continue
		if node.has_method("is_occupied") and node.is_occupied():
			continue
		if not node.has_method("get_driver_door_global_position"):
			continue

		var door_pos : Vector3 = node.get_driver_door_global_position()
		var dist : float = _player.global_position.distance_to(door_pos)
		if dist > best_dist:
			continue

		# Faqat haydovchi eshigi tomonidan kirishga ruxsat
		if node.has_method("is_point_at_driver_side") and not node.is_point_at_driver_side(_player.global_position):
			continue

		best = node
		best_dist = dist

	return best


# ════════════════════════════════════════════════════════════════════════════
# E TUGMASI
# ════════════════════════════════════════════════════════════════════════════
func _input(event: InputEvent) -> void:
	if not _is_interact_event(event):
		return

	# E ni "egallab olamiz" — player.gd grab animatsiyasi ishga tushmasin
	if _busy or _current_vehicle != null or _near_vehicle != null:
		get_viewport().set_input_as_handled()

	if _busy or _prologue_intro_active:
		return

	if _current_vehicle != null:
		if _current_vehicle.has_method("can_exit") and not _current_vehicle.can_exit():
			return
		_start_exit()
	elif _near_vehicle != null:
		if _near_vehicle.has_method("is_locked") and _near_vehicle.is_locked():
			if not _try_unlock_near_vehicle(_near_vehicle):
				return
		_start_enter(_near_vehicle)


func _get_inventory() -> Node:
	if _inventory == null and _player != null:
		_inventory = _player.get_node_or_null("PlayerInventory")
	return _inventory


func _has_required_key_for(vehicle: Node3D) -> bool:
	var inv := _get_inventory()
	if inv == null or not inv.has_method("has_item") or vehicle == null:
		return false
	var req_id : String = str(vehicle.get("required_key_id"))
	return req_id != "" and bool(inv.has_item(req_id))


func _try_unlock_near_vehicle(vehicle: Node3D) -> bool:
	var inv := _get_inventory()
	if vehicle.has_method("try_unlock_with_inventory") and bool(vehicle.try_unlock_with_inventory(inv)):
		return true
	if inv != null and inv.has_method("notify"):
		inv.notify("Kalit kerak")
	return false


func _is_interact_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return false
		return key.keycode == KEY_E or key.physical_keycode == KEY_E
	return event.is_action_pressed("interact")


# ════════════════════════════════════════════════════════════════════════════
# KIRISH
# ════════════════════════════════════════════════════════════════════════════
func _start_enter(vehicle: Node3D) -> void:
	_busy = true
	_near_vehicle = null
	_current_vehicle = vehicle
	_set_prompt("")

	if vehicle.has_method("set_occupied"):
		vehicle.set_occupied(true)

	# ── 1. Piyoda harakatini darhol to'xtatish ─────────────────────────────────
	if _player.has_method("lock_controls_for_interaction"):
		_player.lock_controls_for_interaction()

	# ── 2. O'yinchini haydovchi eshigi tutqichi oldidagi aniq nuqtaga olib borish ──
	var stance : Transform3D = vehicle.get_driver_door_stance_transform()
	if _player.has_method("move_to_stance"):
		await _player.move_to_stance(stance, 0.35)

	# ── 3. O'ng qo'l haqiqiy tutqich nuqtasiga uzatiladi va uni ushlaydi ────────
	var handle : Vector3 = vehicle.get_driver_handle_global_position()
	var outward : Vector3 = vehicle.get_driver_door_outward_normal()
	var hand_dir : Vector3 = -outward             # barmoqlar eshik yuzasiga qarab
	var pole : Vector3 = handle + Vector3.DOWN * 0.5 + outward * 0.22
	if _player.has_method("reach_hand"):
		_player.reach_hand("R", handle, hand_dir, pole, 0.45)
	await get_tree().create_timer(0.55).timeout
	if _player.has_method("set_hand_grip"):
		_player.set_hand_grip("R", true, 0.2)
	await get_tree().create_timer(0.35).timeout

	# ── 4. Tutqich bosiladi (qo'l biroz pastga) — gripdan KEYIN ────────────────
	if _player.has_method("reach_hand"):
		_player.reach_hand("R", handle + Vector3.DOWN * 0.045, hand_dir, pole, 0.15)
	await get_tree().create_timer(0.25).timeout

	# ── 5. Faqat qo'l tutqichni ushlab bosgandan keyin eshik ochiladi ──────────
	# Eshik ochilishida qo'l tutqichda qotib qolmasligi uchun: eshik harakati
	# boshlanadi, qo'l esa 0.12 s dan keyin bo'shatiladi.
	if vehicle.has_method("open_driver_door"):
		vehicle.open_driver_door(door_open_duration)
	await get_tree().create_timer(0.12).timeout

	# ── 6. Qo'l tutqichdan bo'shatiladi ────────────────────────────────────────
	if _player.has_method("release_hand"):
		_player.release_hand("R", 0.3)
	await get_tree().create_timer(door_open_duration + 0.15).timeout

	# ── 7. Eshik ochilgach, salon o'rindig'iga silliq o'tish ───────────────────
	var seat_transform : Transform3D = vehicle.get_driver_seat_transform()
	var eye_height : float = vehicle.get_driver_seat_eye_height()
	var eye_forward : float = 0.0
	if vehicle.has_method("get_driver_seat_eye_forward"):
		eye_forward = vehicle.get_driver_seat_eye_forward()
	await _player.enter_vehicle(seat_transform, eye_height, enter_duration, eye_forward)

	# ── 8. Rul ikkala qo'l bilan ushlanadi (9 va 3 o'clock, real rulda) ───────
	if _player.has_method("begin_driving"):
		_player.begin_driving(vehicle.global_transform, vehicle)
	if vehicle.has_method("set_driving_active"):
		var drivable : bool = (not vehicle.has_method("can_drive")) or vehicle.can_drive()
		vehicle.set_driving_active(drivable)

	# ── 9. O'tirgandan keyin eshik silliq yopiladi ─────────────────────────────
	if vehicle.has_method("close_driver_door"):
		await vehicle.close_driver_door(door_close_duration)

	_busy = false
	print("VehicleInteraction: eshik tutqichi orqali mashinaga to'liq kirildi")



# ════════════════════════════════════════════════════════════════════════════
# CHIQISH
# ════════════════════════════════════════════════════════════════════════════
func _start_exit() -> void:
	var vehicle : Node3D = _current_vehicle
	if vehicle != null and is_instance_valid(vehicle) and vehicle.has_method("can_exit") and not vehicle.can_exit():
		return
	_busy = true
	_notice_timer = 0.0
	_notice_text = ""
	_set_prompt("")
	if vehicle != null and is_instance_valid(vehicle) and vehicle.has_method("set_driving_active"):
		vehicle.set_driving_active(false)

	# ── 1. Avval ruldan chap qo'l bo'shatiladi (o'ng qo'l rulda qoladi) ────────
	if _player.has_method("release_wheel_left"):
		_player.release_wheel_left(0.35)
	await get_tree().create_timer(0.4).timeout

	# ── 2. Chap qo'l ichki eshik tutqichiga uzatiladi va uni ushlaydi ──────────
	var handle : Vector3 = vehicle.get_driver_inner_handle_global_position()
	var outward : Vector3 = vehicle.get_driver_door_outward_normal()
	var hand_dir : Vector3 = Vector3.DOWN           # barmoqlar tutqichdan pastga
	var pole : Vector3 = handle + Vector3.DOWN * 0.5 - outward * 0.15
	# O'yinchi ichki tutqichga qaraydi (chapga va pastga) — qo'l harakati ko'rinadi.
	if _player.has_method("set_look"):
		_player.set_look(-22.0, 40.0, 0.3)
	elif _player.has_method("set_look_pitch"):
		_player.set_look_pitch(-22.0, 0.25)
	if _player.has_method("reach_hand"):
		_player.reach_hand("L", handle, hand_dir, pole, 0.5)
	await get_tree().create_timer(0.6).timeout
	if _player.has_method("set_hand_grip"):
		_player.set_hand_grip("L", true, 0.2)
	await get_tree().create_timer(0.35).timeout

	# ── 3. Faqat tutqich ushlangandan keyin haydovchi eshigi ochiladi ─────────
	if vehicle != null and is_instance_valid(vehicle) and vehicle.has_method("open_driver_door"):
		vehicle.open_driver_door(door_open_duration)
	await get_tree().create_timer(0.12).timeout

	if _player.has_method("release_hand"):
		_player.release_hand("L", 0.3)
	await get_tree().create_timer(door_open_duration + 0.1).timeout

	# ── 4. Eshikdan tashqariga silliq chiqish (kamera va tana tiklanadi) ──────
	if vehicle != null and is_instance_valid(vehicle):
		var exit_pos : Vector3 = vehicle.get_driver_exit_position()
		var exit_yaw : float = vehicle.get_driver_exit_yaw()
		await _player.exit_vehicle(exit_pos, exit_yaw, exit_duration)

		# ── 5. Player tashqariga chiqqach eshik silliq yopiladi ────────────────
		if is_instance_valid(vehicle) and vehicle.has_method("close_driver_door"):
			await vehicle.close_driver_door(door_close_duration)
		if is_instance_valid(vehicle) and vehicle.has_method("set_occupied"):
			vehicle.set_occupied(false)

	_current_vehicle = null
	_busy = false
	print("VehicleInteraction: mashinadan to'liq chiqildi")
