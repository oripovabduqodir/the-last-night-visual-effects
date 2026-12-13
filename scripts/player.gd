## player.gd
## THE LAST NIGHT — First-person player controller
## CharacterBody3D: WASD walking, mouse-look, sprinting, smooth acceleration, gravity
## First-person full-body character with procedural walk/run cycles & shadows

extends CharacterBody3D

# ── Movement & Camera Settings (Inspector orqali ham sozlash mumkin) ─────────
@export_group("Tezlik Sozlamalari")
@export var walk_speed        : float = 3.2    # Tabiiy survival-horror yurish (m/s)
@export var run_speed         : float = 5.8    # Yugurish (Shift) (m/s)
@export var jump_velocity     : float = 5.0    # Sakrash kuchi (m/s)
@export var acceleration      : float = 28.0   # Tezlanish
@export var deceleration      : float = 34.0   # To'xtash
@export var air_control_accel : float = 25.0   # Havoda boshqarish
@export var mouse_sensitivity : float = 0.002  # Sichqoncha sezgirligi

# Camera vertical limits (prevent unnatural flipping & torso clipping)
# PITCH_MAX: Juda past qilib qo'yildi (55°) — yuqoriga qaraganda bosh ichi ko'rinmasin
# PITCH_MIN: Pastga qarash (-60°) — oyoqlar ko'rinsin amma tana ichi emas
const PITCH_MAX : float =  deg_to_rad(55.0)
const PITCH_MIN : float = -deg_to_rad(60.0) # Tabiiy bosh egilishi (pastga oyoqlarga qarash)

# ── Mashina salonida (seated) qo'l/oyoq sozlamalari ─────────────────────────
# Gavin modelini o'rindiqqa moslab pastga tushirish (standart y = 0.402).
# B-12: tana ko'rinadigan bo'lgach, son/tizza o'rindiq yostig'iga tegishi uchun
# qo'shimcha 0.20 m pastga tushirildi (avval -0.2947 edi).
const SEATED_GAVIN_Y  : float = -0.4947

# B-12: o'tirganda ko'rinadigan tana qismlari (Layer 1).
# Bosh, yuz, soch, ko'z, tish va 3-shaxs qo'llari BU RO'YXATDA EMAS —
# ular Layer 2 da (shadows-only) qoladi, shuning uchun kamera bosh ichiga
# kirmaydi va birinchi shaxs qo'llari bilan ikkilanmaydi.
const SEATED_VISIBLE_MESHES : Array[String] = [
	"Object_22",  # jinsi shim (son, tizza)
	"Object_24",  # etiklar (oyoq)
	"Object_28",  # kurtka (tana)
	"Object_30",  # kiyim qatlami (tana)
]
# Rul ushlash nuqtalari — mashina lokal koordinatalarida (9 va 3 o'clock).
const WHEEL_GRIP_L    : Vector3 = Vector3(-0.445, 0.795, -0.495)
const WHEEL_GRIP_R    : Vector3 = Vector3(-0.145, 0.795, -0.495)
const WHEEL_DIR_L     : Vector3 = Vector3(0.15, -0.10, -0.98)
const WHEEL_DIR_R     : Vector3 = Vector3(-0.15, -0.10, -0.98)
const WHEEL_POLE_L    : Vector3 = Vector3(-0.78, 0.40, 0.05)
const WHEEL_POLE_R    : Vector3 = Vector3(0.18, 0.40, 0.05)

# Barmoqlar qisilishi (grab animatsiyasidan olingan qiymatlar — 50° bukilish).
const GRIP_FINGERS    : Quaternion = Quaternion(0.422618, 0.0, 0.0, 0.906308)
const GRIP_THUMB      : Quaternion = Quaternion(0.357004, -0.081367, 0.031234, 0.930028)

var _gravity : float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _camera : Camera3D = $Camera3D
@onready var _collision : CollisionShape3D = $CollisionShape3D
var _anim_player     : AnimationPlayer = null
var _current_anim    : String = ""

# First-Person Hands
var _fp_anim_player  : AnimationPlayer = null
var _fp_hands        : Node3D = null
var _hands_tween     : Tween = null
var _is_interacting  : bool = false

# First-Person Hands holatlari
const FP_HANDS_DEFAULT_POS := Vector3(0.0, -0.30, -0.40)
const FP_HANDS_DEFAULT_ROT := Vector3(10.0, 0.0, 0.0)

# H-1: fp_hands.glb ning bind-pozasi ikkala qo'lni oldinga cho'zgan holda keladi
# (Elbow z-0.29, Wrist z-0.23, Fingers z-0.08 -> ~0.86 m oldinga).
# IK faol bo'lmaganda shu poza ko'rinardi — ya'ni qo'llar doim oldinga uzatilgan.
# Quyidagi burilishlar qo'llarni pastga-oshib tushadigan tabiiy holatga keltiradi.
const FP_ARM_RELAX_SHOULDER_DEG : float = -105.0  # Yelka pastga (X o'qi atrofida)
const FP_ARM_RELAX_ELBOW_DEG    : float = 45.0    # Tirsak bukilishi
const FP_HANDS_RELAX_POS        := Vector3(0.0, -0.30 + 0.55, -0.45)
const FP_HANDS_RELAX_ROT        := Vector3(10.0, 0.0, 0.0)

# Salonda o'tirganda qo'llar rulga qo'yiladi (kameraga nisbatan siljish).
# Chap qo'l 9 o'clock, o'ng qo'l 3 o'clock, rul aylanasiga to'g'ri joylashgan.
const DRIVING_HANDS_OFFSET := Vector3(0.0, -0.22, -0.42)
const DRIVING_HANDS_ROT    := Vector3(-12.0, 0.0, 0.0)

# ── Vehicle (mashina) holati ────────────────────────────────────────────────
# Boshqa tizim (VehicleInteraction) E tugmasini o'zi boshqarayotganda
# player.gd "grab" animatsiyasini ishga tushirmasligi uchun bayroq.
var external_interaction_locked : bool = false
var _controls_locked        : bool = false   # Yurish/Yugurish/Sakrash bloklangan
var _in_vehicle             : bool = false   # O'yinchi mashina salonida
var _vehicle_forward_yaw    : float = 0.0    # Mashina old tomoni yo'nalishi (Y o'qi)
const SEATED_YAW_LIMIT      : float = deg_to_rad(90.0) # Chapga/O'ngga maksimal 90°
var _camera_transitioning   : bool = false # Kamera tween paytida sichqoncha bloklangan
var _camera_base_position   : Vector3 = Vector3(0.0, 1.65, 0.0)
var _crouch                 : float = 0.0    # Eshik tutqichiga egilish (kamera pastga)

# ── Qo'l IK tizimi (rul ushlash + eshik tutqichi) ──────────────────────────
var _fp_skel        : Skeleton3D = null
var _fp_bones       : Dictionary = {}
var _fp_arm_lens    : Dictionary = {}
var _fp_anim_suspended : bool = false
var _overrides_on   : bool = false

var _ik_target      : Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ik_dir         : Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _ik_pole        : Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ik_weight      : Array[float] = [0.0, 0.0]
var _ik_reach       : Array[bool] = [false, false]
var _ik_fade        : Array[float] = [0.35, 0.35]
var _grip_weight    : Array[float] = [0.0, 0.0]
var _grip_target    : Array[float] = [0.0, 0.0]
var _wheel_hold     : Array[bool] = [false, false]
var _ik_side        : Array[bool] = [false, false]
var _drive_xform    : Transform3D = Transform3D.IDENTITY
var _drive_valid    : bool = false
var _drive_vehicle  : Node3D = null
var _drive_ik_targets : Dictionary = {}

var _gavin          : Node3D = null
var _gavin_default_y: float = 0.0
var _camera_neck_offset : Vector3 = Vector3.ZERO
var _camera_shake_offset: Vector3 = Vector3.ZERO
var _camera_shake_roll  : float = 0.0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# Birinchi shaxs kamerasi: Layer 2 ni (bosh va yuz) ko'rmaydi
	_camera.set_cull_mask_value(2, false)
	
	# Near clipping: 0.07 m — kamera boshga kirib ketmasin
	# (player.tscn da ham near = 0.07 sozlangan, shu yerda ham tasdiqlash)
	_camera.near = 0.07
	
	var model = get_node_or_null("GavinModel")
	if model:
		_setup_first_person_mesh(model)
		_gavin = model as Node3D
		_gavin_default_y = _gavin.position.y
	
	_setup_animations()
	_setup_fp_hands()
	
	print("=== PLAYER INITIALIZED ===")
	print("Model: Gavin Reed (Detroit: Become Human)")
	print("W / S       -> Yurish (Oldinga / Orqaga)")
	print("A / D       -> Chapga / O'ngga siljish")
	print("Shift       -> Yugurish (Sprint)")
	print("Space       -> Sakrash")
	print("E           -> Buyumni olish / Mashinaga kirish-chiqish")
	print("F           -> Eshikni ochish (Door interaction animatsiyasi)")
	print("R           -> Qo'l uzatish (Reach animatsiyasi)")
	print("Mouse       -> 360 qarash")
	print("ESC         -> Kursorni bo'shatish / Pauza")

