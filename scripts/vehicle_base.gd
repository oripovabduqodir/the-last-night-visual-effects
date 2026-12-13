## vehicle_base.gd
## THE LAST NIGHT — Qayta foydalaniladigan haydaladigan avtomobil bazasi (DriveableVehicle)
## Car A (Prolog/Halokat) va Car B (Qochish mashinasi) uchun umumiy fizika,
## eshik animatsiyasi, o'rindiq/rul IK markerlari va rol/qulf API sini ta'minlaydi.
## Godot 4.7 — CharacterBody3D

class_name DriveableVehicle
extends CharacterBody3D

enum VehicleRole {
	CAR_A, ## Prolog mashinasi (keyinchalik halokatda o'chiriladi)
	CAR_B, ## Uy yonidagi qochish mashinasi (keyinchalik kalit talab qiladi)
}

const REVERSE_ACCEL_MULT : float = 0.75

# ── Rol va ruxsat holati (har bir mashina instansiyasi uchun mustaqil) ─────────
@export_group("Vehicle Role & State")
@export var vehicle_role    : VehicleRole = VehicleRole.CAR_A
@export var vehicle_id      : String      = "car_a"
@export var is_drivable     : bool        = true    # Halokatdan keyin Car A uchun false bo'ladi
@export var requires_key           : bool        = false   # Car B uchun true qilinadi (keyingi bosqichda)
@export var required_key_id        : String      = "car_b_key"
@export var is_unlocked            : bool        = true    # Kalit bilan ochilguncha false bo'lishi mumkin
@export var manual_driving_enabled : bool        = true    # Car B yakuniy o'yinda false (ESC-1 ssenariyli boshqaruv)

# ── Model, eshik va g'ildirak tugunlari (kelajakda Car B modeli uchun almashtirish nuqtasi) ──
@export_group("Model & Door")
@export var car_model_path         : NodePath = ^"CarModel"
@export var door_node_name         : String   = "Body_001_9"
@export var front_left_wheel_name  : String   = "DEF-Wheel_Ft_L_21"
@export var front_right_wheel_name : String   = "DEF-Wheel_Ft_R_23"
@export var rear_left_wheel_name   : String   = "DEF-Wheel_Bk_L_25"
@export var rear_right_wheel_name  : String   = "DEF-Wheel_Bk_R_27"
@export var wheelbase_m            : float    = 2.66
@export var wheel_radius_m         : float    = 0.335

# ── Mashina chiroqlari va effektlari (ixtiyoriy bolalar) ───────────────────────
@export_group("Mashina holati")
@export var engine_smoke    : bool = true
@export var headlights_on   : bool = true
@export var radio_on        : bool = true
@export var flicker_lights  : bool = true

# ── Mashina interaksiyasi (haydovchi eshigi / o'rindiq / chiqish) ──────────────
@export_group("Vehicle Interaction")
@export var driver_seat_eye_height        : float   = 0.98
@export var driver_seat_eye_forward       : float   = 0.22
@export var exit_distance                 : float   = 1.80
@export var door_open_angle               : float   = 65.0
@export var driver_handle_local_pos       : Vector3 = Vector3(-0.90, 0.7813, 0.2644)
@export var driver_stance_local_pos       : Vector3 = Vector3(-1.36, 0.0, 0.14)
@export var driver_inner_handle_local_pos : Vector3 = Vector3(-0.63, 0.86, -0.12)
@export var driver_side_min_neg_x         : float   = -0.95
@export var driver_side_z_range           : float   = 1.35

# ── Rul IK nishonlari (har bir mashina modeli uchun moslanishi mumkin) ─────────
@export_group("Steering Wheel IK")
@export var wheel_grip_l : Vector3 = Vector3(-0.445, 0.795, -0.495)
@export var wheel_grip_r : Vector3 = Vector3(-0.145, 0.795, -0.495)
@export var wheel_dir_l  : Vector3 = Vector3(0.15, -0.10, -0.98)
@export var wheel_dir_r  : Vector3 = Vector3(-0.15, -0.10, -0.98)
@export var wheel_pole_l : Vector3 = Vector3(-0.78, 0.40, 0.05)
@export var wheel_pole_r : Vector3 = Vector3(0.18, 0.40, 0.05)

