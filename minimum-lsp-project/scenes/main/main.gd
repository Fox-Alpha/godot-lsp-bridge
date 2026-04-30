class_name Main
extends Control

## Emitted when the label text changes.
signal text_changed(new_text: String)

const GREETING: String = "Hello, LSP!"

@export var display_name: String = "Tester"

var _click_count: int = 0

@onready var _label: Label = $Label


func _ready() -> void:
	_label.text = GREETING
	text_changed.emit(GREETING)


func _on_button_pressed() -> void:
	_click_count += 1
	var msg: String = _build_message(_click_count)
	_label.text = msg
	text_changed.emit(msg)


func _build_message(count: int) -> String:
	return "%s clicked %d time(s)" % [display_name, count]