## ── Birinchi shaxs kamerasi uchun bosh, gavda va oyoqlarni to'g'ri sozlash
## Bosh, yuz, bo'yin, kurtka va ko'krak qismlari kameraga ko'rinmaydi (Layer 2 ga o'tkaziladi),
## lekin SHADOWS_ONLY sozlamasi tufayli yerga to'liq odam soyasini tushirishda davom etadi!
## Pastga qaraganda faqat oyoqlar (jinsi shim va etiklar) ko'rinadi — kamera ichiga kirib ketmaydi!
func _setup_first_person_mesh(model: Node) -> void:
	var meshes: Array[VisualInstance3D] = []
	_gather_visual_instances(model, meshes)
	
	print("First-person mesh tekshiruvi: Topilgan meshlar soni = ", meshes.size())
	
	for mesh in meshes:
		var n_name : String = mesh.name.to_lower()
		var res_name : String = ""
		if mesh is MeshInstance3D and mesh.mesh:
			res_name = mesh.mesh.resource_name.to_lower()
		
		# Faqat pastki oyoqlar va etiklar kameraga ko'rinadi:
		var is_lower_body : bool = false
		if n_name in ["object_22", "object_24"]: # Jeans va boots
			is_lower_body = true
		elif "jeans" in n_name or "jeans" in res_name or "shoes" in n_name or "shoes" in res_name or "boot" in n_name or "boot" in res_name:
			is_lower_body = true
		
		if is_lower_body:
			# Oyoqlar va etiklar: birinchi shaxs kamerasiga to'liq ko'rinadi (Layer 1)
			mesh.visible = true
			mesh.set_layer_mask_value(1, true)
			mesh.set_layer_mask_value(2, false)
			if mesh is GeometryInstance3D:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

			print("  [OYOQLAR - Ko'rinadi] Mesh: ", mesh.name, " (", res_name, ") -> Layer 1 (Visible)")
		else:
			# Bosh, yuz, soch, kurtka, ko'ylak, nishonlar va 3-shaxs qo'llari:
			# Kameraga ko'rinmaydi (Layer 2), shuning uchun pastga qaraganda ichki bo'shliqqa kirib ketmaydi!
			# Lekin SHADOWS_ONLY tufayli oy nuri va fonar ostida yerga to'liq gavda soyasi tushadi!
			mesh.visible = true
			mesh.set_layer_mask_value(1, false)
			mesh.set_layer_mask_value(2, true)
			if mesh is GeometryInstance3D:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			print("  [GAVDA/BOSH - Soyada qoladi] Mesh: ", mesh.name, " (", res_name, ") -> Layer 2 (Shadows Only)")

func _gather_visual_instances(node: Node, out_list: Array[VisualInstance3D]) -> void:
	if node is VisualInstance3D:
		out_list.append(node)
	for child in node.get_children():
		_gather_visual_instances(child, out_list)

## B-12: o'tirgan holatda tananing qaysi qismlari kameraga ko'rinishini belgilaydi.
## Faqat son/tizza/oyoq va tana ko'rinadi; bosh, yuz, soch, ko'z, tish va
## 3-shaxs qo'llari Layer 2 da (shadows-only) qoladi — kamera bosh ichiga
## kirmaydi va birinchi shaxs qo'llari bilan ikkilanmaydi.
func _apply_seated_body_visibility(model: Node) -> void:
	var meshes: Array[VisualInstance3D] = []
	_gather_visual_instances(model, meshes)
	for m in meshes:
		var is_visible : bool = SEATED_VISIBLE_MESHES.has(String(m.name))
		m.visible = true
		m.set_layer_mask_value(1, is_visible)
		m.set_layer_mask_value(2, not is_visible)
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_visible \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _setup_animations() -> void:
	var model = get_node_or_null("GavinModel")
	if not model:
		return
	
	_anim_player = _find_animation_player(model)
	if not _anim_player:
		return
	
	print("AnimationPlayer ulandi! Mavjud animatsiyalar: ", _anim_player.get_animation_list())
	
	# Idle animatsiyasini topish
	var idle_anim : Animation = null
	for anim_name in _anim_player.get_animation_list():
		if "idle" in anim_name.to_lower():
			idle_anim = _anim_player.get_animation(anim_name)
			if idle_anim:
				idle_anim.loop_mode = Animation.LOOP_LINEAR
			break
	
	if idle_anim:
		var lib : AnimationLibrary = null
		if _anim_player.has_animation_library(""):
			lib = _anim_player.get_animation_library("")
		else:
			lib = AnimationLibrary.new()
			_anim_player.add_animation_library("", lib)
		
		# Qadam bosish (walk) va yugurish (run) animatsiyalarini yaratish
		if not lib.has_animation("walk"):
			var walk_anim := _create_step_animation(idle_anim, false)
			lib.add_animation("walk", walk_anim)
			print("Yurish animatsiyasi (walk) muvaffaqiyatli yaratildi va ulandi!")
		
		if not lib.has_animation("run"):
			var run_anim := _create_step_animation(idle_anim, true)
			lib.add_animation("run", run_anim)
			print("Yugurish animatsiyasi (run) muvaffaqiyatli yaratildi va ulandi!")
		
		# Mashina salonida o'tirgan holat animatsiyasi (seated)
		if not lib.has_animation("seated"):
			var seated_anim := _create_seated_animation(idle_anim)
			lib.add_animation("seated", seated_anim)
			print("O'tirgan holat animatsiyasi (seated) muvaffaqiyatli yaratildi va ulandi!")
		
		_play_anim("idle", 1.0)

## ── First-Person Hands tizimi (Ekrandagi qo'llar va interaksiya animatsiyalari) ──
func _setup_fp_hands() -> void:
	var fp_hands = _camera.get_node_or_null("FirstPersonHands")
	if not fp_hands:
		return
	_fp_hands = fp_hands as Node3D

	_fp_anim_player = _find_animation_player(fp_hands)
	if _fp_anim_player:
		print("First-person hands AnimationPlayer ulandi! Animatsiyalar: ", _fp_anim_player.get_animation_list())
		
		# Idle animatsiyasini loop rejimiga sozlash (agar mavjud bo'lsa)
		if _fp_anim_player.has_animation("idle"):
			var idle = _fp_anim_player.get_animation("idle")
			if idle:
				idle.loop_mode = Animation.LOOP_LINEAR
		
		# Interaksiya animatsiyasi tugagach silliq idle ga qaytish
		if not _fp_anim_player.animation_finished.is_connected(_on_fp_animation_finished):
			_fp_anim_player.animation_finished.connect(_on_fp_animation_finished)
		
		# Idle animatsiyasini o'ynamaymiz — qo'llar statik default pozitsiyada turadi.
		# Interaksiya tugagach ham idle o'ynamaydi (statik holat).
		# Bu GLB idle animatsiyasining qo'lni noto'g'ri yuqoriga ko'tarish muammosini hal qiladi.
		_fp_anim_player.stop()
	
	# FP hands default pozitsiyasi: ekranning pastiga joylash
	# Y = -0.30 — qo'llar ekran pastiga tushadi (birinchi shaxs survival horror ko'rinishi)
	# Z = -0.40 — kameradan 40 sm oldinda (tabiiy qo'l masofasi)
	# X = 0.0  — markazda (idle holatda)
	_fp_hands.position = FP_HANDS_RELAX_POS
	_fp_hands.rotation_degrees = FP_HANDS_RELAX_ROT

	# IK uchun skelet suyaklarini topish
	var found := fp_hands.find_children("*", "Skeleton3D", true, false)
	if found.size() > 0:
		_fp_skel = found[0] as Skeleton3D
		_setup_arm_bones()
		# H-1: bind-pozadagi oldinga cho'zilgan qo'llarni tabiiy holatga keltiramiz.
		_apply_relaxed_arm_pose()

	# Qo'l materiallarini yaxshilash (oq/bloky ko'rinishdan qutulamiz)
	_fix_fp_hands_materials(fp_hands)