# ── Haydash sozlamalari (arkada fizikasi) ─────────────────────────────────────
@export_group("Driving")
@export var max_forward_speed   : float = 9.0
@export var max_reverse_speed   : float = 3.5
@export var acceleration        : float = 6.0
@export var brake_deceleration  : float = 12.0
@export var coast_deceleration  : float = 3.2
@export var handbrake_decel     : float = 18.0
@export var max_steer_angle_deg : float = 32.0
@export var steer_speed         : float = 2.6
@export var steer_return_speed  : float = 3.2
@export var gravity             : float = 20.0
@export var exit_max_speed      : float = 0.6

# ── Ixtiyoriy node referenslari (boshqa Car B modellari uchun xavfsiz null) ────
var car_model      : Node3D = null
var headlight_l    : OmniLight3D = null
var headlight_r    : OmniLight3D = null
var interior_light : OmniLight3D = null
var smoke_l        : GPUParticles3D = null
var smoke_r        : GPUParticles3D = null
var audio_engine   : AudioStreamPlayer3D = null
var audio_radio    : AudioStreamPlayer3D = null

var _driver_door : Marker3D = null
var _driver_seat : Marker3D = null
var _driver_exit : Marker3D = null

# ── Eshik holati ──────────────────────────────────────────────────────────────
var _door_node  : Node3D = null
var _door_base  : Transform3D
var _door_angle : float = 0.0
var _door_tween : Tween = null

# ── Ichki holat ───────────────────────────────────────────────────────────────
var _flicker_timer  : float = 0.0
var _flicker_period : float = 0.0
var _occupied       : bool  = false
var _door_open      : bool  = false

# ── Haydash holati ────────────────────────────────────────────────────────────
var _wheels         : Array[Node3D] = []
var _wheel_bases    : Array[Transform3D] = []
var _wheel_is_front : Array[bool] = []
var _wheel_spin     : float = 0.0
var _driving_active   : bool  = false
var _speed_mps        : float = 0.0
var _steer_angle      : float = 0.0
var _scripted_control : bool  = false
var _scripted_throttle: float = 0.0
var _scripted_steer   : float = 0.0
var _scripted_brake   : float = 0.0

# ════════════════════════════════════════════════════════════════════════════
# ROL VA RUXSAT API
# ════════════════════════════════════════════════════════════════════════════
func get_vehicle_role() -> VehicleRole:
	return vehicle_role

func get_vehicle_id() -> String:
	return vehicle_id

func is_locked() -> bool:
	return requires_key and not is_unlocked

func get_lock_reason() -> String:
	return "Key required" if is_locked() else ""

func can_drive() -> bool:
	return is_drivable and not is_locked()

func set_drivable(value: bool) -> void:
	is_drivable = value
	if not value:
		_driving_active = false

func set_unlocked(value: bool) -> void:
	is_unlocked = value

## Kelajakdagi kalit tizimi uchun tayyor ulanish nuqtasi.
func try_unlock(key_id: String) -> bool:
	if not requires_key or is_unlocked:
		return true
	if key_id == required_key_id:
		is_unlocked = true
		return true
	return false


## INV-1: PlayerInventory orqali kalit tekshirish va ochish kontrakti.
func try_unlock_with_inventory(inventory: Node) -> bool:
	if not requires_key or is_unlocked:
		return true
	if inventory != null and inventory.has_method("has_item") and bool(inventory.has_item(required_key_id)):
		return try_unlock(required_key_id)
	return false

func get_wheel_ik_targets() -> Dictionary:
	return {
		"grip_l": wheel_grip_l,
		"grip_r": wheel_grip_r,
		"dir_l": wheel_dir_l,
		"dir_r": wheel_dir_r,
		"pole_l": wheel_pole_l,
		"pole_r": wheel_pole_r,
	}

