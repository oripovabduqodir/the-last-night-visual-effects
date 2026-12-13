## car_b.gd
## THE LAST NIGHT — CAR-3: Escape Car B (Nissan GT-R R35, key-locked, DriveableVehicle subclass)
##
## Features:
## - Runtime pivot reparenting (`DoorPivot`, `WheelSteer_*`, `WheelRoll_*`, `WheelCaliper_*`)
##   executed BEFORE `super._ready()` so `DriveableVehicle` caches exact pivot transforms.
## - Corrects the ~-33 deg baked front-wheel steering offset in `nissan_skyline_gtr_r35.glb`.
## - Separates front-wheel steering (YAW on `WheelSteer_*`) from 4-wheel rolling (PITCH on `WheelRoll_*`),
##   keeping brake calipers strictly on non-rolling pivots.
## - Applies non-destructive weathered `material_override` presets and hides unseen sealed engine-bay meshes.
## - Preserves original GLB and textures untouched; keeps `manual_driving_enabled = false` in final gameplay
##   while staying 100% compatible with `DriveableVehicle.set_scripted_control()`.

extends DriveableVehicle

@export_group("Weathering & Optimization (Car B)")
@export var apply_weathered_look : bool = true
@export var hide_sealed_engine_bay : bool = true
@export var front_wheel_baked_yaw_correction_deg : float = 30.0
@export var weathered_paint_color : Color = Color(0.16, 0.19, 0.21, 1.0)
@export var weathered_paint_metallic : float = 0.15
@export var weathered_paint_roughness : float = 0.82

const SEALED_ENGINE_NODES : Array[String] = [
	"r35_engine",
	"r35_engbaycrap",
	"r35_turbos",
]

const DRIVER_DOOR_PARTS : Array[String] = [
	"r35_door_R_001",
	"r35_doorpanel_L_be",
	"r35_doorglass_L",
	"r35_mirror_L_cf",
]

var _pivots_built : bool = false
var _weathering_applied : bool = false
var _source_model : Node3D = null

var _steer_pivots : Array[Node3D] = []
var _roll_pivots : Array[Node3D] = []
var _steer_base_xforms : Array[Transform3D] = []

var _headlight_beam_l : SpotLight3D = null
var _headlight_beam_r : SpotLight3D = null
var _highbeam_mats : Array[StandardMaterial3D] = []
var _hidden_engine_tris : int = 0


func _ready() -> void:
	_source_model = get_node_or_null("CarModel") as Node3D
	_resolve_car_b_extras()
	_cull_sealed_engine_bay()
	_build_articulation_pivots()
	_apply_weathering_overrides()
	super._ready()
	set_headlights_enabled(headlights_on)
	_sync_interior_light()
	print("=== CAR B READY [%s | role=%s | locked=%s | drivable=%s | manual=%s | culled_engine_tris=%d] ===" % [
		vehicle_id,
		"CAR_B" if vehicle_role == VehicleRole.CAR_B else "CAR_A",
		str(is_locked()),
		str(is_drivable),
		str(manual_driving_enabled),
		_hidden_engine_tris,
	])


func _resolve_car_b_extras() -> void:
	_headlight_beam_l = get_node_or_null("Lights/HeadlightBeamL") as SpotLight3D
	_headlight_beam_r = get_node_or_null("Lights/HeadlightBeamR") as SpotLight3D


func _cull_sealed_engine_bay() -> void:
	if not hide_sealed_engine_bay or _source_model == null:
		return
	_hidden_engine_tris = 0
	for n_name in SEALED_ENGINE_NODES:
		var node := _source_model.find_child(n_name, true, false) as Node3D
		if node == null:
			continue
		node.visible = false
		var q : Array[Node] = [node]
		while not q.is_empty():
			var cur : Node = q.pop_front()
			for ch in cur.get_children():
				q.append(ch)
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				if mi.mesh != null:
					for si in mi.mesh.get_surface_count():
						var arr := mi.mesh.surface_get_arrays(si)
						var idx : Variant = arr[Mesh.ARRAY_INDEX]
						var verts : Variant = arr[Mesh.ARRAY_VERTEX]
						if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
							_hidden_engine_tris += (idx as PackedInt32Array).size() / 3
						elif verts is PackedVector3Array:
							_hidden_engine_tris += (verts as PackedVector3Array).size() / 3


