## forest_corridor.gd
## THE LAST NIGHT — ENV-1: Real 3D o'rmon yo'li koridori, kolliziyali daraxtlar,
## yo'l cheti detallari va kelajakdagi CRASH-1 uchun to'qnashuv nuqtasi.
## MultiMeshInstance3D yordamida yengil (kam draw-call) low-poly geometriya yaratadi.

extends Node3D

@export_group("Corridor Layout")
@export var rng_seed              : int   = 20261208
@export var road_center_x         : float = -1.0
@export var road_half_width       : float = 3.2    # 6.4 m kenglikdagi yo'l ([-4.2, +2.2])
@export var road_clear_margin     : float = 1.4    # Yo'l chetidan qo'shimcha bo'shliq (x ∈ [-5.6, +3.6] bo'sh)
@export var corridor_half_length  : float = 174.0  # Yo'l uzunligi bo'yicha daraxtlar
@export var forest_max_offset     : float = 48.0   # Yo'ldan ikki tomonga chuqurlik
@export var tree_count            : int   = 320
@export var dead_tree_count       : int   = 44
@export var bush_count            : int   = 220
@export var rock_count            : int   = 110

@export_group("Crash Obstacle (CRASH-1 Prep)")
@export var crash_obstacle_pos    : Vector3 = Vector3(3.35, 0.0, -34.5)
@export var crash_trunk_radius    : float   = 0.55

var _mat_bush      : Material = preload("res://assets/materials/mat_bush.tres")
var _mat_rock      : Material = preload("res://assets/materials/mat_rock.tres")
var _mat_verge     : StandardMaterial3D

var _lp_pines : Array[Mesh] = [
	preload("res://assets/trees/optimized/lp_pine_1.res"),
	preload("res://assets/trees/optimized/lp_pine_2.res"),
	preload("res://assets/trees/optimized/lp_pine_3.res"),
]
var _ps1_pines : Array[Mesh] = [
	preload("res://assets/trees/optimized/ps1_pine_1.res"),
	preload("res://assets/trees/optimized/ps1_pine_2.res"),
	preload("res://assets/trees/optimized/ps1_pine_3.res"),
]
var _dead_pine_mesh : Mesh = preload("res://assets/trees/optimized/dead_pine_1.res")

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = rng_seed
	_build_verge_strips()
	_build_house_yard_path()
	_build_forest_geometry()
	_build_crash_obstacle()

# ── Yo'l chetlarini o'rmon yeriga tabiiy ulash (kolliziyasiz vizual chiziq) ──
func _build_verge_strips() -> void:
	_mat_verge = StandardMaterial3D.new()
	_mat_verge.albedo_color = Color(0.068, 0.062, 0.048, 1.0)
	_mat_verge.roughness = 0.98
	_mat_verge.metallic = 0.0
	_mat_verge.metallic_specular = 0.0

	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(1.15, 0.004, 378.0)

	for side_x in [road_center_x - road_half_width - 0.35, road_center_x + road_half_width + 0.35]:
		var mi := MeshInstance3D.new()
		mi.name = "RoadVerge_%s" % ("L" if side_x < road_center_x else "R")
		mi.mesh = strip_mesh
		mi.material_override = _mat_verge
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(side_x, -0.003, 0.0)
		add_child(mi)

# ── Yo'ldan uy ayvoni, zaxira Car B hovlisi va orqa chiqishgacha tuproq yo'lak (HOUSE-2) ──
func _build_house_yard_path() -> void:
	var path_mat := StandardMaterial3D.new()
	path_mat.albedo_color = Color(0.058, 0.053, 0.042, 1.0)
	path_mat.roughness = 0.98
	path_mat.metallic = 0.0
	path_mat.metallic_specular = 0.0

	var segs := [
		# Yo'ldan uy ayvoniga asosiy so'qmoq (x=2.2..-26.5 -> x=14.6..-24.4)
		["HouseApproachPath", Vector3(8.4, -0.002, -25.45), Vector3(13.2, 0.004, 2.3), -9.5],
		# Ayvon oldi va Car B uchun zaxira hovli maydoni (CAR-3 uchun bo'sh joy)
		["HouseYardCarBPad", Vector3(11.8, -0.002, -19.8), Vector3(6.6, 0.004, 7.2), -15.0],
		# Uy janubiy tomonidan orqa chiqish zinapoyasiga aylanma yo'lak (32.1, -18.5)
		["HousePerimeterPath", Vector3(23.5, -0.002, -16.2), Vector3(18.5, 0.004, 2.0), 7.5],
	]
	for s in segs:
		var mi := MeshInstance3D.new()
		mi.name = s[0]
		var bm := BoxMesh.new()
		bm.size = s[2]
		mi.mesh = bm
		mi.material_override = path_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = s[1]
		mi.rotation_degrees.y = s[3]
		add_child(mi)

