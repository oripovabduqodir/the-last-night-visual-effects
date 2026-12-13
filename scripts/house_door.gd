## house_door.gd
## THE LAST NIGHT — Stage 4 HOUSE-3A: Interactive Hinged House Door
##
## Integrates cleanly with `Interactable` + `InteractionManager` (no duplicate E handler).
## Handles both sides of every hinged door, synchronized hand-door animation, solid
## closed-door blocking, safe sweep obstruction detection, and anti-crush reversal.

class_name HouseDoor
extends Node3D

const InteractableClass := preload("res://scripts/interactable.gd")

signal door_state_changed(door_id: String, is_open: bool)
signal door_obstructed(door_id: String, blocker: Node)

@export_group("Door Configuration")
@export var door_id             : String = ""
@export var closed_yaw_deg      : float  = 0.0
@export var open_yaw_deg        : float  = -85.0
@export var starts_open         : bool   = false
@export var swing_duration      : float  = 0.55
@export var interaction_distance: float  = 2.4
@export var contact_delay       : float  = 0.28
@export var prompt_open_text    : String = "Eshikni ochish"
@export var prompt_close_text   : String = "Eshikni yopish"

# Probe box safely inset inside `door_leaf_wood.res` ([0..1.032] x [0..2.279])
# so architectural jambs, header, and floor threshold never trigger false hits.
const LEAF_COL_SIZE   := Vector3(1.01, 2.26, 0.09)
const LEAF_COL_CENTER := Vector3(0.516, 1.14, 0.0)
const SWEEP_PROBE_SIZE   := Vector3(0.84, 1.85, 0.14)
const SWEEP_PROBE_CENTER := Vector3(0.55, 1.14, 0.0)

var is_open : bool = false

var _leaf_body      : StaticBody3D = null
var _interactable   : Area3D = null
var _probe_box      : BoxShape3D = null

var _is_moving       : bool = false
var _moving_to_open  : bool = false
var _move_from_deg   : float = 0.0
var _move_to_deg     : float = 0.0
var _move_elapsed    : float = 0.0
var _move_total_dur  : float = 0.55
var _current_yaw_deg : float = 0.0


func _ready() -> void:
	if door_id == "":
		door_id = name
	_probe_box = BoxShape3D.new()
	_probe_box.size = SWEEP_PROBE_SIZE

	_ensure_door_rig()
	_apply_initial_state()
	set_physics_process(false)


func _ensure_door_rig() -> void:
	_leaf_body = get_node_or_null("DoorLeafBody") as StaticBody3D
	if _leaf_body == null:
		_leaf_body = StaticBody3D.new()
		_leaf_body.name = "DoorLeafBody"
		_leaf_body.collision_layer = 1
		_leaf_body.collision_mask = 0
		add_child(_leaf_body)

	var col := _leaf_body.get_node_or_null("DoorLeafCollider") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "DoorLeafCollider"
		var box := BoxShape3D.new()
		box.size = LEAF_COL_SIZE
		col.shape = box
		col.position = LEAF_COL_CENTER
		_leaf_body.add_child(col)

	_interactable = _leaf_body.get_node_or_null("DoorInteractable") as Area3D
	if _interactable == null:
		_interactable = InteractableClass.new() as Area3D
		_interactable.name = "DoorInteractable"
		_leaf_body.add_child(_interactable)

	_interactable.set("interact_id", door_id)
	_interactable.set("key_hint", "E")
	_interactable.set("max_distance", interaction_distance)
	_interactable.set("animation_type", "door")
	_interactable.set("contact_delay", contact_delay)
	_interactable.set("one_shot", false)
	_interactable.set("consume_on_interact", false)
	_interactable.collision_layer = 1
	_interactable.collision_mask = 0

	var area_col := _interactable.get_node_or_null("DoorInteractCollider") as CollisionShape3D
	if area_col == null:
		area_col = CollisionShape3D.new()
		area_col.name = "DoorInteractCollider"
		var abox := BoxShape3D.new()
		abox.size = Vector3(1.04, 2.26, 0.16)
		area_col.shape = abox
		area_col.position = LEAF_COL_CENTER
		_interactable.add_child(area_col)

	if not _interactable.interacted.is_connected(_on_interacted):
		_interactable.interacted.connect(_on_interacted)


func _apply_initial_state() -> void:
	is_open = starts_open
	_is_moving = false
	_current_yaw_deg = open_yaw_deg if is_open else closed_yaw_deg
	rotation_degrees.y = _current_yaw_deg
	_sync_prompt()
	if _interactable and _interactable.has_method("set_interact_enabled"):
		_interactable.set_interact_enabled(true)


func _on_interacted(actor: Node) -> void:
	toggle_door(actor)


func toggle_door(_actor: Node = null) -> bool:
	return set_door_open(not is_open, false)