## IK uchun ikkala qo'l suyak indekslari va uzunliklarini yig'ish.
func _setup_arm_bones() -> void:
	var defs := {
		"L": {"s": "Shoulder_L", "e": "Elbow_L", "w": "Wrist_L", "f": "Fingers_L", "t": ""},
		"R": {"s": "Shoulder_R", "e": "Elbow_R", "w": "Wrist_R", "f": "Fingers_R", "t": "Thumb_R"},
	}
	for side in defs.keys():
		var d : Dictionary = defs[side]
		var s := _fp_skel.find_bone(d.s)
		var e := _fp_skel.find_bone(d.e)
		var w := _fp_skel.find_bone(d.w)
		var f := _fp_skel.find_bone(d.f)
		var t := _fp_skel.find_bone(d.t) if d.t != "" else -1
		if s < 0 or e < 0 or w < 0 or f < 0:
			continue
		_fp_bones[side] = {"s": s, "e": e, "w": w, "f": f, "t": t}
		var len1 := _fp_skel.get_bone_rest(e).origin.length()
		var len2 := _fp_skel.get_bone_rest(w).origin.length()
		var len3 := _fp_skel.get_bone_rest(f).origin.length()
		_fp_arm_lens[side] = Vector3(len1, len2, len3)
	print("[FP IK] Qo'l suyaklari tayyor: ", _fp_bones.keys())