# ── Instanced 3D daraxtlar, butalar, toshlar + bitta StaticBody3D kolliziya ────
func _build_forest_geometry() -> void:
	var colliders_body := StaticBody3D.new()
	colliders_body.name = "ForestTreeColliders"
	colliders_body.collision_layer = 1
	colliders_body.collision_mask = 1
	add_child(colliders_body)

	var bush_mesh := _build_bush_mesh()
	var rock_mesh := _build_rock_mesh()

	var lp_xforms : Array = [[], [], []]
	var ps1_xforms : Array = [[], [], []]
	var dead_xforms : Array[Transform3D] = []
	var bush_xforms : Array[Transform3D] = []
	var rock_xforms : Array[Transform3D] = []

	var trunk_shapes : Dictionary = {} # radius_q -> CylinderShape3D (Jolt uchun scale=1,1,1)

	# 1A. Asosiy qarag'ay daraxtlari (low-_poly_pine_trees.glb: 3 xil variant, yo'l cheti va o'rta qator)
	var hero_target := int(round(float(tree_count) * 0.6))
	var placed_hero := 0
	var placed_under := 0
	var attempts := 0
	var placed_pts : Array[Vector2] = []
	while placed_hero < hero_target and attempts < hero_target * 6:
		attempts += 1
		var p := _sample_corridor_pos(0.0, 1.0)
		if p == Vector3.INF:
			continue
		if _too_close(Vector2(p.x, p.z), placed_pts, 2.5):
			continue
		placed_pts.append(Vector2(p.x, p.z))

		var h := _rng.randf_range(10.5, 16.5)
		var yaw := _rng.randf() * TAU
		var lean_x := _rng.randf_range(-0.04, 0.04)
		var lean_z := _rng.randf_range(-0.04, 0.04)
		var basis := Basis.from_euler(Vector3(lean_x, yaw, lean_z)).scaled_local(Vector3(h, h, h))
		var v_idx := _rng.randi_range(0, _lp_pines.size() - 1)
		(lp_xforms[v_idx] as Array).append(Transform3D(basis, p))
		_add_trunk_collider(colliders_body, trunk_shapes, p, clampf(h * 0.029, 0.28, 0.48), 5.0)
		placed_hero += 1

	# 1B. Qo'shimcha pastki/o'rta o'rmon qarag'aylari (pine_trees_pack__ps1_low_poly.glb: 3 xil variant)
	var under_target := tree_count - placed_hero
	attempts = 0
	while placed_under < under_target and attempts < under_target * 6:
		attempts += 1
		var p := _sample_corridor_pos(1.6, 0.70)
		if p == Vector3.INF:
			continue
		if _too_close(Vector2(p.x, p.z), placed_pts, 2.3):
			continue
		placed_pts.append(Vector2(p.x, p.z))

		var h := _rng.randf_range(8.5, 13.5)
		var yaw := _rng.randf() * TAU
		var lean_x := _rng.randf_range(-0.04, 0.04)
		var lean_z := _rng.randf_range(-0.04, 0.04)
		var basis := Basis.from_euler(Vector3(lean_x, yaw, lean_z)).scaled_local(Vector3(h, h, h))
		var v_idx := _rng.randi_range(0, _ps1_pines.size() - 1)
		(ps1_xforms[v_idx] as Array).append(Transform3D(basis, p))
		_add_trunk_collider(colliders_body, trunk_shapes, p, clampf(h * 0.028, 0.24, 0.40), 5.0)
		placed_under += 1

	# 2. Qurigan shoxsiz daraxtlar (gravel_rally: Dead pine (spring)_17)
	for _i in range(dead_tree_count):
		var p := _sample_corridor_pos(0.2, 0.75)
		if p == Vector3.INF:
			continue
		if _too_close(Vector2(p.x, p.z), placed_pts, 2.0):
			continue
		placed_pts.append(Vector2(p.x, p.z))
		var h := _rng.randf_range(6.5, 10.5)
		var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf() * TAU, _rng.randf_range(-0.08, 0.08))).scaled_local(Vector3(h, h, h))
		dead_xforms.append(Transform3D(basis, p))
		_add_trunk_collider(colliders_body, trunk_shapes, p, clampf(h * 0.032, 0.22, 0.36), 5.0)

	# 3. Yo'l chetidagi butalar (kolliziyasiz — yurish va haydashni to'smaydi)
	for _i in range(bush_count):
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var edge_x := road_center_x + side * (road_half_width + _rng.randf_range(0.45, 11.0))
		var pz := _rng.randf_range(-corridor_half_length, corridor_half_length)
		var p := Vector3(edge_x, -0.02, pz)
		if _in_protected_zone(p, false):
			continue
		var s := _rng.randf_range(0.65, 1.45)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(s, s * _rng.randf_range(0.7, 1.15), s))
		bush_xforms.append(Transform3D(basis, p))

	# 4. Yo'l cheti toshlari (katta toshlargagina kolliziya beriladi, scale=1,1,1)
	var rock_shapes : Dictionary = {}
	for _i in range(rock_count):
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var dist_from_edge := _rng.randf_range(0.55, 14.0)
		var edge_x := road_center_x + side * (road_half_width + dist_from_edge)
		var pz := _rng.randf_range(-corridor_half_length, corridor_half_length)
		var p := Vector3(edge_x, -0.03, pz)
		if _in_protected_zone(p, false):
			continue
		var sxz := _rng.randf_range(0.22, 0.85)
		var sy := sxz * _rng.randf_range(0.4, 0.75)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(sxz, sy, sxz))
		rock_xforms.append(Transform3D(basis, p))
		if sxz > 0.52 and dist_from_edge > road_clear_margin:
			var rad_q := snappedf(sxz * 0.62, 0.05)
			if not rock_shapes.has(rad_q):
				var rs := SphereShape3D.new()
				rs.radius = rad_q
				rock_shapes[rad_q] = rs
			var cs := CollisionShape3D.new()
			cs.shape = rock_shapes[rad_q]
			cs.position = p + Vector3(0.0, sy * 0.3, 0.0)
			colliders_body.add_child(cs)

	# MultiMesh yaratish: import qilingan 6 ta qarag'ay + 1 ta qurigan daraxt + buta/tosh
	for i in range(_lp_pines.size()):
		var typed_lp : Array[Transform3D] = []
		for xf in lp_xforms[i]:
			typed_lp.append(xf)
		_spawn_multimesh("PineHero_%d" % (i + 1), _lp_pines[i], null, typed_lp, true)
	for i in range(_ps1_pines.size()):
		var typed_ps1 : Array[Transform3D] = []
		for xf in ps1_xforms[i]:
			typed_ps1.append(xf)
		_spawn_multimesh("PineUnderstory_%d" % (i + 1), _ps1_pines[i], null, typed_ps1, true)
	_spawn_multimesh("DeadTrees", _dead_pine_mesh, null, dead_xforms, true)
	_spawn_multimesh("RoadsideBushes", bush_mesh, _mat_bush, bush_xforms, false)
	_spawn_multimesh("RoadsideRocks", rock_mesh, _mat_rock, rock_xforms, false)

	print("[ENV-1A] ForestCorridor: %d hero + %d understory pines, %d dead, %d bushes, %d rocks | colliders=%d" % [
		placed_hero, placed_under, dead_xforms.size(), bush_xforms.size(), rock_xforms.size(), colliders_body.get_child_count()
	])

