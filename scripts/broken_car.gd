## broken_car.gd
## THE LAST NIGHT — Mashina instansiyasi (Car A: McLaren MP4-12C / DriveableVehicle)
## Umumiy haydash, eshik, chiroq, tutun va rol/qulf tizimi `vehicle_base.gd`
## (`DriveableVehicle`) dan meros olinadi.
## Car A maxsus holati (`CAR-2`): `is_wrecked` / `set_wrecked(wrecked)` orqali
## halokatdan keyin doimiy o'chirilgan (non-drivable), tutunli va farasi shikastlangan holat.

extends DriveableVehicle

@export_group("Wrecked State (Car A)")
@export var is_wrecked : bool = false

var _wreck_initialized    : bool = false
var _last_applied_wrecked : bool = false
var _smoke_configured     : bool = false

var _damage_built         : bool = false
var _damage_root          : Node3D = null
var _hood_node            : Node3D = null
var _hood_base_xform      : Transform3D = Transform3D.IDENTITY
var _headlight_r_glass    : Node3D = null
var _damage_swaps         : Array[Dictionary] = [] # [{orig: MeshInstance3D, wrecked: MeshInstance3D}]

func _ready() -> void:
	# Boshlang'ich sog'lom holatda tutun va miltillash o'chiq turadi;
	# agar oldindan is_wrecked=true bo'lsa shunga moslanadi.
	if not is_wrecked:
		engine_smoke = false
		flicker_lights = false
	super._ready()
	_ensure_damage_visuals()
	_ensure_smoke_configured()
	_apply_wreck_state(is_wrecked, true)
	print("=== VEHICLE READY [%s | role=%s | wrecked=%s] ===" % [
		vehicle_id,
		"CAR_A" if vehicle_role == VehicleRole.CAR_A else "CAR_B",
		str(is_wrecked),
	])
	print("Faralar: ", "Shikastlangan (chap miltillaydi, o'ng o'chgan)" if is_wrecked else ("Yoqilgan" if headlights_on else "O'chgan"))
	print("Tutun:   ", "Chiqyapti" if (smoke_l and smoke_l.emitting) else "O'chgan")
	print("Eshiklar: ", "Harakatlanadi (hinge: " + door_node_name + ")" if has_functional_doors() else "Eshik node'i topilmadi")
	print("G'ildiraklar: ", _wheels.size(), " ta alohida node ulandi")

func set_drivable(value: bool) -> void:
	# Halokatdan keyin odatiy o'yin jarayonida Car A qayta haydaladigan bo'lmasligi shart.
	if is_wrecked and value:
		super.set_drivable(false)
		return
	super.set_drivable(value)

func set_wrecked(wrecked: bool) -> void:
	_apply_wreck_state(wrecked, false)

func get_ignition_fail_message() -> String:
	return "Engine won't start" if is_wrecked else ""

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# Halokatdan keyin old o'ng g'ildirakni biroz qiyshaytirish (faqat vizual, fizika to'xtagan)
	if is_wrecked and _wheels.size() >= 2 and _wheel_bases.size() >= 2:
		var w_fr := _wheels[1]
		if w_fr != null and is_instance_valid(w_fr):
			var base_xf := _wheel_bases[1]
			var bent_rot := Basis(Vector3.UP, deg_to_rad(8.0)) * Basis(Vector3.FORWARD, deg_to_rad(6.5))
			w_fr.transform = Transform3D((base_xf.basis * bent_rot).orthonormalized(), base_xf.origin + Vector3(-0.04, 0.02, 0.03))


func _process(delta: float) -> void:
	if not is_wrecked:
		super._process(delta)
		return
	if not flicker_lights or not headlights_on:
		return
	_flicker_timer += delta
	if _flicker_timer >= _flicker_period:
		_flicker_timer = 0.0
		_flicker_period = randf_range(0.06, 0.28)
		if headlight_l:
			headlight_l.visible = true
			headlight_l.light_energy = randf_range(0.12, 0.95)
		if headlight_r:
			headlight_r.visible = false
			headlight_r.light_energy = 0.0