## Haydash faolmi (o'yinchi ichkarida va mashina boshqaruvda)
func is_driving() -> bool:
	return _driving_active

## Haydash rejimini yoqish/o'chirish (VehicleInteraction kirish/chiqish ketma-ketligidan chaqiriladi)
func set_driving_active(active: bool) -> void:
	_driving_active = active and can_drive() and manual_driving_enabled
	if not _driving_active and not _scripted_control:
		_steer_angle = 0.0

## CRASH-1: ssenariy boshqaruvi (haydash fizikasini buzmasdan rul/gaz berish)
func set_scripted_control(active: bool, throttle: float = 0.0, steer_in: float = 0.0, brake: float = 0.0) -> void:
	_scripted_control = active and can_drive()
	_scripted_throttle = clampf(throttle, 0.0, 1.0)
	_scripted_steer = clampf(steer_in, -1.0, 1.0)
	_scripted_brake = clampf(brake, 0.0, 1.0)
	if not _scripted_control and not _driving_active:
		_steer_angle = 0.0

func is_scripted_control() -> bool:
	return _scripted_control

## Mashinadan xavfsiz chiqish mumkinmi (tezlik nolga yaqin bo'lishi shart)
func can_exit() -> bool:
	return absf(_speed_mps) <= exit_max_speed

## Joriy tezlik (m/s, oldinga musbat)
func get_speed() -> float:
	return _speed_mps

# ════════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	add_to_group("vehicles")
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.2

	_resolve_optional_nodes()

	var shadow_node := find_child("Shadow", true, false)
	if shadow_node:
		shadow_node.visible = false

	_hide_model_labels()
	_setup_wheels()
	_setup_door()
	_setup_lights()
	_setup_smoke()
	_setup_audio()

func _resolve_optional_nodes() -> void:
	car_model = get_node_or_null(car_model_path) as Node3D
	headlight_l = get_node_or_null("Lights/HeadlightL") as OmniLight3D
	headlight_r = get_node_or_null("Lights/HeadlightR") as OmniLight3D
	interior_light = get_node_or_null("Lights/InteriorLight") as OmniLight3D
	smoke_l = get_node_or_null("Effects/SmokeL") as GPUParticles3D
	smoke_r = get_node_or_null("Effects/SmokeR") as GPUParticles3D
	audio_engine = get_node_or_null("Audio/EngineAudio") as AudioStreamPlayer3D
	audio_radio = get_node_or_null("Audio/RadioAudio") as AudioStreamPlayer3D
	_driver_door = get_node_or_null("DriverDoor") as Marker3D
	_driver_seat = get_node_or_null("DriverSeat") as Marker3D
	_driver_exit = get_node_or_null("DriverExit") as Marker3D

# ════════════════════════════════════════════════════════════════════════════
# MODEL YOZUQLARI VA ESHIK
# ════════════════════════════════════════════════════════════════════════════
func _hide_model_labels() -> void:
	if car_model == null:
		return
	for n in car_model.find_children("Text_*", "Node3D", true, false):
		(n as Node3D).visible = false

func _setup_door() -> void:
	if car_model == null or door_node_name == "":
		return
	_door_node = car_model.find_child(door_node_name, true, false) as Node3D
	if _door_node == null:
		push_warning("DriveableVehicle (%s): haydovchi eshigi node'i topilmadi (%s)" % [name, door_node_name])
		return
	_door_base = _door_node.transform
	_door_angle = 0.0

func _set_door_angle(deg: float) -> void:
	if _door_node == null:
		return
	_door_node.transform = Transform3D(
		Basis(Vector3.UP, deg_to_rad(deg)) * _door_base.basis,
		_door_base.origin)