func _sample_corridor_pos(min_extra: float, inner_bias: float) -> Vector3:
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var u := _rng.randf()
	if _rng.randf() < inner_bias * 0.65:
		u = u * u # Yo'l yaqinidagi zich daraxt chizig'i
	var dist := road_half_width + road_clear_margin + min_extra + u * (forest_max_offset - road_half_width - road_clear_margin)
	var px := road_center_x + side * dist
	var pz := _rng.randf_range(-corridor_half_length, corridor_half_length)
	var p := Vector3(px, 0.0, pz)
	if _in_protected_zone(p, true):
		return Vector3.INF
	return p

func _in_protected_zone(p: Vector3, check_house_sightline: bool) -> bool:
	# 1. BrokenCar (Car A) va Player start zonasi atrofida bo'shliq
	if p.x > -5.8 and p.x < 5.0 and p.z > -16.0 and p.z < 2.5:
		return true
	# 2. AbandonedHouseV2 + Front Porch + Back Porch + Car B zaxira hovlisi (HOUSE-2)
	if p.x > 8.5 and p.x < 40.5 and p.z > -41.5 and p.z < -12.5:
		return true
	# 3. Uy ayvoniga qarash yo'lagi (Scene 1 ko'rinishi uchun)
	if check_house_sightline and p.x > 2.2 and p.x < 14.5 and p.z > -32.5 and p.z < -22.5:
		return true
	# 4. CrashObstacle hududi bilan to'qnashmaslik
	if Vector2(p.x - crash_obstacle_pos.x, p.z - crash_obstacle_pos.z).length() < 3.0:
		return true
	return false