func _apply_wreck_state(wrecked: bool, force: bool) -> void:
	if _wreck_initialized and _last_applied_wrecked == wrecked and not force:
		if wrecked:
			super.set_drivable(false)
		return

	_wreck_initialized = true
	_last_applied_wrecked = wrecked
	is_wrecked = wrecked

	if wrecked:
		super.set_drivable(false)
		_driving_active = false
		_speed_mps = 0.0
		_steer_angle = 0.0
		velocity = Vector3.ZERO
		engine_smoke = true
		flicker_lights = true
		_ensure_smoke_configured()
		_ensure_damage_visuals()
		_set_damage_visuals_active(true)
		_set_smoke_emitting(true)
		_apply_wrecked_lights()
	else:
		engine_smoke = false
		flicker_lights = false
		super.set_drivable(true)
		_set_damage_visuals_active(false)
		_set_smoke_emitting(false)
		_apply_healthy_lights()

func _ensure_smoke_configured() -> void:
	if _smoke_configured:
		return
	var prev_smoke := engine_smoke
	engine_smoke = true
	_setup_smoke()
	engine_smoke = prev_smoke
	_smoke_configured = true

func _set_smoke_emitting(active: bool) -> void:
	if smoke_l:
		smoke_l.emitting = active
	if smoke_r:
		smoke_r.emitting = active

func _apply_healthy_lights() -> void:
	if not headlights_on:
		if headlight_l: headlight_l.visible = false
		if headlight_r: headlight_r.visible = false
	else:
		if headlight_l:
			headlight_l.visible = true
			headlight_l.light_color = Color(0.95, 0.90, 0.75)
			headlight_l.light_energy = 2.5
			headlight_l.omni_range = 18.0
		if headlight_r:
			headlight_r.visible = true
			headlight_r.light_color = Color(0.95, 0.90, 0.75)
			headlight_r.light_energy = 2.5
			headlight_r.omni_range = 18.0
	if interior_light:
		interior_light.light_color = Color(0.60, 0.70, 0.90)
		interior_light.light_energy = 0.55

func _apply_wrecked_lights() -> void:
	if headlight_l:
		headlight_l.visible = headlights_on
		headlight_l.light_color = Color(0.85, 0.72, 0.50)
		headlight_l.light_energy = 0.65 if headlights_on else 0.0
		headlight_l.omni_range = 12.0
	if headlight_r:
		headlight_r.visible = false
		headlight_r.light_energy = 0.0
	if interior_light:
		interior_light.light_color = Color(0.55, 0.35, 0.30)
		interior_light.light_energy = 0.25
	_flicker_timer = 0.0
	_flicker_period = 0.08