func _animate_door(target_deg: float, duration: float) -> void:
	if _door_node == null:
		return
	if _door_tween and _door_tween.is_valid():
		_door_tween.kill()

	var from_deg := _door_angle
	_door_angle = target_deg

	if duration <= 0.01 or is_equal_approx(from_deg, target_deg):
		_set_door_angle(target_deg)
		return

	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_door_tween.tween_method(_set_door_angle, from_deg, target_deg, duration)
	await _door_tween.finished

# ════════════════════════════════════════════════════════════════════════════
# FARALAR
# ════════════════════════════════════════════════════════════════════════════
func _setup_lights() -> void:
	if not headlights_on:
		if headlight_l: headlight_l.visible = false
		if headlight_r: headlight_r.visible = false
		return

	if headlight_l:
		headlight_l.light_color = Color(0.95, 0.90, 0.75)
		headlight_l.light_energy = 2.5
		headlight_l.omni_range = 18.0
		headlight_l.shadow_enabled = true

	if headlight_r:
		headlight_r.light_color = Color(0.95, 0.90, 0.75)
		headlight_r.light_energy = 2.5
		headlight_r.omni_range = 18.0
		headlight_r.shadow_enabled = true

	if interior_light:
		interior_light.light_color = Color(0.60, 0.70, 0.90)
		interior_light.light_energy = 0.55
		interior_light.omni_range = 1.9
		interior_light.shadow_enabled = false

	if flicker_lights:
		_flicker_period = randf_range(0.06, 0.18)

func _process(delta: float) -> void:
	if not flicker_lights or not headlights_on:
		return
	_flicker_timer += delta
	if _flicker_timer >= _flicker_period:
		_flicker_timer = 0.0
		_flicker_period = randf_range(0.04, 0.22)
		var energy := randf_range(1.2, 2.8)
		if headlight_l: headlight_l.light_energy = energy
		if headlight_r: headlight_r.light_energy = energy

# ════════════════════════════════════════════════════════════════════════════
# ARKADA HAYDASH VA G'ILDIRAK ANIMATSIYASI
# ════════════════════════════════════════════════════════════════════════════
func _setup_wheels() -> void:
	_wheels.clear()
	_wheel_bases.clear()
	_wheel_is_front.clear()
	if car_model == null:
		return
	var specs := [
		[front_left_wheel_name, true],
		[front_right_wheel_name, true],
		[rear_left_wheel_name, false],
		[rear_right_wheel_name, false],
	]
	for spec in specs:
		var w_name : String = spec[0]
		if w_name == "":
			continue
		var node := car_model.find_child(w_name, true, false) as Node3D
		if node != null:
			_wheels.append(node)
			_wheel_bases.append(node.transform)
			_wheel_is_front.append(bool(spec[1]))