## Birinchi shaxs qo'llarining materiallarini runtime'da yaxshilash.
## Oq/bloky ko'rinishdan qutulamiz — StandardMaterial3D bilan override qilamiz.
func _fix_fp_hands_materials(fp_hands: Node) -> void:
	var mesh_instances: Array[VisualInstance3D] = []
	_gather_visual_instances(fp_hands, mesh_instances)
	
	for vi in mesh_instances:
		if not (vi is MeshInstance3D):
			continue
		var mi := vi as MeshInstance3D
		if mi.mesh == null:
			continue
		
		# Har bir surface uchun material sozlash
		var surf_count = mi.mesh.get_surface_count()
		for surf_idx in range(surf_count):
			var orig_mat = mi.mesh.surface_get_material(surf_idx)
			var mat_name := ""
			if orig_mat != null:
				mat_name = orig_mat.resource_name.to_lower()
			
			# surf 0 = Mat_Sleeve (cloth/yeng), surf 1 = Mat_Skin (teri)
			var is_skin := ("skin" in mat_name) or (surf_idx == 1)
			
			var new_mat := StandardMaterial3D.new()
			new_mat.roughness = 0.8
			new_mat.metallic = 0.0
			new_mat.metallic_specular = 0.1
			
			if is_skin:
				# Tabiiy teri rangi — issiq qo'ng'ir ton
				new_mat.albedo_color = Color(0.72, 0.50, 0.37)
				new_mat.roughness = 0.75
			else:
				# Qoʻng'ir-to'q mato (kurtka yengi) — horror atmosferaga mos
				new_mat.albedo_color = Color(0.13, 0.11, 0.09)
				new_mat.roughness = 0.95
			
			mi.set_surface_override_material(surf_idx, new_mat)
		
		# FP hands kameraga albatta ko'rinsin (Layer 1)
		mi.set_layer_mask_value(1, true)
		mi.set_layer_mask_value(2, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	
	print("[FP HANDS] Materiallar muvaffaqiyatli sozlandi (", mesh_instances.size(), " mesh)")

func _on_fp_animation_finished(anim_name: StringName) -> void:
	# Interaksiya animatsiyasi tugagach — qo'llarni default pozitsiyaga qaytaramiz.
	# Idle animatsiyasini o'ynamaymiz (qo'llar statik holatda turadi).
	if anim_name != "idle":
		_is_interacting = false
		# Qo'llarni default pozitsiyaga silliq qaytarish
		if _fp_hands:
			if _hands_tween and _hands_tween.is_valid():
				_hands_tween.kill()
			_hands_tween = create_tween()
			_hands_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_hands_tween.tween_property(_fp_hands, "position", FP_HANDS_RELAX_POS, 0.3)

## First-person qo'llarni kameraga nisbatan siljitish (o'tirishda — rulga,
## turganda — odatdagi holatga). Animatsiya faqat suyaklarni boshqaradi,
## shuning uchun node transformini xavfsiz tween qilish mumkin.
func _tween_hands_offset(target: Vector3, duration: float) -> void:
	if _fp_hands == null:
		return
	if _hands_tween and _hands_tween.is_valid():
		_hands_tween.kill()
	if duration <= 0.01:
		_fp_hands.position = target
		return
	_hands_tween = create_tween()
	_hands_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hands_tween.tween_property(_fp_hands, "position", target, duration)

# ════════════════════════════════════════════════════════════════════════════
# QO'L IK TIZIMI — rulni ushlash va eshik tutqichiga yetib borish
# ════════════════════════════════════════════════════════════════════════════
# Har bir qo'l uchun ikki suyakli (shoulder → elbow → wrist) IK. Natija
# set_bone_global_pose_override orqali animatsiya ustiga qo'llanadi.
# Barmoqlar grab animatsiyasidagi qiymatlar bilan qisiladi.

func _process(delta: float) -> void:
	_sync_seated_to_vehicle()
	_update_hand_ik(delta)
	_update_hands_locomotion(delta)
	_update_fp_rig_visibility()
	_apply_camera_shake_overlay()

## DRV-1: mashina harakatlanayotganda o'tirgan o'yinchi, kamera, B-12 tana va
## rul IK transformini har kadrda joriy mashina transformiga sinxronlash.
func _sync_seated_to_vehicle() -> void:
	if not _in_vehicle or _drive_vehicle == null or not is_instance_valid(_drive_vehicle):
		return
	if _drive_vehicle.has_method("get_driver_seat_transform"):
		var seat_xf : Transform3D = _drive_vehicle.get_driver_seat_transform()
		global_position = seat_xf.origin
		var target_yaw := seat_xf.basis.get_euler().y
		rotation.y = target_yaw
		_vehicle_forward_yaw = target_yaw
	_drive_xform = _drive_vehicle.global_transform
	_drive_valid = true

## H-2: kamera qo'l rigi (yeng + qo'l) faqat kerak bo'lganda ko'rinadi.
## Turganda/yurganda/yugurganda butun rig yashiriladi — aks holda uzun yeng
## geometriyasi ekranning pastki chap/o'ng burchagiga kirib qoladi.
## Ko'rinadi: mashina ichida (rul IK), eshik tutqichiga uzatish (reach IK) yoki
## interaksiya animatsiyasi paytida.
func _update_fp_rig_visibility() -> void:
	if _fp_hands == null:
		return

	# _is_interacting bayrog'i animatsiya uzilib qolsa "true" bo'lib qotib qolishi
	# mumkin (masalan reach paytida mashinadan chiqilsa). Shuning uchun haqiqiy
	# holatni animatsiya o'ynayotganidan aniqlaymiz va bayroqni ham tuzatamiz.
	var clip_playing : bool = _fp_anim_player != null and _fp_anim_player.is_playing() \
		and String(_fp_anim_player.current_animation) != "idle"
	if _is_interacting and not clip_playing and not _in_vehicle \
		and not (_ik_weight[0] > 0.001 or _ik_weight[1] > 0.001):
		_is_interacting = false

	var ik_busy : bool = _ik_weight[0] > 0.001 or _ik_weight[1] > 0.001 \
		or _ik_reach[0] or _ik_reach[1] or _wheel_hold[0] or _wheel_hold[1]
	var should_show : bool = _in_vehicle or _is_interacting or _camera_transitioning or ik_busy
	if _fp_hands.visible != should_show:
		_fp_hands.visible = should_show

## H-1: yurganda/yugurganda birinchi shaxs qo'llariga yengil tebranish beradi.
## Faqat node pozitsiyasi siljiydi — skelet va IK'ga tegmaydi, shuning uchun
## rul IK'si va interaksiya animatsiyalari buzilmaydi.
var _hands_swing_phase : float = 0.0

func _update_hands_locomotion(delta: float) -> void:
	if _fp_hands == null:
		return
	# Tranzisiya, interaksiya yoki mashina ichida — tebranish qo'llanilmaydi.
	if _camera_transitioning or _is_interacting or _in_vehicle or _controls_locked:
		_hands_swing_phase = 0.0
		return

	var horiz := Vector2(velocity.x, velocity.z).length()
	var is_running : bool = horiz > (walk_speed + run_speed) * 0.5
	var moving : bool = horiz > 0.5

	if not moving:
		_hands_swing_phase = 0.0
		_fp_hands.position = FP_HANDS_RELAX_POS
		return

	# Yurish/yugurish tezligiga mos chastota, yugurishda kuchliroq.
	var freq : float = 7.5 if is_running else 5.0
	var amp : float = 0.030 if is_running else 0.018
	_hands_swing_phase += delta * freq
	var s := sin(_hands_swing_phase)
	_fp_hands.position = FP_HANDS_RELAX_POS + Vector3(0.0, s * amp, -absf(s) * amp * 1.2)
	_fp_hands.rotation_degrees = FP_HANDS_RELAX_ROT + Vector3(s * 1.5, 0.0, 0.0)

## Rulni ushlashni boshlash — ikkala qo'l 9/3 holatiga o'tadi.
func begin_driving(car_xform: Transform3D, vehicle: Node3D = null) -> void:
	_drive_vehicle = vehicle
	_drive_xform = vehicle.global_transform if vehicle != null and is_instance_valid(vehicle) else car_xform
	if vehicle != null and is_instance_valid(vehicle) and vehicle.has_method("get_wheel_ik_targets"):
		_drive_ik_targets = vehicle.get_wheel_ik_targets()
	else:
		_drive_ik_targets.clear()
	_drive_valid = true
	_wheel_hold[0] = true
	_wheel_hold[1] = true
	_ik_reach[0] = false
	_ik_reach[1] = false
	_ik_side[0] = false
	_ik_side[1] = false
	_ik_weight[0] = 0.0
	_ik_weight[1] = 0.0
	_ik_fade[0] = 0.45
	_ik_fade[1] = 0.45
	_grip_target[0] = 1.0
	_grip_target[1] = 1.0
	if _fp_hands:
		_fp_hands.position = DRIVING_HANDS_OFFSET
		_fp_hands.rotation_degrees = DRIVING_HANDS_ROT
	_suspend_fp_anim()
	print("Vehicle: rul boshqaruvi (IK) boshlandi")

## Chap qo'lni ruldan bo'shatish (o'ng qo'l rulda qoladi).
func release_wheel_left(fade: float = 0.3) -> void:
	_wheel_hold[0] = false
	_ik_reach[0] = false
	_ik_side[0] = false
	_grip_target[0] = 0.0
	_ik_fade[0] = fade

## Ikkala qo'lni ham bo'shatish.
func release_driving(fade: float = 0.35) -> void:
	_wheel_hold[0] = false
	_wheel_hold[1] = false
	_ik_reach[0] = false
	_ik_reach[1] = false
	_ik_side[0] = false
	_ik_side[1] = false
	_grip_target[0] = 0.0
	_grip_target[1] = 0.0
	_ik_fade[0] = fade
	_ik_fade[1] = fade
	_drive_valid = false
	_drive_vehicle = null
	_drive_ik_targets.clear()

## Qo'lni dunyodagi nuqtaga uzatish. side: "L" yoki "R".
func reach_hand(side: String, target_w: Vector3, dir_w: Vector3, pole_w: Vector3, fade: float = 0.4) -> void:
	var i := 0 if side == "L" else 1
	_ik_target[i] = target_w
	_ik_dir[i] = dir_w.normalized()
	_ik_pole[i] = pole_w
	_ik_reach[i] = true
	_ik_side[i] = false
	_wheel_hold[i] = false
	_ik_fade[i] = fade
	# Ikkinchi qo'l bo'sh bo'lsa — uni tanaga yaqin pastga tushiramiz
	# (aks holda u eshik/panel ichidan o'tib ketadi).
	var other := 1 if i == 0 else 0
	if not _wheel_hold[other] and not _ik_reach[other]:
		_ik_side[other] = true
		_ik_reach[other] = true
		_ik_fade[other] = fade
	_suspend_fp_anim()

## Qo'lni orqaga qaytarish.
func release_hand(side: String, fade: float = 0.3) -> void:
	var i := 0 if side == "L" else 1
	_ik_reach[i] = false
	_ik_side[i] = false
	_wheel_hold[i] = false
	_grip_target[i] = 0.0
	_ik_fade[i] = fade


## Barmoqlarni qisish/bo'shatish.
func set_hand_grip(side: String, on: bool, fade: float = 0.2) -> void:
	var i := 0 if side == "L" else 1
	_grip_target[i] = 1.0 if on else 0.0
	if fade > 0.0 and _grip_weight[i] < 0.001:
		_suspend_fp_anim()

func _suspend_fp_anim() -> void:
	if _fp_anim_player and not _fp_anim_suspended:
		_fp_anim_player.stop()
		_fp_anim_suspended = true

func _update_hand_ik(delta: float) -> void:
	if _fp_skel == null:
		return
	var any_active := false
	for i in 2:
		var side := "L" if i == 0 else "R"
		var target_w := 0.0
		if _ik_side[i]:
			# Bo'sh qo'lni tananing yonida pastga tushirish (dunyoda kuzatiladi).
			var fwd := -global_transform.basis.z
			var right := global_transform.basis.x
			var lat := -1.0 if i == 0 else 1.0
			_ik_target[i] = global_position + Vector3.UP * 0.72 + fwd * 0.16 + right * lat * 0.30
			_ik_dir[i] = Vector3.DOWN
			_ik_pole[i] = _ik_target[i] + fwd * 0.20 + Vector3.UP * 0.15
			target_w = 1.0
		elif _wheel_hold[i] and _drive_valid:
			var gl : Vector3 = _drive_ik_targets.get("grip_l" if i == 0 else "grip_r", WHEEL_GRIP_L if i == 0 else WHEEL_GRIP_R)
			var gd : Vector3 = _drive_ik_targets.get("dir_l" if i == 0 else "dir_r", WHEEL_DIR_L if i == 0 else WHEEL_DIR_R)
			var gp : Vector3 = _drive_ik_targets.get("pole_l" if i == 0 else "pole_r", WHEEL_POLE_L if i == 0 else WHEEL_POLE_R)
			_ik_target[i] = _drive_xform * gl
			_ik_dir[i] = (_drive_xform.basis * gd).normalized()
			_ik_pole[i] = _drive_xform * gp
			target_w = 1.0
		elif _ik_reach[i]:
			target_w = 1.0

		_ik_weight[i] = move_toward(_ik_weight[i], target_w, delta / maxf(_ik_fade[i], 0.01))
		_grip_weight[i] = move_toward(_grip_weight[i], _grip_target[i], delta / 0.18)

		if _ik_weight[i] > 0.001:
			any_active = true
			_apply_arm_ik(side, _ik_target[i], _ik_dir[i], _ik_pole[i], _ik_weight[i])
		else:
			if _overrides_on and _fp_bones.has(side):
				var b : Dictionary = _fp_bones[side]
				for key in ["s", "e", "w"]:
					_fp_skel.set_bone_global_pose_override(b[key], Transform3D(), 0.0, true)
		_apply_finger_grip(side, _grip_weight[i])

	if not any_active and _overrides_on:
		_overrides_on = false
		_fp_skel.clear_bones_global_pose_override()
		for side in ["L", "R"]:
			_apply_finger_grip(side, 0.0)
		if _fp_anim_suspended and not _in_vehicle:
			_fp_anim_suspended = false
			# Idle animatsiyasini o'ynamaymiz — qo'llar statik default holatga qaytadi

	# H-1: hech qanday IK faol bo'lmasa, qo'llar tabiiy pastga-oshib turadigan
	# holatda saqlanadi (bind-pozadagi oldinga cho'zilish yo'qoladi).
	if not any_active and not _in_vehicle:
		_apply_relaxed_arm_pose()

## H-1: IK faol bo'lmaganda qo'llarni tabiiy pastga-oshib turadigan holatga
## keltiradi. Busiz rig bind-pozasida qoladi va ikkala qo'l oldinga cho'zilgan
## holda ko'rinadi.
func _apply_relaxed_arm_pose() -> void:
	if _fp_skel == null or not _fp_bones.has("L") or not _fp_bones.has("R"):
		return
	var sh_q := Quaternion(Vector3.RIGHT, deg_to_rad(FP_ARM_RELAX_SHOULDER_DEG))
	var el_q := Quaternion(Vector3.RIGHT, deg_to_rad(FP_ARM_RELAX_ELBOW_DEG))
	for side in ["L", "R"]:
		var b : Dictionary = _fp_bones[side]
		_fp_skel.set_bone_pose_rotation(b["s"], sh_q)
		_fp_skel.set_bone_pose_rotation(b["e"], el_q)
	_fp_skel.force_update_all_bone_transforms()

func _apply_arm_ik(side: String, goal_w: Vector3, dir_w: Vector3, pole_w: Vector3, weight: float) -> void:
	if not _fp_bones.has(side):
		return
	var b : Dictionary = _fp_bones[side]
	var lens : Vector3 = _fp_arm_lens[side]
	var gt := _fp_skel.global_transform
	var inv := gt.affine_inverse()
	var inv_b := gt.basis.inverse()
	var goal : Vector3 = inv * goal_w
	var dir : Vector3 = (inv_b * dir_w).normalized()
	var pole : Vector3 = inv * pole_w

	var bs := _fp_skel.get_bone_global_pose_no_override(b.s)
	var be := _fp_skel.get_bone_global_pose_no_override(b.e)
	var bw := _fp_skel.get_bone_global_pose_no_override(b.w)
	var bf := _fp_skel.get_bone_global_pose_no_override(b.f)
	var S := bs.origin
	var E0 := be.origin
	var W0 := bw.origin
	var F0 := bf.origin
	var L1 := lens.x
	var L2 := lens.y
	var L3 := lens.z

	var wrist_goal := goal - dir * L3
	var to := wrist_goal - S
	var total := to.length()
	if total < 0.001:
		return
	var dist := clampf(total, absf(L1 - L2) + 0.02, L1 + L2 - 0.005)
	var dn := to.normalized()
	var a := (L1 * L1 - L2 * L2 + dist * dist) / (2.0 * dist)
	var hh := sqrt(maxf(L1 * L1 - a * a, 0.0))
	var pd := pole - S
	var perp := pd - dn * pd.dot(dn)
	if perp.length() < 0.001:
		perp = dn.cross(Vector3.UP)
	perp = perp.normalized()
	var E := S + dn * a + perp * hh
	var wrist := S + dn * dist

	var q1 := Quaternion((E0 - S).normalized(), (E - S).normalized())
	var s_pose := Transform3D((Basis(q1) * bs.basis).orthonormalized(), S)
	var q2 := Quaternion((W0 - E0).normalized(), (wrist - E).normalized())
	var e_pose := Transform3D((Basis(q2) * be.basis).orthonormalized(), E)
	var q3 := Quaternion((F0 - W0).normalized(), dir)
	var w_pose := Transform3D((Basis(q3) * bw.basis).orthonormalized(), wrist)

	_fp_skel.set_bone_global_pose_override(b.s, s_pose, weight, true)
	_fp_skel.set_bone_global_pose_override(b.e, e_pose, weight, true)
	_fp_skel.set_bone_global_pose_override(b.w, w_pose, weight, true)
	_overrides_on = true

func _apply_finger_grip(side: String, amount: float) -> void:
	if not _fp_bones.has(side):
		return
	var b : Dictionary = _fp_bones[side]
	var q := Quaternion.IDENTITY.slerp(GRIP_FINGERS, clampf(amount, 0.0, 1.0))
	_fp_skel.set_bone_pose_rotation(b.f, q)
	if b.t >= 0:
		var qt := Quaternion.IDENTITY.slerp(GRIP_THUMB, clampf(amount, 0.0, 1.0))
		_fp_skel.set_bone_pose_rotation(b.t, qt)

## ── Public Interaction Methods (Kelajakda istalgan kod orqali chaqirish uchun) ──

## Ob'ektga qo'l uzatish animatsiyasi (reach)
func play_reach_animation() -> void:
	if not _fp_anim_player or not _fp_anim_player.has_animation("reach") or _is_interacting:
		return
	_is_interacting = true
	_fp_anim_player.play("reach", 0.2)
	print("First-person animation: REACH")

## Kichik buyumni (masalan, kalit) ushlab olish animatsiyasi (grab / pickup)
func play_grab_animation() -> void:
	if not _fp_anim_player or not _fp_anim_player.has_animation("grab") or _is_interacting:
		return
	_is_interacting = true
	_fp_anim_player.play("grab", 0.2)
	print("First-person animation: GRAB (Pickup)")

## Eshik tutqichini ushlab pastga bosish va eshikni ochish animatsiyasi (door)
func play_door_animation() -> void:
	if not _fp_anim_player or not _fp_anim_player.has_animation("door") or _is_interacting:
		return
	_is_interacting = true
	_fp_anim_player.play("door", 0.2)
	print("First-person animation: DOOR Interaction")


## INT-1: kontekstli dunyo interaksiyalari uchun mos qo'l animatsiyasini o'ynash
func is_fp_interaction_active() -> bool:
	if _fp_anim_player and _fp_anim_player.is_playing() and String(_fp_anim_player.current_animation) != "idle":
		return true
	return _is_interacting


func play_interaction_animation(anim_name: String) -> bool:
	if anim_name == "" or anim_name == "none":
		return false
	if _in_vehicle or _controls_locked or _is_interacting:
		return false
	if _fp_anim_player == null or not _fp_anim_player.has_animation(anim_name):
		return false
	_fp_anim_suspended = false
	_is_interacting = true
	if _fp_hands:
		_fp_hands.visible = true
	_fp_anim_player.play(anim_name, 0.15)
	return true


func clear_interaction_state() -> void:
	_is_interacting = false
	if not _in_vehicle and _fp_anim_player and _fp_anim_player.is_playing():
		_fp_anim_player.stop()
	_update_fp_rig_visibility()

# ════════════════════════════════════════════════════════════════════════════
# VEHICLE ENTER / EXIT API
# Bu metodlar VehicleInteraction komponenti tomonidan chaqiriladi.
# Player controller almashtirilmaydi — faqat holat va kamera boshqariladi.
# ════════════════════════════════════════════════════════════════════════════

func is_controls_locked() -> bool:
	return _controls_locked

func is_in_vehicle() -> bool:
	return _in_vehicle

## Interaksiya boshlanganda harakatni darhol to'xtatish
func lock_controls_for_interaction() -> void:
	_controls_locked = true
	velocity = Vector3.ZERO

## O'yinchini eshik tutqichiga tabiiy tekislash (silliq burilish va qarash)
func align_to_door(door_pos: Vector3, car_yaw: float, duration: float = 0.35) -> void:
	_controls_locked = true
	velocity = Vector3.ZERO
	
	# Eshik tutqichi yo'nalishiga burilish
	var to_door := (door_pos - global_position)
	to_door.y = 0.0
	var target_yaw := atan2(-to_door.x, -to_door.z) if to_door.length_squared() > 0.01 else car_yaw
	var tween_yaw := rotation.y + wrapf(target_yaw - rotation.y, -PI, PI)
	
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rotation:y", tween_yaw, duration)
	# Tutqichga bir oz pastroqqa qarash (-10 daraja)
	t.tween_property(_camera, "rotation:x", -deg_to_rad(10.0), duration)
	await t.finished

## O'yinchini eshik oldidagi aniq nuqtaga silliq olib borish (tutqichga yetish uchun).
func move_to_stance(stance: Transform3D, duration: float = 0.35) -> void:
	_controls_locked = true
	velocity = Vector3.ZERO
	var target_yaw := stance.basis.get_euler().y
	var tween_yaw := rotation.y + wrapf(target_yaw - rotation.y, -PI, PI)
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "global_position", stance.origin, duration)
	t.tween_property(self, "rotation:y", tween_yaw, duration)
	t.tween_property(_camera, "rotation:x", -deg_to_rad(44.0), duration)
	t.tween_property(_camera, "position:y", _camera_base_position.y - 0.18, duration)
	await t.finished
	_crouch = 0.18
	_update_camera_neck_pivot()

