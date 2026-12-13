## player_inventory.gd
## THE LAST NIGHT — Stage 5 INV-1
## Minimal V2 kalit-buyumlar inventari ("fuse", "car_b_key"), jarayon bayroqlari
## va yuqori-markazdagi qisqa HUD bildirishnomalari (disk saqlashsiz, faqat joriy o'yin uchun).

class_name PlayerInventory
extends Node

signal item_added(item_id: String)
signal item_consumed(item_id: String)
signal inventory_changed()
signal flag_changed(flag_name: String, value: bool)
signal notification_shown(message: String)

const VALID_ITEMS : Dictionary = {
	"fuse": {
		"display_name": "Sug'urta",
		"pickup_notice": "Sug'urta olindi",
	},
	"car_b_key": {
		"display_name": "Mashina kaliti",
		"pickup_notice": "Mashina kaliti topildi",
	},
}

const DEFAULT_FLAGS : Dictionary = {
	"has_read_letter": false,
}

@export_group("Notifications")
@export var notice_fade_in   : float = 0.22
@export var notice_hold_time : float = 2.10
@export var notice_fade_out  : float = 0.55

var _items : Dictionary = {}
var _flags : Dictionary = DEFAULT_FLAGS.duplicate()
var _prologue_controller : Node = null

var _hud_layer    : CanvasLayer = null
var _hud_root     : Control = null
var _notice_panel : PanelContainer = null
var _notice_label : Label = null

var _notice_active : bool   = false
var _notice_timer  : float  = 0.0
var _notice_hold   : float  = 2.10
var _notice_text   : String = ""


func _ready() -> void:
	_build_notification_hud()


func _build_notification_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "NotificationHudLayer"
	_hud_layer.layer = 14
	add_child(_hud_layer)

	_hud_root = Control.new()
	_hud_root.name = "NotificationHudRoot"
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	# Yuqori-markaz xavfsiz hududi: InteractionHudLayer (markaz +24..+68 px),
	# VehiclePromptLabel (pastki -180..-134 px) va SubtitleSafeArea (-130..-56 px)
	# bilan 1920x1080 hamda 1280x720 da umuman kesishmaydi.
	var holder := CenterContainer.new()
	holder.name = "NotificationHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.anchor_left = 0.12
	holder.anchor_right = 0.88
	holder.anchor_top = 0.0
	holder.anchor_bottom = 0.0
	holder.offset_top = 42.0
	holder.offset_bottom = 94.0
	_hud_root.add_child(holder)

	_notice_panel = PanelContainer.new()
	_notice_panel.name = "NotificationPanel"
	_notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.72)
	sb.border_color = Color(0.75, 0.72, 0.62, 0.34)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_notice_panel.add_theme_stylebox_override("panel", sb)
	_notice_panel.modulate.a = 0.0
	_notice_panel.visible = false
	holder.add_child(_notice_panel)

	_notice_label = Label.new()
	_notice_label.name = "NotificationLabel"
	_notice_label.text = ""
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_label.add_theme_font_size_override("font_size", 21)
	_notice_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.86))
	_notice_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_notice_label.add_theme_constant_override("shadow_offset_x", 2)
	_notice_label.add_theme_constant_override("shadow_offset_y", 2)
	_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_panel.add_child(_notice_label)


func _process(delta: float) -> void:
	if not _notice_active or _notice_panel == null:
		return

	if _is_cinematic_suppressed():
		_notice_panel.visible = false
		_notice_panel.modulate.a = 0.0
		_notice_active = false
		return

	_notice_timer += delta
	var total := notice_fade_in + _notice_hold + notice_fade_out
	if _notice_timer < notice_fade_in:
		_notice_panel.modulate.a = clampf(_notice_timer / maxf(notice_fade_in, 0.01), 0.0, 1.0)
	elif _notice_timer < notice_fade_in + _notice_hold:
		_notice_panel.modulate.a = 1.0
	elif _notice_timer < total:
		_notice_panel.modulate.a = clampf(1.0 - (_notice_timer - notice_fade_in - _notice_hold) / maxf(notice_fade_out, 0.01), 0.0, 1.0)
	else:
		_notice_panel.modulate.a = 0.0
		_notice_panel.visible = false
		_notice_active = false


func _is_cinematic_suppressed() -> bool:
	if _prologue_controller == null or not is_instance_valid(_prologue_controller):
		var cs := get_tree().current_scene
		if cs != null:
			_prologue_controller = cs.get_node_or_null("PrologueController")
	if _prologue_controller == null:
		return false
	if _prologue_controller.has_method("is_auto_driving") and bool(_prologue_controller.is_auto_driving()):
		return true
	if _prologue_controller.has_method("is_crash_active") and bool(_prologue_controller.is_crash_active()):
		return true
	if _prologue_controller.has_method("get_fade_alpha") and float(_prologue_controller.get_fade_alpha()) > 0.20:
		return true
	return false


# ════════════════════════════════════════════════════════════════════════════
# OMMAVIY INVENTAR API
# ════════════════════════════════════════════════════════════════════════════
func is_valid_item(item_id: String) -> bool:
	return item_id != "" and VALID_ITEMS.has(item_id)


func add_item(item_id: String) -> bool:
	if not is_valid_item(item_id):
		return false
	if _items.has(item_id):
		return false
	_items[item_id] = true
	item_added.emit(item_id)
	inventory_changed.emit()
	return true


func has_item(item_id: String) -> bool:
	return item_id != "" and _items.has(item_id)


func consume_item(item_id: String) -> bool:
	if item_id == "" or not _items.has(item_id):
		return false
	_items.erase(item_id)
	item_consumed.emit(item_id)
	inventory_changed.emit()
	return true


func get_items() -> Array:
	return _items.keys()


func clear_inventory() -> void:
	_items.clear()
	_flags = DEFAULT_FLAGS.duplicate()
	inventory_changed.emit()


func set_flag(flag_name: String, value: bool) -> void:
	if flag_name == "":
		return
	_flags[flag_name] = value
	flag_changed.emit(flag_name, value)


func get_flag(flag_name: String) -> bool:
	return bool(_flags.get(flag_name, false))


func get_item_display_name(item_id: String) -> String:
	if VALID_ITEMS.has(item_id):
		return str(VALID_ITEMS[item_id].get("display_name", item_id))
	return item_id


func get_pickup_notice(item_id: String) -> String:
	if VALID_ITEMS.has(item_id):
		return str(VALID_ITEMS[item_id].get("pickup_notice", ""))
	return ""


func notify(message: String, hold_sec: float = -1.0) -> void:
	if message == "" or _notice_panel == null or _notice_label == null:
		return
	if _is_cinematic_suppressed():
		return
	_notice_text = message
	_notice_label.text = message
	_notice_hold = hold_sec if hold_sec > 0.0 else notice_hold_time
	_notice_timer = 0.0
	_notice_active = true
	_notice_panel.visible = true
	_notice_panel.modulate.a = 0.05
	notification_shown.emit(message)


func get_notice_text() -> String:
	return _notice_label.text if (_notice_panel and _notice_panel.visible and _notice_label) else ""


func is_notice_visible() -> bool:
	return _notice_panel != null and _notice_panel.visible