# ════════════════════════════════════════════════════════════════════════════
# CAR-2A: ASLI GLB GA TEGMASDAN AVTOHALOKAT SHIKASTI VIZUAL TIZIMI
# ════════════════════════════════════════════════════════════════════════════
func _ensure_damage_visuals() -> void:
	if _damage_built or car_model == null:
		return
	_damage_built = true

	_hood_node = car_model.find_child("Body_006_13", true, false) as Node3D
	if _hood_node != null:
		_hood_base_xform = _hood_node.transform
	_headlight_r_glass = car_model.find_child("Body_004_11", true, false) as Node3D

	var existing_root := get_node_or_null("CarADamageVisuals") as Node3D
	if existing_root != null:
		_damage_root = existing_root
		return

	_damage_root = Node3D.new()
	_damage_root.name = "CarADamageVisuals"
	_damage_root.visible = false
	add_child(_damage_root)

	# 1. Old va o'ng old qism vertex-crumple nusxalari (haydovchi eshigi Body_001_9 daxlsiz)
	var scrape_tex := _generate_scrape_decal_texture()
	for mesh_name in ["Object_22", "Object_14", "Object_13", "Object_61"]:
		var orig := car_model.find_child(mesh_name, true, false) as MeshInstance3D
		if orig == null or orig.mesh == null:
			continue
		var crumpled := _build_crumpled_mesh_variant(orig, mesh_name == "Object_61")
		if crumpled != null:
			crumpled.name = mesh_name + "_Wrecked"
			crumpled.visible = false
			orig.get_parent().add_child(crumpled)
			_damage_swaps.append({"orig": orig, "wrecked": crumpled})
			if mesh_name == "Object_22" or mesh_name == "Object_61":
				var scrape_ov := _build_impact_scrape_overlay(crumpled, orig.name == "Object_61", scrape_tex)
				if scrape_ov != null:
					_damage_root.add_child(scrape_ov)

	# 2. Darz ketgan old oyna (Object_31 old oyna uchburchaklaridan aniq egri yuza)
	var crack_mi := _build_cracked_windshield_overlay()
	if crack_mi != null:
		_damage_root.add_child(crack_mi)

	# 3. Singan o'ng fara uyasi va bukilgan o'ng bamper burchagi detallari
	_build_broken_right_headlight_socket(_damage_root)


func _set_damage_visuals_active(active: bool) -> void:
	if _damage_root and is_instance_valid(_damage_root):
		_damage_root.visible = active

	for pair in _damage_swaps:
		var orig := pair.get("orig") as MeshInstance3D
		var wrecked := pair.get("wrecked") as MeshInstance3D
		if orig and is_instance_valid(orig):
			orig.visible = not active
		if wrecked and is_instance_valid(wrecked):
			wrecked.visible = active

	if _hood_node and is_instance_valid(_hood_node):
		if active:
			# Kapot qulfi uzilib biroz tepaga ko'tarilgan va o'ngga qiyshaygan holat
			var sprung_rot := Basis(Vector3.RIGHT, deg_to_rad(-6.5)) \
				* Basis(Vector3.UP, deg_to_rad(-2.4)) \
				* Basis(Vector3.FORWARD, deg_to_rad(3.2))
			_hood_node.transform = Transform3D(
				_hood_base_xform.basis * sprung_rot,
				_hood_base_xform.origin + Vector3(-0.015, 0.038, 0.025)
			)
		else:
			_hood_node.transform = _hood_base_xform

	if _headlight_r_glass and is_instance_valid(_headlight_r_glass):
		_headlight_r_glass.visible = not active

	if not active and _wheels.size() >= 2 and _wheel_bases.size() >= 2:
		var w_fr := _wheels[1]
		if w_fr != null and is_instance_valid(w_fr):
			w_fr.transform = _wheel_bases[1]