## Kamera qarash burchagini (pitch) kod orqali o'rnatish.
func set_look_pitch(deg: float, duration: float = 0.0) -> void:
	if duration <= 0.01:
		_camera.rotation.x = deg_to_rad(deg)
		_update_camera_neck_pivot()
		return
	var t := create_tween()
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_camera, "rotation:x", deg_to_rad(deg), duration)
	await t.finished
	_update_camera_neck_pivot()

## Kamera qarash burchagini (pitch + yaw) birgalikda kod orqali o'rnatish.
## Avtomobil ichidagi interaksiya (masalan, ichki tutqich) uchun ishlatiladi.
func set_look(pitch_deg: float, yaw_deg: float, duration: float = 0.0) -> void:
	if duration <= 0.01:
		_camera.rotation.x = deg_to_rad(pitch_deg)
		_camera.rotation.y = deg_to_rad(yaw_deg)
		_update_camera_neck_pivot()
		return
	var t := create_tween()
	t.set_parallel(true)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_camera, "rotation:x", deg_to_rad(pitch_deg), duration)
	t.tween_property(_camera, "rotation:y", deg_to_rad(yaw_deg), duration)
	await t.finished
	_update_camera_neck_pivot()



## Mashinaga kirishda qo'l animatsiyasi (eshik tutqichini ushlash)
func play_vehicle_enter_animation() -> void:
	if _fp_anim_player and _fp_anim_player.has_animation("door"):
		_is_interacting = true
		_fp_anim_player.play("door", 0.15)

## Rulni ikkala qo'l bilan ushlash (9 va 3 o'clock, tabiiy grip)
func play_steering_wheel_grip_animation(duration: float = 0.4) -> void:
	if _fp_hands == null:
		return
	
	if _hands_tween and _hands_tween.is_valid():
		_hands_tween.kill()
		
	_hands_tween = create_tween()
	_hands_tween.set_parallel(true)
	_hands_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hands_tween.tween_property(_fp_hands, "position", DRIVING_HANDS_OFFSET, duration)
	_hands_tween.tween_property(_fp_hands, "rotation_degrees", DRIVING_HANDS_ROT, duration)
	
	# Barmoqlarni rul atrofida qisish (grab/grip)
	if _fp_anim_player and _fp_anim_player.has_animation("grab"):
		_is_interacting = true
		_fp_anim_player.play("grab", 0.3)
	print("Vehicle: Rul ikkala qo'l bilan ushlandi")