func _build_articulation_pivots() -> void:
	if _pivots_built or _source_model == null:
		return
	var existing := get_node_or_null("ArticulationPivots")
	if existing != null:
		_pivots_built = true
		_cache_existing_pivots(existing)
		return

	var pivots_root := Node3D.new()
	pivots_root.name = "ArticulationPivots"
	add_child(pivots_root)

	# 1. Driver door hinge pivot (-X side, front edge)
	var door_pivot := Node3D.new()
	door_pivot.name = "DoorPivot"
	door_pivot.position = Vector3(-0.90, 0.63, -0.68)
	pivots_root.add_child(door_pivot)
	for dname in DRIVER_DOOR_PARTS:
		var dnode := _source_model.find_child(dname, true, false) as Node3D
		if dnode != null:
			dnode.reparent(door_pivot, true)

	# 2. Four independent wheel steer/roll pivots (calipers isolated from rolling!)
	_steer_pivots.clear()
	_roll_pivots.clear()
	_steer_base_xforms.clear()

	var wheel_specs := [
		{
			"name": "FL",
			"pos": Vector3(-0.844, 0.363, -1.400),
			"yaw_deg": front_wheel_baked_yaw_correction_deg,
			"tire": "3",
			"rim": "r35_wheel_05a_20x11",
			"caliper": "3_001",
			"is_front": true,
		},
		{
			"name": "FR",
			"pos": Vector3(0.845, 0.363, -1.396),
			"yaw_deg": front_wheel_baked_yaw_correction_deg,
			"tire": "3_004",
			"rim": "r35_wheel_05a_20x11_002",
			"caliper": "3_005",
			"is_front": true,
		},
		{
			"name": "RL",
			"pos": Vector3(-0.874, 0.363, 1.394),
			"yaw_deg": 0.0,
			"tire": "3_002",
			"rim": "r35_wheel_05a_20x11_001",
			"caliper": "3_003",
			"is_front": false,
		},
		{
			"name": "RR",
			"pos": Vector3(0.875, 0.363, 1.394),
			"yaw_deg": 0.0,
			"tire": "3_006",
			"rim": "r35_wheel_05a_20x11_003",
			"caliper": "3_007",
			"is_front": false,
		},
	]

	for spec in wheel_specs:
		var corner : String = spec["name"]
		var steer_pivot := Node3D.new()
		steer_pivot.name = "WheelSteer_" + corner
		steer_pivot.position = spec["pos"]
		pivots_root.add_child(steer_pivot)

		var roll_pivot := Node3D.new()
		roll_pivot.name = "WheelRoll_" + corner
		steer_pivot.add_child(roll_pivot)

		var roll_align := Node3D.new()
		roll_align.name = "WheelRollAlign_" + corner
		roll_pivot.add_child(roll_align)

		var caliper_pivot := Node3D.new()
		caliper_pivot.name = "WheelCaliper_" + corner
		steer_pivot.add_child(caliper_pivot)

		# Reparent while pivots are at 0 deg, then apply baked yaw offset on
		# `roll_align` (child of `roll_pivot`) and `caliper_pivot` so `roll_pivot`
		# always spins purely around the true straightened axle (local X).
		for part_key in ["tire", "rim"]:
			var pnode := _source_model.find_child(spec[part_key], true, false) as Node3D
			if pnode != null:
				pnode.reparent(roll_align, true)

		var cnode := _source_model.find_child(spec["caliper"], true, false) as Node3D
		if cnode != null:
			cnode.reparent(caliper_pivot, true)

		var yaw_deg : float = spec["yaw_deg"]
		if not is_zero_approx(yaw_deg):
			roll_align.rotation_degrees.y = yaw_deg
			caliper_pivot.rotation_degrees.y = yaw_deg

		if bool(spec["is_front"]):
			_steer_pivots.append(steer_pivot)
			_steer_base_xforms.append(steer_pivot.transform)
		_roll_pivots.append(roll_pivot)

	_pivots_built = true


func _cache_existing_pivots(pivots_root: Node) -> void:
	_steer_pivots.clear()
	_roll_pivots.clear()
	_steer_base_xforms.clear()
	for corner in ["FL", "FR", "RL", "RR"]:
		var sp := pivots_root.get_node_or_null("WheelSteer_" + corner) as Node3D
		var rp := pivots_root.get_node_or_null("WheelRoll_" + corner) as Node3D
		if (corner == "FL" or corner == "FR") and sp != null:
			_steer_pivots.append(sp)
			_steer_base_xforms.append(sp.transform)
		if rp != null:
			_roll_pivots.append(rp)


func _update_wheels(delta: float) -> void:
	if _roll_pivots.is_empty():
		return
	if absf(_speed_mps) > 0.001 and wheel_radius_m > 0.01:
		_wheel_spin = wrapf(_wheel_spin + (_speed_mps / wheel_radius_m) * delta, 0.0, TAU)

	# Steering yaw applies ONLY to front WheelSteer_* nodes (around vertical UP).
	for i in range(_steer_pivots.size()):
		var sp := _steer_pivots[i]
		if sp == null or not is_instance_valid(sp):
			continue
		var base_xf := _steer_base_xforms[i]
		sp.transform = Transform3D(
			(base_xf.basis * Basis(Vector3.UP, _steer_angle)).orthonormalized(),
			base_xf.origin
		)

	# Rolling spin applies ONLY to WheelRoll_* nodes (-X rolls wheel top forward toward -Z).
	# Brake calipers remain parented under WheelCaliper_* and never rotate with the spokes.
	for rp in _roll_pivots:
		if rp == null or not is_instance_valid(rp):
			continue
		rp.rotation = Vector3(-_wheel_spin, 0.0, 0.0)


