extends Node2D
class_name MenuOverlay

## Dedicated high-Z overlay so Win98 dropdown menus (Edit, Image, etc.)
## always render above the canvas, awakened character, and FX,
## while staying beneath the ghost cursor.

var ui: Win98UI

func _draw() -> void:
	if ui != null and ui.open_menu != "":
		ui.draw_dropdown_into(self)
