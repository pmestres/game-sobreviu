extends Node2D

const GameState = preload("res://scripts/game_state.gd")

@onready var player: CharacterBody2D = $Player
@onready var status_label: Label = %Status
@onready var hearts_label: Label = %HeartsCounter
@onready var inventory_label: Label = %InventoryCounter


func _ready() -> void:
	status_label.text = "Pantalla 2: explora el laboratori interior."
	_update_hud()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()


func _update_lives_label() -> void:
	var hearts := ""
	for i in range(3):
		hearts += "♥ " if i < GameState.lives else "♡ "
	hearts_label.text = hearts.strip_edges()


func _update_inventory_label() -> void:
	inventory_label.text = "Targeta" if GameState.has_keycard else "-"


func _update_hud() -> void:
	_update_lives_label()
	_update_inventory_label()