func _apply_weathering_overrides() -> void:
	if _weathering_applied or not apply_weathered_look or _source_model == null:
		return
	_weathering_applied = true
	_highbeam_mats.clear()

	var cached_overrides : Dictionary = {}
	var q : Array[Node] = [self]
	while not q.is_empty():
		var n : Node = q.pop_front()
		for ch in n.get_children():
			q.append(ch)
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var mat := mi.get_active_material(0)
		if not (mat is StandardMaterial3D):
			continue
		var sm := mat as StandardMaterial3D
		var rname := sm.resource_name.to_lower()
		var parent_name := mi.get_parent().name.to_lower() if mi.get_parent() else ""

		if rname == "r35_paint":
			mi.material_override = _get_or_clone_mat(cached_overrides, "paint", sm, func(d: StandardMaterial3D) -> void:
				d.albedo_color = weathered_paint_color
				d.metallic = weathered_paint_metallic
				d.roughness = weathered_paint_roughness
			)
		elif rname.contains("glass") and sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			if parent_name.contains("windshield"):
				# Keep front cockpit windshield clear enough for nighttime visibility
				mi.material_override = _get_or_clone_mat(cached_overrides, "windshield", sm, func(d: StandardMaterial3D) -> void:
					d.albedo_color = Color(0.36, 0.39, 0.38, 0.32)
					d.metallic = 0.12
					d.roughness = 0.22
				)
			else:
				mi.material_override = _get_or_clone_mat(cached_overrides, "ext_glass_" + rname, sm, func(d: StandardMaterial3D) -> void:
					d.albedo_color = Color(0.32, 0.35, 0.34, 0.54)
					d.metallic = 0.20
					d.roughness = 0.38
				)
		elif rname.contains("caliper") or rname.contains("chrome"):
			mi.material_override = _get_or_clone_mat(cached_overrides, "dull_" + rname, sm, func(d: StandardMaterial3D) -> void:
				d.albedo_color = sm.albedo_color * Color(0.45, 0.43, 0.40, 1.0)
				d.metallic = 0.30
				d.roughness = 0.74
			)
		elif rname == "r35_wheel_05a" or rname == "r35_badges":
			mi.material_override = _get_or_clone_mat(cached_overrides, "road_dust_" + rname, sm, func(d: StandardMaterial3D) -> void:
				d.albedo_color = sm.albedo_color * Color(0.76, 0.75, 0.72, 1.0)
				d.metallic = minf(sm.metallic, 0.45)
				d.roughness = maxf(sm.roughness, 0.62)
			)
		elif rname == "r35_highbeam":
			var hb := _get_or_clone_mat(cached_overrides, "highbeam", sm, func(d: StandardMaterial3D) -> void:
				d.emission = Color(0.95, 0.90, 0.74, 1.0)
				d.emission_energy_multiplier = 1.4
			)
			mi.material_override = hb
			if not _highbeam_mats.has(hb):
				_highbeam_mats.append(hb)


func _get_or_clone_mat(cache: Dictionary, key: String, src: StandardMaterial3D, mutator: Callable) -> StandardMaterial3D:
	if cache.has(key):
		return cache[key] as StandardMaterial3D
	var dup := src.duplicate() as StandardMaterial3D
	mutator.call(dup)
	cache[key] = dup
	return dup


func _setup_lights() -> void:
	set_headlights_enabled(headlights_on)
	_sync_interior_light()


func set_headlights_enabled(enabled: bool) -> void:
	headlights_on = enabled
	if headlight_l:
		headlight_l.light_color = Color(0.95, 0.90, 0.76)
		headlight_l.light_energy = 1.6 if enabled else 0.0
		headlight_l.omni_range = 10.0
		headlight_l.shadow_enabled = false
		headlight_l.visible = enabled
	if headlight_r:
		headlight_r.light_color = Color(0.95, 0.90, 0.76)
		headlight_r.light_energy = 1.6 if enabled else 0.0
		headlight_r.omni_range = 10.0
		headlight_r.shadow_enabled = false
		headlight_r.visible = enabled
	if _headlight_beam_l:
		_headlight_beam_l.light_color = Color(0.95, 0.91, 0.78)
		_headlight_beam_l.light_energy = 5.5 if enabled else 0.0
		_headlight_beam_l.spot_range = 34.0
		_headlight_beam_l.spot_angle = 36.0
		_headlight_beam_l.visible = enabled
	if _headlight_beam_r:
		_headlight_beam_r.light_color = Color(0.95, 0.91, 0.78)
		_headlight_beam_r.light_energy = 5.5 if enabled else 0.0
		_headlight_beam_r.spot_range = 34.0
		_headlight_beam_r.spot_angle = 36.0
		_headlight_beam_r.visible = enabled
	for hb in _highbeam_mats:
		if hb != null:
			hb.emission_enabled = enabled


func set_occupied(value: bool) -> void:
	super.set_occupied(value)
	_sync_interior_light()


func _sync_interior_light() -> void:
	if interior_light == null:
		return
	interior_light.light_color = Color(0.62, 0.72, 0.92)
	interior_light.light_energy = 0.72
	interior_light.omni_range = 2.4
	interior_light.shadow_enabled = false
	interior_light.visible = _occupied or headlights_on