## Ruldan qo'llarni bo'shatish va silliq orqaga olish
func play_steering_wheel_release_animation(duration: float = 0.35) -> void:
	if _fp_hands == null:
		return
		
	if _hands_tween and _hands_tween.is_valid():
		_hands_tween.kill()
		
	_hands_tween = create_tween()
	_hands_tween.set_parallel(true)
	_hands_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hands_tween.tween_property(_fp_hands, "position", FP_HANDS_RELAX_POS, duration)
	_hands_tween.tween_property(_fp_hands, "rotation_degrees", FP_HANDS_RELAX_ROT, duration)
	
	# Barmoqlarni bo'shatish (idle)
	if _fp_anim_player and _fp_anim_player.has_animation("idle"):
		_fp_anim_player.play("idle", 0.25)
	await _hands_tween.finished
	_is_interacting = false
	print("Vehicle: Rul bo'shatildi")

## Mashinadan chiqishda qo'l animatsiyasi (eshik ichki tutqichiga uzatish)
func play_vehicle_exit_animation() -> void:
	if _fp_anim_player and _fp_anim_player.has_animation("reach"):
		_is_interacting = true
		_fp_anim_player.play("reach", 0.15)

## Haydovchi o'rindig'iga silliq o'tish (kamera + player transform)
## Bir fazali: player allaqachon eshik oldida turibdi (move_to_stance tomonidan),
## shuning uchun to'g'ridan-to'g'ri o'rindiqqa sirpanadi va kamera pasayadi.
## seat_transform — player ildizi uchun transform, eye_height — kamera balandligi (player ildizidan)
## eye_forward — kamera o'rindiq markazidan oldinga siljishi (orqa suyanchiqdan chiqish uchun, metr)
func enter_vehicle(seat_transform: Transform3D, eye_height: float, duration: float = 1.1, eye_forward: float = 0.0) -> void:
	if _controls_locked and _in_vehicle:
		return

	_controls_locked = true
	_camera_transitioning = true
	velocity = Vector3.ZERO
	_crouch = 0.0

	# Salon ichida kapsulani o'chirish — mashina kolliziyasi player'ni itarib yubormasin
	_collision.disabled = true

	var target_yaw := seat_transform.basis.get_euler().y
	_vehicle_forward_yaw = target_yaw
	# O'tirganda kamera joyi: balandlik + oldinga siljish (-Z = oldinga)
	var seated_cam_pos := Vector3(0.0, eye_height, -eye_forward)
	# Eng qisqa burilish yo'li bo'ylab aylanish
	var tween_yaw := rotation.y + wrapf(target_yaw - rotation.y, -PI, PI)

	# Yagona faza: player joriy joydan o'rindiqqa silliq siljiydi.
	# Kamera asta-sekin o'tirgan joyga tushadi (o'tirish effekti).
	var t1 := create_tween()
	t1.set_parallel(true)
	t1.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t1.tween_property(self, "global_position", seat_transform.origin, duration)
	t1.tween_property(self, "rotation:y", tween_yaw, duration * 0.6)
	t1.tween_property(_camera, "position", seated_cam_pos, duration)
	t1.tween_property(_camera, "rotation:x", 0.0, duration * 0.4)
	t1.tween_property(_camera, "rotation:z", 0.0, duration * 0.4)
	# Qo'llar ham salon holatiga (rul oldiga) silliq o'tadi
	if _fp_hands:
		t1.tween_property(_fp_hands, "position", DRIVING_HANDS_OFFSET, duration * 0.9)
		t1.tween_property(_fp_hands, "rotation_degrees", DRIVING_HANDS_ROT, duration * 0.9)
	await t1.finished

	# Aniq yakuniy holat (tween yaxlitlash xatolarisiz)
	global_position = seat_transform.origin
	rotation.y = target_yaw
	_camera_base_position = seated_cam_pos
	_camera_neck_offset = Vector3.ZERO
	_camera_shake_offset = Vector3.ZERO
	_camera_shake_roll = 0.0
	_camera.position = _camera_base_position
	_camera.rotation = Vector3.ZERO

	# Tana va oyoqlar o'tirgan holatga (seated pose) o'tadi:
	# Pastga qaraganda tizzalar va boldir tabiiy o'tirgan ko'rinadi!
	_play_anim("seated", 1.0)

	# B-12: o'tirgan holatda pastki tana (son, tizza, oyoq) va tana ko'rinadi,
	# lekin bosh/yuz/soch/ko'z/tish va 3-shaxs qo'llari kameraga ko'rinmaydi.
	if _gavin:
		_gavin.position.y = SEATED_GAVIN_Y
		_apply_seated_body_visibility(_gavin)

	_in_vehicle = true
	_camera_transitioning = false
	print("Vehicle: o'rindiqqa o'tildi, seated holati faollashdi")


## PROLOGUE-1: o'yin boshlanganda tashqi kirish animatsiyasisiz darhol haydovchi
## o'rindig'ida o'tirgan holatga keltirish (B-1, B-12, H-2 va rul IK saqlanadi).
func enter_vehicle_immediate(seat_transform: Transform3D, eye_height: float, eye_forward: float = 0.0, vehicle: Node3D = null) -> void:
	_controls_locked = true
	_camera_transitioning = false
	_is_interacting = false
	external_interaction_locked = true
	velocity = Vector3.ZERO
	_crouch = 0.0
	if _collision:
		_collision.disabled = true

	var target_yaw := seat_transform.basis.get_euler().y
	_vehicle_forward_yaw = target_yaw
	global_position = seat_transform.origin
	rotation.y = target_yaw

	_camera_base_position = Vector3(0.0, eye_height, -eye_forward)
	if _camera:
		_camera.position = _camera_base_position
		_camera.rotation = Vector3.ZERO
		_update_camera_neck_pivot()

	if _anim_player and _anim_player.has_animation("seated"):
		_anim_player.play("seated", 0.0)
		_current_anim = "seated"
		_anim_player.speed_scale = 1.0
		_anim_player.advance(0.0)
	else:
		_play_anim("seated", 1.0)

	if _gavin:
		_gavin.position.y = SEATED_GAVIN_Y
		_apply_seated_body_visibility(_gavin)

	_in_vehicle = true
	begin_driving(vehicle.global_transform if vehicle != null and is_instance_valid(vehicle) else seat_transform, vehicle)
	_ik_weight[0] = 1.0
	_ik_weight[1] = 1.0
	_grip_weight[0] = 1.0
	_grip_weight[1] = 1.0
	_sync_seated_to_vehicle()
	_update_fp_rig_visibility()
	_update_hand_ik(0.016)
	print("Vehicle (Prologue): darhol o'rindiqqa o'rnatildi")


## Haydovchi eshigidan tashqariga silliq chiqish
## Ikki fazali: avval yon tomonga sirpanish, keyin oyoqqa turish.
func exit_vehicle(exit_position: Vector3, exit_yaw: float, duration: float = 0.9) -> void:
	if not _in_vehicle:
		return

	_in_vehicle = false
	_camera_transitioning = true
	_camera_neck_offset = Vector3.ZERO
	_camera_shake_offset = Vector3.ZERO
	_camera_shake_roll = 0.0
	if _camera:
		_camera.rotation.z = 0.0
	velocity = Vector3.ZERO
	_crouch = 0.0

	# Rulni va qolgan IK holatlarini bo'shatish
	release_driving(0.4)

	# Tana tik turgan holatga (idle) qaytadi
	_play_anim("idle", 1.0)
	if _gavin:
		_gavin.position.y = _gavin_default_y
		# Chiqayotganda barcha meshlarni qaytaramiz (_setup_first_person_mesh holatiga)
		# Oyoqlar Layer 1 (ko'rinadi), boshqalar Layer 2 (soyada)
		_setup_first_person_mesh(_gavin)

	var tween_yaw := rotation.y + wrapf(exit_yaw - rotation.y, -PI, PI)

	# Faza 1: eshikdan yon tomonga sirpanish (kamera o'tirgan balandlikda qoladi)
	var t1 := create_tween()
	t1.set_parallel(true)
	t1.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t1.tween_property(self, "global_position", exit_position, duration * 0.62)
	t1.tween_property(self, "rotation:y", tween_yaw, duration * 0.62)
	t1.tween_property(_camera, "rotation", Vector3.ZERO, duration * 0.35)
	# Qo'llar ruldan odatdagi pastki holatga qaytadi
	_tween_hands_offset(FP_HANDS_RELAX_POS, duration * 0.62)
	if _fp_hands:
		t1.tween_property(_fp_hands, "rotation_degrees", FP_HANDS_RELAX_ROT, duration * 0.62)
	await t1.finished

	# Faza 2: tashqarida oyoqqa turish (kamera 1.65 m balandlikka qaytadi)
	var t2 := create_tween()
	t2.set_parallel(true)
	t2.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t2.tween_property(_camera, "position", Vector3(0.0, 1.65, 0.0), duration * 0.38)
	await t2.finished

	global_position = exit_position
	rotation.y = exit_yaw
	_camera_base_position = Vector3(0.0, 1.65, 0.0)
	_camera.position = _camera_base_position
	_camera.rotation = Vector3.ZERO
	if _fp_hands:
		_fp_hands.position = FP_HANDS_DEFAULT_POS
		_fp_hands.rotation_degrees = FP_HANDS_DEFAULT_ROT

	# Tashqarida kolliziyani qaytarish va harakatni yoqish
	_collision.disabled = false
	_controls_locked = false
	_camera_transitioning = false
	velocity = Vector3.ZERO
	# H-2: chiqqandan keyin interaksiya holatini tozalaymiz — aks holda uzilib
	# qolgan animatsiya bayrog'i qo'l rigini ko'rinadigan holatda qoldiradi.
	_is_interacting = false
	print("Vehicle: mashinadan chiqildi, idle holatiga qaytildi")