func _too_close(pt: Vector2, existing: Array[Vector2], min_dist: float) -> bool:
	var md2 := min_dist * min_dist
	for e in existing:
		if pt.distance_squared_to(e) < md2:
			return true
	return false

func _add_trunk_collider(body: StaticBody3D, shapes: Dictionary, pos: Vector3, radius: float, height: float) -> void:
	var rad_q := snappedf(maxf(radius, 0.15), 0.05)
	if not shapes.has(rad_q):
		var s := CylinderShape3D.new()
		s.radius = rad_q
		s.height = height
		shapes[rad_q] = s
	var cs := CollisionShape3D.new()
	cs.shape = shapes[rad_q]
	cs.position = pos + Vector3(0.0, height * 0.5, 0.0)
	body.add_child(cs)

func _spawn_multimesh(node_name: String, mesh: Mesh, mat: Material, xforms: Array[Transform3D], shadows: bool) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

# ── CRASH-1 uchun jismoniy to'qnashuv daraxti / to'siq (avtomatik urilmaydi) ──
func _build_crash_obstacle() -> void:
	var obs := StaticBody3D.new()
	obs.name = "CrashObstacle"
	obs.collision_layer = 1
	obs.collision_mask = 1
	obs.position = crash_obstacle_pos
	add_child(obs)

	var crash_tree_mi := MeshInstance3D.new()
	crash_tree_mi.name = "CrashTreeMesh"
	crash_tree_mi.mesh = _lp_pines[0]
	crash_tree_mi.scale = Vector3(12.2, 12.2, 12.2)
	crash_tree_mi.rotation.z = deg_to_rad(3.5)
	obs.add_child(crash_tree_mi)

	var trunk_col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = crash_trunk_radius
	cyl.height = 5.5
	trunk_col.shape = cyl
	trunk_col.position = Vector3(0.0, cyl.height * 0.5, 0.0)
	obs.add_child(trunk_col)

	# Daraxt ildizi yonida qiyshiq tosh (to'qnashuv zonasi aniq ko'rinsin)
	var rock_mi := MeshInstance3D.new()
	rock_mi.name = "CrashVergeRock"
	rock_mi.mesh = _build_rock_mesh()
	rock_mi.material_override = _mat_rock
	rock_mi.scale = Vector3(0.75, 0.50, 0.85)
	rock_mi.position = Vector3(0.45, 0.05, 0.70)
	obs.add_child(rock_mi)