func _build_crumpled_mesh_variant(orig: MeshInstance3D, is_hood: bool) -> MeshInstance3D:
	var to_car : Transform3D = global_transform.affine_inverse() * orig.global_transform
	var to_local_mesh : Transform3D = to_car.affine_inverse()
	var impact_center := Vector3(0.42, 0.50, -2.32)

	var new_mesh := ArrayMesh.new()
	for surf_idx in range(orig.mesh.get_surface_count()):
		var arrays := orig.mesh.surface_get_arrays(surf_idx)
		if arrays.is_empty():
			continue
		var verts : PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var norms : PackedVector3Array = PackedVector3Array()
		if arrays[Mesh.ARRAY_NORMAL] != null:
			norms = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		var colors := PackedColorArray()
		colors.resize(verts.size())

		for i in range(verts.size()):
			var car_p := to_car * verts[i]
			var v_col := Color(1.0, 1.0, 1.0, 1.0)

			# Faqat old va old-o'ng zarba zonasi (z < -1.35) bukiladi; kabina/eshiklar daxlsiz
			if car_p.z < -1.35:
				var z_t := clampf((-car_p.z - 1.35) / 1.08, 0.0, 1.0)
				var d_imp := Vector2(car_p.x - impact_center.x, car_p.z - impact_center.z).length()
				var core_w := clampf(1.0 - d_imp / 1.05, 0.0, 1.0)
				core_w = core_w * core_w

				if z_t > 0.001 or core_w > 0.001:
					var ripple := sin(car_p.x * 18.0 + car_p.z * 22.0) * 0.022 * maxf(core_w, z_t * 0.45)
					var disp := Vector3.ZERO
					if is_hood:
						# Kapot old burchagi eziladi, o'rta qismi tepaga bo'rtib bukiladi
						var buckle_mid := clampf(1.0 - absf(car_p.z - (-1.82)) / 0.42, 0.0, 1.0)
						disp.y = buckle_mid * 0.115 - core_w * 0.085 + ripple * 0.8
						disp.z = core_w * 0.20 + z_t * 0.08
						disp.x = -core_w * 0.055
					else:
						# Old bamper va o'ng qanot ichkariga qisiladi, pastki lab qiyshayadi
						var front_w := z_t * z_t
						disp.z = core_w * 0.29 + front_w * 0.075
						disp.x = -core_w * 0.085
						disp.y = (-0.075 * core_w if car_p.y < 0.56 else 0.052 * core_w) + ripple

					var new_car_p := car_p + disp
					verts[i] = to_local_mesh * new_car_p

					# Daraxt po'stlog'i, kuyik va qirilgan bo'yoq izi (faqat zarba zonasida)
					var scuff := clampf(core_w * 0.88 + z_t * 0.28 + clampf(ripple * 10.0, 0.0, 0.35), 0.0, 0.88)
					v_col = Color(
						lerpf(1.0, 0.16, scuff),
						lerpf(1.0, 0.14, scuff),
						lerpf(1.0, 0.12, scuff),
						1.0
					)
			colors[i] = v_col

		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = colors
		new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

		# Vertex color qirilishlarini ko'rsatish uchun material nusxasini sozlash
		var orig_mat := orig.get_active_material(surf_idx)
		if orig_mat is StandardMaterial3D:
			var m := (orig_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.vertex_color_use_as_albedo = true
			if is_hood or orig.name == "Object_22":
				m.roughness = clampf(m.roughness + 0.18, 0.2, 0.95)
			new_mesh.surface_set_material(new_mesh.get_surface_count() - 1, m)
		elif orig_mat != null:
			new_mesh.surface_set_material(new_mesh.get_surface_count() - 1, orig_mat)

	var out := MeshInstance3D.new()
	out.mesh = new_mesh
	out.transform = orig.transform
	out.cast_shadow = orig.cast_shadow
	return out


func _build_cracked_windshield_overlay() -> MeshInstance3D:
	var glass_mi := car_model.find_child("Object_31", true, false) as MeshInstance3D
	if glass_mi == null or glass_mi.mesh == null:
		return null

	var to_car : Transform3D = global_transform.affine_inverse() * glass_mi.global_transform
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var kept_tris := 0
	for surf_idx in range(glass_mi.mesh.get_surface_count()):
		var arrays := glass_mi.mesh.surface_get_arrays(surf_idx)
		if arrays.is_empty():
			continue
		var verts : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms : PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var indices : PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()

		var tri_count := indices.size() / 3 if not indices.is_empty() else verts.size() / 3
		for ti in range(tri_count):
			var i0 := indices[ti * 3] if not indices.is_empty() else ti * 3
			var i1 := indices[ti * 3 + 1] if not indices.is_empty() else ti * 3 + 1
			var i2 := indices[ti * 3 + 2] if not indices.is_empty() else ti * 3 + 2

			var p0 := to_car * verts[i0]
			var p1 := to_car * verts[i1]
			var p2 := to_car * verts[i2]
			var ctr := (p0 + p1 + p2) / 3.0

			# Faqat McLaren old oynasi (windshield) sohasi
			if ctr.x < -0.68 or ctr.x > 0.74 or ctr.y < 0.73 or ctr.y > 1.16 or ctr.z < -1.26 or ctr.z > -0.52:
				continue

			for k_idx in range(3):
				var idx_k := i0 if k_idx == 0 else (i1 if k_idx == 1 else i2)
				var cp := p0 if k_idx == 0 else (p1 if k_idx == 1 else p2)
				var cn := (to_car.basis * norms[idx_k]).normalized() if idx_k < norms.size() else Vector3(0.0, 0.7, -0.7).normalized()
				var u := clampf((cp.x - (-0.664)) / 1.389, 0.0, 1.0)
				var v_uv := clampf(1.0 - (cp.y - 0.740) / 0.406, 0.0, 1.0)
				st.set_normal(cn)
				st.set_uv(Vector2(u, v_uv))
				st.add_vertex(cp + cn * 0.004)
			kept_tris += 1

	if kept_tris == 0:
		return null

	var crack_mesh := st.commit()
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_texture = _generate_windshield_crack_texture()
	crack_mat.albedo_color = Color(0.92, 0.95, 0.98, 0.92)
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	crack_mat.roughness = 0.25
	crack_mat.metallic = 0.0
	crack_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	crack_mesh.surface_set_material(0, crack_mat)

	var overlay := MeshInstance3D.new()
	overlay.name = "CrackedWindshieldOverlay"
	overlay.mesh = crack_mesh
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return overlay


func _generate_windshield_crack_texture() -> ImageTexture:
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# O'ng/markaz zarba nuqtasi (haydovchi old ko'rish chizig'ini butunlay to'smaydi)
	var impact := Vector2(0.67, 0.56)
	var impact_px := Vector2(impact.x * w, impact.y * h)

	# Markaziy ezilgan oyna yoriq dog'i
	for yy in range(maxi(0, int(impact_px.y) - 24), mini(h, int(impact_px.y) + 25)):
		for xx in range(maxi(0, int(impact_px.x) - 24), mini(w, int(impact_px.x) + 25)):
			var d := Vector2(xx, yy).distance_to(impact_px)
			if d < 18.0:
				var a := clampf((1.0 - d / 18.0) * 0.55, 0.0, 0.55)
				img.set_pixel(xx, yy, Color(0.88, 0.93, 0.98, a))

	# Radial yoriq nurlari
	var ray_angles : Array[float] = [
		-2.95, -2.55, -2.18, -1.80, -1.42, -1.05, -0.62, -0.22,
		0.15, 0.54, 0.95, 1.38, 1.82, 2.24, 2.68, 3.05,
	]
	var ring_radii : Array[float] = [28.0, 60.0, 102.0, 152.0]
	var prev_ring_pts : Array[Vector2] = []

	for r_idx in range(ring_radii.size()):
		var rad : float = ring_radii[r_idx]
		var ring_pts : Array[Vector2] = []
		for a_idx in range(ray_angles.size()):
			var ang : float = ray_angles[a_idx] + sin(float(a_idx * 3 + r_idx)) * 0.08
			var pt := impact_px + Vector2(cos(ang), sin(ang) * 0.78) * rad
			ring_pts.append(pt)
			var from_pt := impact_px if r_idx == 0 else prev_ring_pts[a_idx]
			_draw_crack_line(img, from_pt, pt, 1.0 - float(r_idx) * 0.16, 2 if r_idx <= 1 else 1)

		# O'rgimchak to'ri ko'ndalang halqalari
		for a_idx in range(ray_angles.size()):
			if r_idx <= 2 or (a_idx % 2 == 0):
				var p_a := ring_pts[a_idx]
				var p_b := ring_pts[(a_idx + 1) % ring_pts.size()]
				_draw_crack_line(img, p_a, p_b, 0.68 - float(r_idx) * 0.10, 1)
		prev_ring_pts = ring_pts

	# Chap/haydovchi tomoni bo'ylab ham bitta uzun yoriq cho'ziladi (kabina ichidan aniq ko'rinadi)
	_draw_crack_line(img, impact_px, Vector2(w * 0.34, h * 0.42), 0.72, 1)
	_draw_crack_line(img, Vector2(w * 0.34, h * 0.42), Vector2(w * 0.18, h * 0.62), 0.50, 1)

	return ImageTexture.create_from_image(img)


func _draw_crack_line(img: Image, a: Vector2, b: Vector2, strength: float, thickness: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var dist := a.distance_to(b)
	var steps := maxi(int(dist * 1.4), 2)
	for s in range(steps + 1):
		var t := float(s) / float(steps)
		var p := a.lerp(b, t)
		var cx := int(roundf(p.x))
		var cy := int(roundf(p.y))
		for oy in range(-thickness + 1, thickness):
			for ox in range(-thickness + 1, thickness):
				var px := cx + ox
				var py := cy + oy
				if px < 0 or px >= w or py < 0 or py >= h:
					continue
				var edge_fade := 1.0 if (ox == 0 and oy == 0) else 0.52
				var alpha := clampf(strength * edge_fade, 0.0, 0.92)
				var cur := img.get_pixel(px, py)
				if alpha > cur.a:
					img.set_pixel(px, py, Color(0.92, 0.96, 1.0, alpha))


func _generate_scrape_decal_texture() -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Markaziy zarba dog'i (kuyik, daraxt po'stlog'i va ochilib qolgan kulrang metall)
	var ctr := Vector2(sz * 0.5, sz * 0.5)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(x, y)
			var dx := (p.x - ctr.x) / (sz * 0.45)
			var dy := (p.y - ctr.y) / (sz * 0.42)
			var r := sqrt(dx * dx + dy * dy)
			var noise := sin(float(x) * 0.19) * cos(float(y) * 0.23) * 0.14 + sin(float(x + y) * 0.09) * 0.10
			if r + noise < 0.72:
				var strength := clampf(1.0 - (r + noise) / 0.72, 0.0, 0.92)
				var bark := clampf(sin(float(y) * 0.45 + float(x) * 0.04) * 0.5 + 0.5, 0.0, 1.0)
				var col := Color(0.11, 0.10, 0.10).lerp(Color(0.24, 0.17, 0.11), bark * 0.65)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, strength * 0.92))

	# Gorizontal qirilish izlari (daraxtga sirpanib urilgan tomon bo'ylab)
	for line_idx in range(14):
		var y0 := int(38.0 + float(line_idx) * 13.0)
		var x0 := int(16.0 + float((line_idx * 17) % 35))
		var x1 := int(sz - 16 - float((line_idx * 13) % 30))
		_draw_crack_line(img, Vector2(x0, y0), Vector2(x1, y0 + ((line_idx % 3) - 1) * 5), 0.78, 1)
		# Tirnalgan chiziqlarni quyuq kulrang/jigarrangga bo'yash
		for sx in range(x0, x1 + 1, 2):
			if y0 >= 0 and y0 < sz:
				var cur := img.get_pixel(sx, y0)
				img.set_pixel(sx, y0, Color(0.16, 0.13, 0.10, maxf(cur.a, 0.72)))

	return ImageTexture.create_from_image(img)