## ── Mashina salonida o'tirgan holat (seated) animatsiyasini yaratish
## Tizzalar bukiladi, sonlar oldinga chiqadi, pastga qaraganda oyoqlar tabiiy o'tirgan ko'rinadi
func _create_seated_animation(idle_anim: Animation) -> Animation:
	var anim := Animation.new()
	anim.length = 2.0
	anim.loop_mode = Animation.LOOP_LINEAR
	
	var T := anim.length
	var times := [0.0, T * 0.5, T]
	
	# Burchaklar (darajalarda, mahalliy X o'qi bo'yicha)
	# Sonlar oldinga ~80°, tizzalar ~25° orqaga, oyoq kaftlari ~10° yuqoriga
	var thigh_deg := 80.0
	var shin_deg  := -25.0
	var foot_deg  := -10.0
	
	for t in range(idle_anim.get_track_count()):
		var path := idle_anim.track_get_path(t)
		var type := idle_anim.track_get_type(t)
		var path_str := str(path).to_lower()
		
		var new_t := anim.add_track(type)
		anim.track_set_path(new_t, path)
		anim.track_set_interpolation_type(new_t, Animation.INTERPOLATION_LINEAR)
		
		var base_val = idle_anim.track_get_key_value(t, 0)
		
		if type == Animation.TYPE_ROTATION_3D and base_val is Quaternion:
			var base_q : Quaternion = base_val
			var angle : float = 0.0
			var has_override : bool = false
			
			if "upleg" in path_str:
				angle = thigh_deg
				has_override = true
			elif "leg" in path_str and not "upleg" in path_str:
				angle = shin_deg
				has_override = true
			elif "foot" in path_str:
				angle = foot_deg
				has_override = true
			
			if has_override:
				for k in range(times.size()):
					var breathe := 0.6 if k == 1 else 0.0
					var delta_q := Quaternion(Vector3.RIGHT, deg_to_rad(angle + breathe))
					var final_q := (base_q * delta_q).normalized()
					anim.track_insert_key(new_t, times[k], final_q)
			else:
				# Tana va boshqarilmaydigan qismlar
				for k in range(times.size()):
					anim.track_insert_key(new_t, times[k], base_q)
					
		elif type == Animation.TYPE_POSITION_3D and base_val is Vector3:
			var base_pos : Vector3 = base_val
			if "hips" in path_str:
				# Chanoq balandligi GavinModel.position.y orqali boshqariladi —
				# animatsiyada qo'shimcha siljish qilmaymiz.
				for k in range(times.size()):
					anim.track_insert_key(new_t, times[k], base_pos)
			else:
				for k in range(times.size()):
					anim.track_insert_key(new_t, times[k], base_pos)
		else:
			for k in range(times.size()):
				anim.track_insert_key(new_t, times[k], base_val)
				
	return anim

## ── Inson skeletiga tabiiy qadam tashlash (o'ng oyoq, chap oyoq) animatsiyasini yaratish
func _create_step_animation(idle_anim: Animation, is_run: bool) -> Animation:
	var anim := Animation.new()
	anim.length = 0.65 if is_run else 1.0
	anim.loop_mode = Animation.LOOP_LINEAR
	
	var T := anim.length
	var times := [0.0, T * 0.25, T * 0.5, T * 0.75, T]
	
	# Burchaklar (darajalarda, mahalliy X o'qi bo'yicha)
	# O'ng va chap oyoq bir-biriga qarama-qarshi fazada qadam bosadi
	var l_thigh_deg : Array[float]
	var l_shin_deg  : Array[float]
	var l_foot_deg  : Array[float]
	var r_thigh_deg : Array[float]
	var r_shin_deg  : Array[float]
	var r_foot_deg  : Array[float]
	var l_arm_deg   : Array[float]
	var r_arm_deg   : Array[float]
	
	if is_run:
		# Yugurish: kattaroq qadam, tizzani balandroq ko'tarish, tezroq qo'l harakati
		l_thigh_deg = [ 38.0,  10.0, -30.0,  15.0,  38.0]
		l_shin_deg  = [-10.0, -15.0, -15.0, -75.0, -10.0]
		l_foot_deg  = [ 18.0,   0.0, -25.0,   0.0,  18.0]
		
		r_thigh_deg = [-30.0,  15.0,  38.0,  10.0, -30.0]
		r_shin_deg  = [-15.0, -75.0, -10.0, -15.0, -15.0]
		r_foot_deg  = [-25.0,   0.0,  18.0,   0.0, -25.0]
		
		l_arm_deg   = [-30.0,   0.0,  35.0,   0.0, -30.0]
		r_arm_deg   = [ 35.0,   0.0, -30.0,   0.0,  35.0]
	else:
		# Yurish: tabiiy inson qadami
		l_thigh_deg = [ 26.0,   0.0, -20.0,  12.0,  26.0]
		l_shin_deg  = [ -5.0,   0.0, -10.0, -45.0,  -5.0]
		l_foot_deg  = [ 12.0,   0.0, -15.0,   2.0,  12.0]
		
		r_thigh_deg = [-20.0,  12.0,  26.0,   0.0, -20.0]
		r_shin_deg  = [-10.0, -45.0,  -5.0,   0.0, -10.0]
		r_foot_deg  = [-15.0,   2.0,  12.0,   0.0, -15.0]
		
		l_arm_deg   = [-18.0,   0.0,  20.0,   0.0, -18.0]
		r_arm_deg   = [ 20.0,   0.0, -18.0,   0.0,  20.0]
	
	for t in range(idle_anim.get_track_count()):
		var path := idle_anim.track_get_path(t)
		var type := idle_anim.track_get_type(t)
		var path_str := str(path).to_lower()
		
		var new_t := anim.add_track(type)
		anim.track_set_path(new_t, path)
		anim.track_set_interpolation_type(new_t, Animation.INTERPOLATION_LINEAR)
		
		var base_val = idle_anim.track_get_key_value(t, 0)
		
		if type == Animation.TYPE_ROTATION_3D and base_val is Quaternion:
			var base_q : Quaternion = base_val
			var angles : Array[float] = []
			
			if "leftupleg" in path_str:
				angles = l_thigh_deg
			elif "leftleg" in path_str and not "leftupleg" in path_str:
				angles = l_shin_deg
			elif "leftfoot" in path_str:
				angles = l_foot_deg
			elif "rightupleg" in path_str:
				angles = r_thigh_deg
			elif "rightleg" in path_str and not "rightupleg" in path_str:
				angles = r_shin_deg
			elif "rightfoot" in path_str:
				angles = r_foot_deg
			elif "leftarm" in path_str and not "fore" in path_str:
				angles = l_arm_deg
			elif "rightarm" in path_str and not "fore" in path_str:
				angles = r_arm_deg
			
			if angles.size() == 5:
				for k in range(5):
					var delta_q := Quaternion(Vector3.RIGHT, deg_to_rad(angles[k]))
					var final_q := (base_q * delta_q).normalized()
					anim.track_insert_key(new_t, times[k], final_q)
			else:
				# Tana, bo'yin, barmoqlar tinch holatini saqlaydi
				anim.track_insert_key(new_t, 0.0, base_q)
				anim.track_insert_key(new_t, T, base_q)
				
		elif type == Animation.TYPE_POSITION_3D and base_val is Vector3:
			var base_pos : Vector3 = base_val
			if "hips" in path_str:
				var bob_amount := 3.0 if is_run else 1.8
				for k in range(5):
					var pos_k := base_pos
					if k == 0 or k == 2 or k == 4:
						pos_k.y -= bob_amount
					else:
						pos_k.y += bob_amount * 0.7
					anim.track_insert_key(new_t, times[k], pos_k)
			else:
				anim.track_insert_key(new_t, 0.0, base_pos)
				anim.track_insert_key(new_t, T, base_pos)
		else:
			anim.track_insert_key(new_t, 0.0, base_val)
			anim.track_insert_key(new_t, T, base_val)
	
	return anim

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found = _find_animation_player(child)
		if found:
			return found
	return null