func _physics_process(delta: float) -> void:
	var max_steer_rad := deg_to_rad(max_steer_angle_deg)
	var actively_driven := ((_driving_active and manual_driving_enabled) or _scripted_control) and can_drive()

	if actively_driven:
		var throttle := 0.0
		var brake_rev := 0.0
		var steer_in := 0.0
		var handbrake := false

		if _scripted_control:
			throttle = _scripted_throttle
			brake_rev = _scripted_brake
			steer_in = _scripted_steer
		else:
			throttle = Input.get_action_strength("move_forward")
			if Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				throttle = 1.0

			brake_rev = Input.get_action_strength("move_back")
			if Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				brake_rev = 1.0

			var steer_left := Input.get_action_strength("move_left")
			if Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				steer_left = 1.0

			var steer_right := Input.get_action_strength("move_right")
			if Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				steer_right = 1.0

			steer_in = clampf(steer_left - steer_right, -1.0, 1.0)
			handbrake = Input.is_action_pressed("jump") or Input.is_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_SPACE)

		if handbrake:
			_speed_mps = move_toward(_speed_mps, 0.0, handbrake_decel * delta)
		elif throttle > 0.1 and brake_rev <= 0.1:
			if _speed_mps < -0.1:
				_speed_mps = move_toward(_speed_mps, 0.0, brake_deceleration * delta)
			else:
				_speed_mps = move_toward(_speed_mps, max_forward_speed * throttle, acceleration * delta)
		elif brake_rev > 0.1:
			if _speed_mps > 0.05:
				_speed_mps = move_toward(_speed_mps, 0.0, brake_deceleration * delta)
			else:
				_speed_mps = move_toward(_speed_mps, -max_reverse_speed * brake_rev, acceleration * REVERSE_ACCEL_MULT * delta)
		else:
			_speed_mps = move_toward(_speed_mps, 0.0, coast_deceleration * delta)

		if absf(steer_in) > 0.01:
			_steer_angle = move_toward(_steer_angle, steer_in * max_steer_rad, steer_speed * delta)
		else:
			_steer_angle = move_toward(_steer_angle, 0.0, steer_return_speed * delta)

		if absf(_speed_mps) > 0.05 and wheelbase_m > 0.01:
			var turn_rate := (_speed_mps / wheelbase_m) * tan(_steer_angle)
			rotate_y(turn_rate * delta)
	else:
		_speed_mps = move_toward(_speed_mps, 0.0, coast_deceleration * 1.5 * delta)
		_steer_angle = move_toward(_steer_angle, 0.0, steer_return_speed * delta)

	rotation.x = 0.0
	rotation.z = 0.0

	var needs_motion := actively_driven or not is_on_floor() or absf(_speed_mps) > 0.001
	if needs_motion:
		if not is_on_floor():
			velocity.y -= gravity * delta
		elif velocity.y < 0.0:
			velocity.y = 0.0

		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			fwd = fwd.normalized()

		velocity.x = fwd.x * _speed_mps
		velocity.z = fwd.z * _speed_mps
		move_and_slide()

		if is_on_wall():
			var real_horiz := Vector3(get_real_velocity().x, 0.0, get_real_velocity().z)
			var real_fwd := fwd.dot(real_horiz)
			if absf(real_fwd) < absf(_speed_mps):
				_speed_mps = real_fwd

	_update_wheels(delta)

func _update_wheels(delta: float) -> void:
	if _wheels.is_empty():
		return
	if absf(_speed_mps) > 0.001 and wheel_radius_m > 0.01:
		_wheel_spin = wrapf(_wheel_spin + (_speed_mps / wheel_radius_m) * delta, 0.0, TAU)
	var spin_basis := Basis(Vector3.RIGHT, _wheel_spin)
	var steer_basis := Basis(Vector3.BACK, _steer_angle)
	for i in range(_wheels.size()):
		var w := _wheels[i]
		if w == null or not is_instance_valid(w):
			continue
		var base_xf := _wheel_bases[i]
		var rot := steer_basis * spin_basis if _wheel_is_front[i] else spin_basis
		w.transform = Transform3D((base_xf.basis * rot).orthonormalized(), base_xf.origin)

# ════════════════════════════════════════════════════════════════════════════
# TUTUN VA AUDIO (ixtiyoriy bolalar mavjud bo'lganda ishlaydi)
# ════════════════════════════════════════════════════════════════════════════
func _setup_smoke() -> void:
	if not engine_smoke:
		if smoke_l: smoke_l.emitting = false
		if smoke_r: smoke_r.emitting = false
		return

	for smoke in [smoke_l, smoke_r]:
		if not smoke:
			continue

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 25.0
		pm.initial_velocity_min = 0.3
		pm.initial_velocity_max = 0.8
		pm.gravity = Vector3(0, 0.15, 0)
		pm.damping_min = 1.0
		pm.damping_max = 3.0
		pm.scale_min = 0.03
		pm.scale_max = 0.08

		var color_ramp := Gradient.new()
		color_ramp.set_color(0, Color(0.5, 0.5, 0.5, 0.4))
		color_ramp.add_point(0.4, Color(0.45, 0.45, 0.48, 0.25))
		color_ramp.set_color(1, Color(0.4, 0.4, 0.4, 0.0))
		var color_tex := GradientTexture1D.new()
		color_tex.gradient = color_ramp
		pm.color_ramp = color_tex

		var scale_curve := Curve.new()
		scale_curve.add_point(Vector2(0.0, 0.3))
		scale_curve.add_point(Vector2(0.5, 1.0))
		scale_curve.add_point(Vector2(1.0, 2.5))
		var scale_tex := CurveTexture.new()
		scale_tex.curve = scale_curve
		pm.scale_curve = scale_tex

		smoke.process_material = pm
		smoke.amount = 16
		smoke.lifetime = 2.5

		var quad := QuadMesh.new()
		quad.size = Vector2(0.12, 0.12)
		var smoke_mat := StandardMaterial3D.new()
		smoke_mat.albedo_color = Color(0.55, 0.55, 0.55, 0.30)
		smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smoke_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		quad.material = smoke_mat

		smoke.draw_pass_1 = quad
		smoke.emitting = true