func _build_impact_scrape_overlay(deformed_mi: MeshInstance3D, is_hood: bool, scrape_tex: ImageTexture) -> MeshInstance3D:
	if deformed_mi == null or deformed_mi.mesh == null:
		return null
	var to_car : Transform3D = global_transform.affine_inverse() * deformed_mi.global_transform
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kept := 0

	for surf_idx in range(deformed_mi.mesh.get_surface_count()):
		var arrays := deformed_mi.mesh.surface_get_arrays(surf_idx)
		if arrays.is_empty():
			continue
		var verts : PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms : PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var indices : PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()

		var tri_count := indices.size() / 3 if not indices.is_empty() else verts.size() / 3
		for ti in range(tri_count):
			var i0 := indices[ti * 3] if not indices.is_empty() else ti * 3
			var i1 := indices[ti * 3 + 1] if not indices.is_empty() else ti * 3 + 1
			var i2 := indices[ti * 3 + 2] if not indices.is_empty() else ti * 3 + 2

			var p0 := to_car * verts[i0]
			var p1 := to_car * verts[i1]
			var p2 := to_car * verts[i2]
			var ctr := (p0 + p1 + p2) / 3.0

			# Old/o'ng bamper zarbasi va o'ng qanot qirilishlari + kapot bukilgan chiziq
			var in_front_impact := (ctr.z < -1.62 and ctr.x > -0.18)
			var in_side_scrape := (ctr.x > 0.56 and ctr.z >= -1.85 and ctr.z <= -0.95 and ctr.y < 0.85)
			var in_hood_crease := (is_hood and ctr.z < -1.52 and ctr.x > -0.35)
			if not (in_front_impact or in_side_scrape or in_hood_crease):
				continue

			for k_idx in range(3):
				var idx_k := i0 if k_idx == 0 else (i1 if k_idx == 1 else i2)
				var cp := p0 if k_idx == 0 else (p1 if k_idx == 1 else p2)
				var cn := (to_car.basis * norms[idx_k]).normalized() if idx_k < norms.size() else Vector3(0.2, 0.5, -0.8).normalized()
				var u := clampf((cp.x - (-0.18)) / 1.15, 0.0, 1.0)
				var v_uv := clampf((cp.z - (-2.42)) / 1.48, 0.0, 1.0)
				st.set_normal(cn)
				st.set_uv(Vector2(u, v_uv))
				st.add_vertex(cp + cn * 0.006)
			kept += 1

	if kept == 0:
		return null

	var ov_mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = scrape_tex
	mat.albedo_color = Color(0.95, 0.92, 0.88, 0.96)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.94
	mat.metallic = 0.25
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ov_mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = deformed_mi.name + "_ScrapeOverlay"
	mi.mesh = ov_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_broken_right_headlight_socket(parent: Node3D) -> void:
	# Body_004_11 yashirilgach fara uyasining ichki qismi quyuq kuyik va singan shishalar bilan qoplanadi
	var soot_mat := StandardMaterial3D.new()
	soot_mat.albedo_color = Color(0.04, 0.04, 0.05, 1.0)
	soot_mat.roughness = 0.95
	soot_mat.metallic = 0.05

	var socket := MeshInstance3D.new()
	socket.name = "BrokenRightHeadlightSocket"
	var box := BoxMesh.new()
	box.size = Vector3(0.16, 0.065, 0.19)
	socket.mesh = box
	socket.material_override = soot_mat
	socket.position = Vector3(0.68, 0.585, -1.89)
	socket.rotation_degrees = Vector3(12.0, -18.0, -8.0)
	parent.add_child(socket)

	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color(0.75, 0.82, 0.90, 0.62)
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard_mat.roughness = 0.2
	shard_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for si in range(4):
		var shard := MeshInstance3D.new()
		shard.name = "BrokenGlassShard_%d" % si
		var p := PrismMesh.new()
		p.size = Vector3(0.05, 0.065, 0.007)
		shard.mesh = p
		shard.material_override = shard_mat
		shard.position = Vector3(0.64 + float(si) * 0.04, 0.58 + float(si % 2) * 0.015, -1.91 + float(si) * 0.02)
		shard.rotation_degrees = Vector3(28.0 + float(si) * 16.0, -22.0 + float(si) * 14.0, float(si) * 32.0)
		parent.add_child(shard)
