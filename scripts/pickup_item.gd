## pickup_item.gd
## THE LAST NIGHT — Stage 5 INV-1
## INT-1 Interactable bazasiga tayangan, qo'l tegish nuqtasida PlayerInventory ga
## noyob kalit-buyumni bir marta qo'shuvchi va HUD xabar chiqaruvchi adapter.

class_name PickupItem
extends "res://scripts/interactable.gd"

signal picked_up(item_id: String, actor: Node)

@export_group("Pickup Item")
@export var item_id       : String = "fuse"
@export var custom_notice : String = ""

var _committed  : bool = false
var _committing : bool = false


func _ready() -> void:
	if animation_type == "reach":
		animation_type = "grab"
	one_shot = true
	consume_on_interact = true
	super._ready()


func can_interact(actor: Node = null) -> bool:
	if _committing:
		return super.can_interact(actor)
	if _committed or not super.can_interact(actor):
		return false
	if actor == null:
		return true
	var inv := actor.get_node_or_null("PlayerInventory")
	if inv != null and inv.has_method("is_valid_item") and not bool(inv.is_valid_item(item_id)):
		return false
	if inv != null and inv.has_method("has_item") and bool(inv.has_item(item_id)):
		return false
	return true


func trigger(actor: Node = null) -> void:
	# Qo'l tegish nuqtasi: animatsiya uzilsa yoki buyum avval olingan bo'lsa,
	# buyum qo'shilmaydi va dunyodan yashirilmaydi.
	if _committed or not can_interact(actor) or actor == null:
		return
	var inv := actor.get_node_or_null("PlayerInventory")
	if inv == null or not inv.has_method("add_item"):
		return
	if not bool(inv.add_item(item_id)):
		return

	_committing = true
	super.trigger(actor)
	_committing = false
	_committed = true

	var notice := custom_notice
	if notice == "" and inv.has_method("get_pickup_notice"):
		notice = str(inv.get_pickup_notice(item_id))
	if notice != "" and inv.has_method("notify"):
		inv.notify(notice)

	picked_up.emit(item_id, actor)


func reset_interactable() -> void:
	_committed = false
	super.reset_interactable()