# ════════════════════════════════════════════════════════════════════════════
# LOW-POLY GEOMETRIYA YORDAMCHILARI (balandlik 1.0 ga normallashtirilgan)
# ════════════════════════════════════════════════════════════════════════════
func _build_cylinder(height: float, bottom_r: float, top_r: float, sides: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for s in range(sides):
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		var c0 := Vector2(cos(a0), sin(a0))
		var c1 := Vector2(cos(a1), sin(a1))
		var bv0 := Vector3(c0.x * bottom_r, 0.0, c0.y * bottom_r)
		var bv1 := Vector3(c1.x * bottom_r, 0.0, c1.y * bottom_r)
		var tv0 := Vector3(c0.x * top_r, height, c0.y * top_r)
		var tv1 := Vector3(c1.x * top_r, height, c1.y * top_r)
		var mid := (a0 + a1) * 0.5
		var n := Vector3(cos(mid), 0.15, sin(mid)).normalized()
		var idx := verts.size()
		verts.append_array([bv0, bv1, tv1, tv0])
		normals.append_array([n, n, n, n])
		indices.append_array([idx, idx + 1, idx + 2, idx, idx + 2, idx + 3])
	return _assemble_mesh(verts, normals, indices)

func _build_pine_crown_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var tiers := [
		[0.24, 0.52, 1.00],
		[0.40, 0.68, 0.82],
		[0.56, 0.82, 0.62],
		[0.72, 1.00, 0.40],
	]
	const SIDES := 7
	for tier in tiers:
		var y0 : float = tier[0]
		var y1 : float = tier[1]
		var r  : float = tier[2]
		for s in range(SIDES):
			var a0 := TAU * float(s) / float(SIDES)
			var a1 := TAU * float(s + 1) / float(SIDES)
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var top := Vector3(0.0, y1, 0.0)
			var mid := (a0 + a1) * 0.5
			var n := Vector3(cos(mid), 0.45, sin(mid)).normalized()
			var idx := verts.size()
			verts.append_array([p0, p1, top])
			normals.append_array([n, n, n])
			indices.append_array([idx, idx + 1, idx + 2])
	return _assemble_mesh(verts, normals, indices)

func _build_dead_tree_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	_append_cyl(verts, normals, indices, Transform3D.IDENTITY, 1.0, 1.0, 0.42, 5)
	_append_cyl(verts, normals, indices,
		Transform3D(Basis.from_euler(Vector3(0.25, 0.6, 0.65)), Vector3(0.0, 0.55, 0.0)),
		0.36, 0.45, 0.14, 4)
	_append_cyl(verts, normals, indices,
		Transform3D(Basis.from_euler(Vector3(-0.35, 2.5, 0.72)), Vector3(0.0, 0.72, 0.0)),
		0.32, 0.36, 0.12, 4)
	return _assemble_mesh(verts, normals, indices)

func _append_cyl(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, xf: Transform3D, h: float, br: float, tr: float, sides: int) -> void:
	for s in range(sides):
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		var bv0 := xf * Vector3(cos(a0) * br, 0.0, sin(a0) * br)
		var bv1 := xf * Vector3(cos(a1) * br, 0.0, sin(a1) * br)
		var tv0 := xf * Vector3(cos(a0) * tr, h, sin(a0) * tr)
		var tv1 := xf * Vector3(cos(a1) * tr, h, sin(a1) * tr)
		var mid := (a0 + a1) * 0.5
		var n := (xf.basis * Vector3(cos(mid), 0.15, sin(mid))).normalized()
		var idx := verts.size()
		verts.append_array([bv0, bv1, tv1, tv0])
		normals.append_array([n, n, n, n])
		indices.append_array([idx, idx + 1, idx + 2, idx, idx + 2, idx + 3])

func _build_bush_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var lobes := [
		[Vector3(0.0, 0.35, 0.0), 0.72, 0.52],
		[Vector3(-0.42, 0.25, 0.25), 0.52, 0.38],
		[Vector3(0.38, 0.28, -0.22), 0.55, 0.40],
	]
	for l in lobes:
		_append_icosa_blob(verts, normals, indices, l[0], l[1], l[2])
	return _assemble_mesh(verts, normals, indices)

func _append_icosa_blob(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, center: Vector3, rxz: float, ry: float) -> void:
	const LAT := 3
	const LON := 5
	var base := verts.size()
	for lat in range(LAT + 1):
		var th := PI * float(lat) / float(LAT)
		for lon in range(LON + 1):
			var ph := TAU * float(lon) / float(LON)
			var p := Vector3(cos(ph) * sin(th) * rxz, cos(th) * ry, sin(ph) * sin(th) * rxz)
			verts.append(center + p)
			normals.append(p.normalized())
	for lat in range(LAT):
		for lon in range(LON):
			var a := base + lat * (LON + 1) + lon
			var b := a + (LON + 1)
			indices.append_array([a, b, b + 1, a, b + 1, a + 1])

func _build_rock_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	const LAT := 4
	const LON := 6
	var rrng := RandomNumberGenerator.new()
	rrng.seed = 4242
	for lat in range(LAT + 1):
		var th := PI * float(lat) / float(LAT)
		for lon in range(LON + 1):
			var ph := TAU * float(lon) / float(LON)
			var j := rrng.randf_range(0.82, 1.18)
			var p := Vector3(cos(ph) * sin(th) * j, cos(th) * j * 0.75 + 0.35, sin(ph) * sin(th) * j)
			verts.append(p)
			normals.append((p - Vector3(0, 0.35, 0)).normalized())
	for lat in range(LAT):
		for lon in range(LON):
			var a := lat * (LON + 1) + lon
			var b := a + (LON + 1)
			indices.append_array([a, b, b + 1, a, b + 1, a + 1])
	return _assemble_mesh(verts, normals, indices)

func _assemble_mesh(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