func _play_anim(anim_name: String, speed: float = 1.0) -> void:
	if _anim_player and _anim_player.has_animation(anim_name):
		if _current_anim != anim_name:
			# Silliq o'tish (cross-fade blend): 0.25s
			_anim_player.play(anim_name, 0.25)
			_current_anim = anim_name
		_anim_player.speed_scale = speed

func _unhandled_input(event: InputEvent) -> void:
	# Sichqoncha bosilganda kursorni ushlash (agar bo'shatilgan bo'lsa)
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# First-person mouse look
	if event is InputEventMouseMotion:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and not _camera_transitioning \
			and (not _controls_locked or _in_vehicle):
			if _in_vehicle:
				# Salonda o'tirganda: tana o'rindiqda qo'zg'almas turadi, faqat bosh (kamera) buriladi.
				# Gorizontal chegara: mashina yo'nalishiga nisbatan maksimal 90° chapga, 90° o'ngga (umumiy 180°).
				var new_yaw : float = _camera.rotation.y - event.relative.x * mouse_sensitivity
				_camera.rotation.y = clampf(new_yaw, -SEATED_YAW_LIMIT, SEATED_YAW_LIMIT)
			else:
				rotate_y(-event.relative.x * mouse_sensitivity)
			
			_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * mouse_sensitivity, PITCH_MIN, PITCH_MAX)
			_update_camera_neck_pivot()

	# ESC: toggle mouse capture
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE)):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Interaksiya animatsiyalarini test qilish (E = Grab/Pickup, F = Door, R = Reach)
	# E ni mashina interaksiyasi egallab olgan bo'lsa — grab ishga tushmaydi
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or event.physical_keycode == KEY_E:
			if not external_interaction_locked and get_node_or_null("InteractionManager") == null:
				play_grab_animation()
		elif event.keycode == KEY_F or event.physical_keycode == KEY_F:
			play_door_animation()
		elif event.keycode == KEY_R or event.physical_keycode == KEY_R:
			play_reach_animation()

func _update_camera_neck_pivot() -> void:
	if _camera.rotation.x < 0.0:
		# Pastga (oyoqlarga) qaraganda inson bo'yni tabiiy ravishda bir oz oldinga va pastga egiladi:
		var down_ratio : float = clampf(-_camera.rotation.x / abs(PITCH_MIN), 0.0, 1.0)
		# Kamera 12 sm oldinga (-Z) va 4 sm pastga (-Y) siljib, faqat oyoqlar va etiklarni ko'rsatadi:
		# MUHIM: siqib tashlash faqat pastga qaralganida ishlaydi, yuqoriga emas!
		_camera_neck_offset = Vector3(0.0, -_crouch - 0.04 * down_ratio, -0.12 * down_ratio)
	else:
		# To'g'riga yoki tepaga qaraganda asl nuqtada turadi:
		# Qo'shimcha tekshiruv: pitch yuqori limitga yaqinlashsa, kamera biroz orqaga chekinadi
		var up_ratio : float = clampf(_camera.rotation.x / PITCH_MAX, 0.0, 1.0)
		_camera_neck_offset = Vector3(0.0, -_crouch - 0.03 * up_ratio, 0.08 * up_ratio)
	_apply_camera_shake_overlay()


## CRASH-1: kamera titrashi (B-1 / bo'yin offsetini buzmasdan qisqa ta'sir)
func set_camera_shake(offset: Vector3, roll_rad: float = 0.0) -> void:
	_camera_shake_offset = offset
	_camera_shake_roll = roll_rad
	_apply_camera_shake_overlay()


func clear_camera_shake() -> void:
	_camera_shake_offset = Vector3.ZERO
	_camera_shake_roll = 0.0
	if _camera:
		_camera.rotation.z = 0.0
	_update_camera_neck_pivot()


func _apply_camera_shake_overlay() -> void:
	if _camera == null or _camera_transitioning:
		return
	if _in_vehicle or _camera_shake_offset != Vector3.ZERO or _camera_shake_roll != 0.0:
		_camera.position = _camera_base_position + _camera_neck_offset + _camera_shake_offset
		_camera.rotation.z = _camera_shake_roll

func _physics_process(delta: float) -> void:
	# ── 0. Boshqaruv bloklangan (mashinaga kirish/chiqish yoki o'tirish) ─────
	# Tween pozitsiyani o'zi boshqaradi, piyoda fizika aralashmasligi kerak.
	if _controls_locked:
		_sync_seated_to_vehicle()
		velocity = Vector3.ZERO
		return

	# ── 0b. Fall Safety (pastga tushib ketsa, avtomatik yo'lga qaytarish) ────
	if global_position.y < -5.0:
		global_position = Vector3(0.0, 0.5, 0.0)
		velocity = Vector3.ZERO
		return

	# ── 1. Gravity & Grounding ──────────────────────────────────────────────
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		if velocity.y < 0.0:
			velocity.y = 0.0

	# ── 2. Jump ─────────────────────────────────────────────────────────────
	var is_jumping : bool = Input.is_action_just_pressed("jump") or Input.is_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_SPACE)
	if is_jumping and is_on_floor():
		velocity.y = jump_velocity

	# ── 3. Read Input (Actions + Direct Key Fallbacks) ──────────────────────
	var side_input : float = 0.0
	var forward_input : float = 0.0

	# Standard input actions
	side_input += Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	forward_input += Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")

	# Direct key fallbacks (guarantees movement works on any keyboard layout)
	if Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		side_input += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		side_input -= 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		forward_input += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		forward_input -= 1.0

	side_input = clampf(side_input, -1.0, 1.0)
	forward_input = clampf(forward_input, -1.0, 1.0)

	# ── 4. Movement Relative to Camera Horizontal Direction ────────────────
	var cam_forward := -_camera.global_transform.basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()

	var cam_right := _camera.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()

	var move_dir := (cam_forward * forward_input + cam_right * side_input)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	# ── 5. Speed & Smooth Acceleration / Deceleration ───────────────────────
	var is_running : bool = Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT)
	var target_speed : float = run_speed if is_running else walk_speed

	var target_vel_x : float = move_dir.x * target_speed
	var target_vel_z : float = move_dir.z * target_speed

	var accel : float = acceleration if move_dir.length_squared() > 0.001 else deceleration
	if not is_on_floor():
		accel = air_control_accel

	velocity.x = move_toward(velocity.x, target_vel_x, accel * delta)
	velocity.z = move_toward(velocity.z, target_vel_z, accel * delta)

	# ── 6. Physics Step ─────────────────────────────────────────────────────
	move_and_slide()

	# ── 7. Animation State Updates (Qadam tashlash va oyoqlar harakati) ──────
	_update_animation_state(move_dir.length_squared() > 0.001, is_running)

func _update_animation_state(is_moving: bool, is_sprinting: bool) -> void:
	if not _anim_player:
		return
	
	var horiz_vel := Vector2(velocity.x, velocity.z)
	var speed := horiz_vel.length()
	
	if is_moving and speed > 0.2:
		var cam_fwd := -_camera.global_transform.basis.z
		cam_fwd.y = 0.0
		cam_fwd = cam_fwd.normalized()
		
		var move_dir_norm := Vector3(velocity.x, 0.0, velocity.z).normalized()
		var forward_dot := move_dir_norm.dot(cam_fwd)
		var dir_sign : float = 1.0 if forward_dot >= -0.2 else -1.0
		
		if is_sprinting and _anim_player.has_animation("run"):
			var run_scale := clampf((speed / run_speed) * 1.2, 0.6, 2.5) * dir_sign
			_play_anim("run", run_scale)
		elif _anim_player.has_animation("walk"):
			var walk_scale := clampf((speed / walk_speed) * 1.1, 0.5, 2.0) * dir_sign
			_play_anim("walk", walk_scale)
		else:
			_play_anim("idle", 1.0)
	else:
		# To'xtab turganda (Idle nafas olish)
		_play_anim("idle", 1.0)
