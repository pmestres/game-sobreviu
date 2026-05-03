extends Control


@onready var start_button: Button = %StartButton
@onready var hint_label: Label = %Hint
@onready var start_label: Label = $StartLabel
@onready var start_plate: ColorRect = $StartPlate

var _blink_time := 0.0


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	start_button.grab_focus()


func _process(delta: float) -> void:
	_blink_time += delta
	var pulse: float = 0.55 + abs(sin(_blink_time * 3.2)) * 0.45
	start_label.modulate = Color(1.0, 1.0, 1.0, pulse)
	start_plate.modulate = Color(1.0, 1.0, 1.0, 0.8 + abs(sin(_blink_time * 3.2)) * 0.2)
	hint_label.modulate = Color(1.0, 1.0, 1.0, 0.45 + abs(sin(_blink_time * 2.4)) * 0.55)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_start_pressed()
	elif event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
