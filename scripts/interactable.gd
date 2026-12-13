## interactable.gd
## THE LAST NIGHT — Stage 5 INT-1
## Dunyodagi interaktiv obyektlar (kalit, sug'urta, eslatma, eshik, tugma, tekshirish)
## uchun umumiy qayta foydalaniladigan komponent.

class_name Interactable
extends Area3D

signal focused(actor: Node)
signal unfocused(actor: Node)
signal interacted(actor: Node)

@export_group("Interaction Settings")
@export var enabled             : bool   = true
@export var interact_id         : String = ""
@export var key_hint            : String = "E"
@export var prompt_text         : String = "Examine"
@export var max_distance        : float  = 2.5
@export_enum("grab", "reach", "door", "none") var animation_type : String = "reach"
@export var contact_delay       : float  = 0.22
@export var one_shot            : bool   = false
@export var consume_on_interact : bool   = false
@export var consume_target_path : NodePath

var _consumed      : bool = false
var _trigger_count : int  = 0


func _ready() -> void:
	# RayCast3D qatlam 1 da devorlar bilan birga aniqlashi uchun layer=1, mask=0
	if collision_layer == 0:
		collision_layer = 1
	collision_mask = 0
	monitoring = false
	monitorable = enabled and not _consumed


func can_interact(_actor: Node = null) -> bool:
	return enabled and not _consumed


func get_prompt_display() -> String:
	if prompt_text == "":
		return ""
	if key_hint == "":
		return prompt_text
	return "%s - %s" % [key_hint, prompt_text]


func set_interact_enabled(value: bool) -> void:
	enabled = value
	monitorable = enabled and not _consumed


func trigger(actor: Node = null) -> void:
	if not can_interact(actor):
		return
	_trigger_count += 1
	if one_shot:
		_consumed = true
		enabled = false
		monitorable = false
	if consume_on_interact:
		var target := get_node_or_null(consume_target_path) if consume_target_path != NodePath() else get_parent()
		if target is CanvasItem:
			(target as CanvasItem).visible = false
		elif target is Node3D and target != self:
			(target as Node3D).visible = false
		else:
			visible = false
	interacted.emit(actor)


func reset_interactable() -> void:
	_consumed = false
	_trigger_count = 0
	enabled = true
	monitorable = true
	if consume_on_interact:
		var target := get_node_or_null(consume_target_path) if consume_target_path != NodePath() else get_parent()
		if target is Node3D:
			(target as Node3D).visible = true
		visible = true


func get_trigger_count() -> int:
	return _trigger_count


func is_consumed() -> bool:
	return _consumed