func set_door_open(target_open: bool, immediate: bool = false) -> bool:
	if _is_moving:
		return false
	if is_open == target_open and not immediate:
		return false

	var target_deg := open_yaw_deg if target_open else closed_yaw_deg
	if immediate:
		is_open = target_open
		_current_yaw_deg = target_deg
		rotation_degrees.y = _current_yaw_deg
		_sync_prompt()
		door_state_changed.emit(door_id, is_open)
		return true

	# Sweep check before starting swing so an obstructed doorway refuses safely
	# without crushing the player or phasing into obstacles.
	var blocker := _find_sweep_obstruction(_current_yaw_deg, target_deg, 8)
	if blocker != null:
		door_obstructed.emit(door_id, blocker)
		return false

	_is_moving = true
	_moving_to_open = target_open
	_move_from_deg = _current_yaw_deg
	_move_to_deg = target_deg
	_move_elapsed = 0.0
	_move_total_dur = maxf(0.10, swing_duration)
	if _interactable and _interactable.has_method("set_interact_enabled"):
		_interactable.set_interact_enabled(false)
	set_physics_process(true)
	return true


func _physics_process(delta: float) -> void:
	if not _is_moving:
		set_physics_process(false)
		return

	_move_elapsed += delta
	var t := clampf(_move_elapsed / _move_total_dur, 0.0, 1.0)
	# Smoothstep easing (natural door hinge inertia)
	var eased := t * t * (3.0 - 2.0 * t)
	var next_deg := lerpf(_move_from_deg, _move_to_deg, eased)

	var blocker := _find_obstruction_at_yaw(next_deg)
	if blocker != null:
		# Safety reaction mid-swing: if closing and player entered the doorway,
		# reverse back open so closing can never trap, crush, or push through walls.
		if not _moving_to_open and blocker is CharacterBody3D:
			_move_from_deg = _current_yaw_deg
			_move_to_deg = open_yaw_deg
			_moving_to_open = true
			_move_elapsed = 0.0
			_move_total_dur = maxf(0.20, swing_duration * 0.65)
			door_obstructed.emit(door_id, blocker)
			return

		# Otherwise stop immediately before penetrating the blocking obstacle.
		_is_moving = false
		set_physics_process(false)
		is_open = absf(_current_yaw_deg - open_yaw_deg) < absf(_current_yaw_deg - closed_yaw_deg)
		_sync_prompt()
		if _interactable and _interactable.has_method("set_interact_enabled"):
			_interactable.set_interact_enabled(true)
		door_obstructed.emit(door_id, blocker)
		return

	_current_yaw_deg = next_deg
	rotation_degrees.y = _current_yaw_deg

	if t >= 1.0:
		_is_moving = false
		set_physics_process(false)
		_current_yaw_deg = _move_to_deg
		rotation_degrees.y = _current_yaw_deg
		is_open = _moving_to_open
		_sync_prompt()
		if _interactable and _interactable.has_method("set_interact_enabled"):
			_interactable.set_interact_enabled(true)
		door_state_changed.emit(door_id, is_open)


func _find_sweep_obstruction(from_deg: float, to_deg: float, steps: int) -> Node:
	if not is_inside_tree() or get_world_3d() == null:
		return null
	for i in range(1, steps + 1):
		var frac := float(i) / float(steps)
		var yaw_deg := lerpf(from_deg, to_deg, frac)
		var hit := _find_obstruction_at_yaw(yaw_deg)
		if hit != null:
			return hit
	return null


func _find_obstruction_at_yaw(test_yaw_deg: float) -> Node:
	if not is_inside_tree() or get_world_3d() == null or _probe_box == null:
		return null
	var space : PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var parent_xf : Transform3D = (get_parent() as Node3D).global_transform if (get_parent() is Node3D) else Transform3D.IDENTITY
	var door_local_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(test_yaw_deg)), position)
	var query_xf := parent_xf * door_local_xf * Transform3D(Basis.IDENTITY, SWEEP_PROBE_CENTER)

	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _probe_box
	params.transform = query_xf
	params.collision_mask = 1
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var exclude : Array[RID] = []
	if _leaf_body != null:
		exclude.append(_leaf_body.get_rid())
	if _interactable != null:
		exclude.append(_interactable.get_rid())
	params.exclude = exclude

	var hits : Array[Dictionary] = space.intersect_shape(params, 8)
	for h in hits:
		var collider : Variant = h.get("collider", null)
		if collider is Node:
			return collider as Node
	return null


func _sync_prompt() -> void:
	if _interactable == null:
		return
	_interactable.set("prompt_text", prompt_close_text if is_open else prompt_open_text)


# ── Query / Test API ────────────────────────────────────────────────────────
func is_door_open() -> bool:
	return is_open

func is_moving() -> bool:
	return _is_moving

func get_interactable() -> Area3D:
	return _interactable

func get_current_yaw_deg() -> float:
	return _current_yaw_deg