func _setup_audio() -> void:
	if audio_engine:
		audio_engine.unit_size = 4.0
		audio_engine.max_distance = 20.0
		audio_engine.volume_db = -18.0
	if audio_radio and radio_on:
		audio_radio.unit_size = 2.0
		audio_radio.max_distance = 8.0
		audio_radio.volume_db = -24.0

# ════════════════════════════════════════════════════════════════════════════
# VEHICLE API — VehicleInteraction va Player shu kontrakt orqali ishlaydi
# ════════════════════════════════════════════════════════════════════════════
func get_forward_yaw() -> float:
	var fwd := -global_transform.basis.z
	return atan2(-fwd.x, -fwd.z)

func get_driver_door_global_position() -> Vector3:
	if _driver_door:
		return _driver_door.global_position
	return to_global(Vector3(-0.98, 0.72, -0.10))

func get_driver_handle_global_position() -> Vector3:
	return to_global(driver_handle_local_pos)

func get_driver_door_stance_transform() -> Transform3D:
	var yaw := get_forward_yaw() - PI * 0.5
	return Transform3D(Basis(Vector3.UP, yaw), to_global(driver_stance_local_pos))

func get_driver_inner_handle_global_position() -> Vector3:
	return to_global(driver_inner_handle_local_pos)

func get_driver_door_outward_normal() -> Vector3:
	return (-global_basis.x).normalized()

func is_point_at_driver_side(world_point: Vector3) -> bool:
	var local := to_local(world_point)
	var door_z := -0.10
	if _driver_door:
		door_z = _driver_door.position.z
	if local.x > driver_side_min_neg_x:
		return false
	if local.z < door_z - driver_side_z_range or local.z > door_z + driver_side_z_range:
		return false
	return true

func get_driver_seat_transform() -> Transform3D:
	var seat_pos := Vector3(-0.30, 0.0, 0.10)
	if _driver_seat:
		seat_pos = _driver_seat.position
	return Transform3D(Basis(Vector3.UP, get_forward_yaw()), to_global(seat_pos))

func get_driver_seat_eye_height() -> float:
	return driver_seat_eye_height

func get_driver_seat_eye_forward() -> float:
	return driver_seat_eye_forward

func get_driver_exit_position() -> Vector3:
	var p := Vector3(-exit_distance, 0.05, -0.30)
	if _driver_exit:
		p = _driver_exit.position
		p.x = -absf(exit_distance)
	return to_global(p)

func get_driver_exit_yaw() -> float:
	return get_forward_yaw()

func is_occupied() -> bool:
	return _occupied

func set_occupied(value: bool) -> void:
	_occupied = value
	if not value:
		_driving_active = false

func has_functional_doors() -> bool:
	return _door_node != null

func is_door_open() -> bool:
	return _door_open

func open_driver_door(duration: float = 0.55) -> void:
	if _door_node == null or _door_open:
		return
	_door_open = true
	await _animate_door(-door_open_angle, duration)

func close_driver_door(duration: float = 0.5) -> void:
	if _door_node == null or not _door_open:
		return
	_door_open = false
	await _animate_door(0.0, duration)
