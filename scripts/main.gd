extends Node2D

const GameState = preload("res://scripts/game_state.gd")
const BulletScene = preload("res://scenes/bullet.tscn")

@onready var player: CharacterBody2D = $Player
@onready var status_label: Label = %Status
@onready var hearts_label: Label = %HeartsCounter
@onready var inventory_label: Label = %InventoryCounter
@onready var exit_zone: Area2D = $ExitZone
@onready var door_button: Area2D = $DoorButton
@onready var keycard: Area2D = $Keycard
@onready var locked_door: StaticBody2D = $LockedDoor
@onready var locked_door_collision: CollisionShape2D = $LockedDoor/CollisionShape2D
@onready var locked_door_panel: Polygon2D = $LockedDoor/DoorPanel
@onready var button_sprite: Sprite2D = $DoorButton/Sprite
@onready var chest: Area2D = $Chest
@onready var chest_lid: Polygon2D = $Chest/Lid
@onready var chest_lock: Polygon2D = $Chest/Lock
@onready var chest_sprite: Sprite2D = $Chest/Sprite

var _escaped := false
var _damage_cooldown := 0.0
var _player_spawn := Vector2.ZERO
var _door_open := false
var _chest_opened := false
var _shoot_cooldown := 0.0


func _ready() -> void:
	GameState.reset()
	_player_spawn = player.global_position

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			child.setup(player)

	exit_zone.body_entered.connect(_on_exit_zone_body_entered)
	status_label.text = "Recull la targeta, obre la porta i desbloqueja el cofre."
	_update_hud()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("interact") and not _escaped:
		_try_interact()

	if GameState.has_pistol and Input.is_action_just_pressed("shoot") and not _escaped and _shoot_cooldown <= 0.0:
		_fire_bullet()

	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	_damage_cooldown = max(_damage_cooldown - delta, 0.0)
	_shoot_cooldown = max(_shoot_cooldown - delta, 0.0)
	_check_monster_hits()
	_update_threat_status()


func _update_threat_status() -> void:
	if _escaped or _damage_cooldown > 0.0:
		return

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			var distance := player.global_position.distance_to(child.global_position)
			if distance < 90.0:
				var monster_name := str(child.get("monster_name"))
				status_label.text = "Perill: %s et te molt a prop." % monster_name
				return

	status_label.text = "Explora la fabrica i memoritza les rutes."


func _on_exit_zone_body_entered(body: Node2D) -> void:
	if body != player or _escaped:
		return

	_escaped = true
	get_tree().change_scene_to_file("res://scenes/level_2.tscn")


func _check_monster_hits() -> void:
	if _damage_cooldown > 0.0 or _escaped:
		return

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			var hit_distance := player.global_position.distance_to(child.global_position)
			if hit_distance <= 68.0:
				_apply_monster_hit(child)
				return

			if child.has_node("HitArea"):
				var hit_area: Area2D = child.get_node("HitArea")
				if player.global_position.distance_to(hit_area.global_position) <= 68.0:
					_apply_monster_hit(child)
					return


func _apply_monster_hit(monster: CharacterBody2D) -> void:
	GameState.lives -= 1
	_damage_cooldown = 1.0
	_update_lives_label()
	MusicManager.play_sfx("player_hit")

	var push_direction := player.global_position - monster.global_position
	player.apply_knockback(push_direction, 340.0)
	if monster.has_method("apply_knockback"):
		monster.apply_knockback(-push_direction, 220.0)

	if GameState.lives <= 0:
		MusicManager.play_sfx("player_die")
		GameState.reset()
		_update_hud()
		player.global_position = _player_spawn
		status_label.text = "Has perdut totes les vides. Tornes a l'inici."
		return

	status_label.text = "T'han colpejat. Et queden %d vides." % GameState.lives


func _update_lives_label() -> void:
	var hearts := ""
	for i in range(3):
		hearts += "♥ " if i < GameState.lives else "♡ "
	hearts_label.text = hearts.strip_edges()


func _update_inventory_label() -> void:
	var items: Array[String] = []
	if GameState.has_keycard:
		items.append("Targeta")
	if GameState.has_pistol:
		items.append("Pistola")
	inventory_label.text = ", ".join(items) if not items.is_empty() else "-"


func _update_hud() -> void:
	_update_lives_label()
	_update_inventory_label()


func _try_interact() -> void:
	if _try_pick_keycard():
		return

	if _try_press_button():
		return

	if _try_open_chest():
		return

	status_label.text = "No hi ha res util a prop."


func _try_pick_keycard() -> bool:
	if GameState.has_keycard or not is_instance_valid(keycard):
		return false

	if player.global_position.distance_to(keycard.global_position) > 54.0:
		return false

	GameState.has_keycard = true
	keycard.visible = false
	keycard.monitoring = false
	_update_inventory_label()
	status_label.text = "Has recollit una targeta magnetica."
	return true


func _try_press_button() -> bool:
	if player.global_position.distance_to(door_button.global_position) > 58.0:
		return false

	if _door_open:
		status_label.text = "La porta ja esta oberta."
		return true

	_door_open = true
	locked_door_collision.disabled = true
	locked_door_panel.visible = false
	button_sprite.modulate = Color(0.6, 1.0, 0.6, 1)
	status_label.text = "Has premut el boto. La porta s'ha obert."
	return true


func _try_open_chest() -> bool:
	if player.global_position.distance_to(chest.global_position) > 64.0:
		return false

	if _chest_opened:
		status_label.text = "El cofre ja esta obert."
		return true

	if not GameState.has_keycard:
		status_label.text = "El cofre esta tancat. Necessites una targeta."
		return true

	_chest_opened = true
	chest_lid.rotation_degrees = -18.0
	chest_lid.position = Vector2(0, -8)
	chest_lock.color = Color(0.454902, 0.952941, 0.54902, 1)
	chest_sprite.rotation_degrees = -8.0
	chest_sprite.position.y = -4.0
	GameState.has_pistol = true
	_update_inventory_label()
	MusicManager.play_sfx("chest_open")
	status_label.text = "Has obert el cofre i has trobat una pistola."
	return true


func _fire_bullet() -> void:
	_shoot_cooldown = 0.28
	MusicManager.play_sfx("shoot")
	var bullet := BulletScene.instantiate()
	bullet.global_position = player.get_shoot_origin()
	bullet.launch(player.get_aim_direction())
	add_child(bullet)
