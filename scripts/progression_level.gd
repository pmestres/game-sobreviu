extends Node2D

const GameState = preload("res://scripts/game_state.gd")
const BulletScene = preload("res://scenes/bullet.tscn")
const TEX_MACHINE = preload("res://assets/modules/machine.png")
const TEX_CONSOLE = preload("res://assets/modules/console.png")
const TEX_BARRIER = preload("res://assets/modules/barrier.png")
const TEX_VENT = preload("res://assets/modules/vent.png")
const TEX_BARREL_RED = preload("res://assets/modules/barrel_red.png")
const TEX_BARREL_GREEN = preload("res://assets/modules/barrel_green.png")
const TEX_BARREL_YELLOW = preload("res://assets/modules/barrel_yellow.png")
const TEX_DOOR = preload("res://assets/modules/door.png")

@export_file("*.tscn") var next_scene_path: String = ""
@export var intro_text: String = "Explora la zona."
@export var exit_text: String = "Has arribat a la sortida."

@onready var player: CharacterBody2D = $Player
@onready var status_label: Label = %Status
@onready var hearts_label: Label = %HeartsCounter
@onready var inventory_label: Label = %InventoryCounter
@onready var exit_zone: Area2D = $ExitZone

var _damage_cooldown := 0.0
var _player_spawn := Vector2.ZERO
var _transitioning := false
var _shoot_cooldown := 0.0


func _ready() -> void:
	_player_spawn = player.global_position
	_build_runtime_layout()

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			child.setup(player)

	exit_zone.body_entered.connect(_on_exit_zone_body_entered)
	status_label.text = intro_text
	_update_hud()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	_damage_cooldown = max(_damage_cooldown - delta, 0.0)
	_shoot_cooldown = max(_shoot_cooldown - delta, 0.0)
	if GameState.has_pistol and Input.is_action_just_pressed("shoot") and not _transitioning and _shoot_cooldown <= 0.0:
		_fire_bullet()
	_check_monster_hits()
	_update_threat_status()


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


func _update_threat_status() -> void:
	if _transitioning or _damage_cooldown > 0.0:
		return

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			var distance := player.global_position.distance_to(child.global_position)
			if distance < 92.0:
				status_label.text = "Perill: %s molt a prop." % str(child.get("monster_name"))
				return

	status_label.text = intro_text


func _check_monster_hits() -> void:
	if _damage_cooldown > 0.0 or _transitioning:
		return

	for child in get_children():
		if child is CharacterBody2D and child != player and child.has_method("setup"):
			if player.global_position.distance_to(child.global_position) <= 68.0:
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
	_update_hud()
	MusicManager.play_sfx("player_hit")

	var push_direction := player.global_position - monster.global_position
	player.apply_knockback(push_direction, 340.0)
	if monster.has_method("apply_knockback"):
		monster.apply_knockback(-push_direction, 220.0)

	if GameState.lives <= 0:
		MusicManager.play_sfx("player_die")
		GameState.reset()
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return

	status_label.text = "T'han colpejat. Et queden %d vides." % GameState.lives


func _on_exit_zone_body_entered(body: Node2D) -> void:
	if body != player or _transitioning:
		return

	_transitioning = true
	status_label.text = exit_text
	if next_scene_path == "":
		return

	get_tree().change_scene_to_file(next_scene_path)


func _fire_bullet() -> void:
	_shoot_cooldown = 0.28
	MusicManager.play_sfx("shoot")
	var bullet := BulletScene.instantiate()
	bullet.global_position = player.get_shoot_origin()
	bullet.launch(player.get_aim_direction())
	add_child(bullet)


func _build_runtime_layout() -> void:
	var props_layer := Node2D.new()
	props_layer.name = "RuntimeProps"
	add_child(props_layer)
	move_child(props_layer, max(get_children().find(player), 1))

	var walls_layer := Node2D.new()
	walls_layer.name = "RuntimeWalls"
	add_child(walls_layer)
	move_child(walls_layer, max(get_children().find(player), 1))

	_add_bounds(walls_layer)
	match name:
		"Level2":
			_build_level2(walls_layer, props_layer)
		"Level3":
			_build_level3(walls_layer, props_layer)
		"Level4":
			_build_level4(walls_layer, props_layer)
		"Level5":
			_build_level5(walls_layer, props_layer)


func _add_bounds(parent: Node) -> void:
	_add_wall(parent, Vector2(0, -340), Vector2(1280, 40), Color(0.156863, 0.168627, 0.196078, 1))
	_add_wall(parent, Vector2(0, 340), Vector2(1280, 40), Color(0.156863, 0.168627, 0.196078, 1))
	_add_wall(parent, Vector2(-620, 0), Vector2(40, 720), Color(0.141176, 0.152941, 0.180392, 1))
	_add_wall(parent, Vector2(620, 0), Vector2(40, 720), Color(0.141176, 0.152941, 0.180392, 1))


func _build_level2(walls_layer: Node, props_layer: Node) -> void:
	_add_wall(walls_layer, Vector2(-304, -2), Vector2(44, 324), Color(0.184314, 0.203922, 0.196078, 1))
	_add_wall(walls_layer, Vector2(304, -2), Vector2(44, 324), Color(0.184314, 0.203922, 0.196078, 1))
	_add_wall(walls_layer, Vector2(0, -232), Vector2(240, 40), Color(0.207843, 0.227451, 0.215686, 1))
	_add_wall(walls_layer, Vector2(0, 238), Vector2(220, 36), Color(0.176471, 0.203922, 0.188235, 1))
	_add_wall(walls_layer, Vector2(-486, 92), Vector2(86, 150), Color(0.172549, 0.184314, 0.196078, 1))
	_add_wall(walls_layer, Vector2(486, 92), Vector2(86, 150), Color(0.172549, 0.184314, 0.196078, 1))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(-486, 92))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(486, 92))
	_add_prop_sprite(props_layer, TEX_DOOR, Vector2(-424, -282))
	_add_prop_sprite(props_layer, TEX_DOOR, Vector2(424, -282))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(-392, 202))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(392, 202))
	_add_prop_sprite(props_layer, TEX_BARREL_GREEN, Vector2(-520, -174))
	_add_prop_sprite(props_layer, TEX_BARREL_YELLOW, Vector2(524, -174))


func _build_level3(walls_layer: Node, props_layer: Node) -> void:
	_add_wall(walls_layer, Vector2(-364, -146), Vector2(190, 116), Color(0.262745, 0.180392, 0.133333, 1))
	_add_wall(walls_layer, Vector2(358, 134), Vector2(210, 116), Color(0.262745, 0.180392, 0.133333, 1))
	_add_wall(walls_layer, Vector2(0, -132), Vector2(318, 34), Color(0.337255, 0.235294, 0.160784, 1))
	_add_wall(walls_layer, Vector2(-206, 108), Vector2(208, 34), Color(0.337255, 0.235294, 0.160784, 1))
	_add_wall(walls_layer, Vector2(182, 34), Vector2(52, 204), Color(0.231373, 0.152941, 0.113725, 1))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(-360, -142))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(338, 126))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(0, -132))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(-210, 110))
	_add_prop_sprite(props_layer, TEX_BARREL_RED, Vector2(-468, -42))
	_add_prop_sprite(props_layer, TEX_BARREL_RED, Vector2(454, 208))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(-490, 240))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(474, -252))


func _build_level4(walls_layer: Node, props_layer: Node) -> void:
	_add_wall(walls_layer, Vector2(-240, -182), Vector2(348, 44), Color(0.160784, 0.176471, 0.25098, 1))
	_add_wall(walls_layer, Vector2(248, -182), Vector2(348, 44), Color(0.160784, 0.176471, 0.25098, 1))
	_add_wall(walls_layer, Vector2(-244, 184), Vector2(348, 44), Color(0.145098, 0.160784, 0.219608, 1))
	_add_wall(walls_layer, Vector2(248, 184), Vector2(348, 44), Color(0.145098, 0.160784, 0.219608, 1))
	_add_wall(walls_layer, Vector2(0, -116), Vector2(232, 34), Color(0.207843, 0.215686, 0.278431, 1))
	_add_wall(walls_layer, Vector2(0, 110), Vector2(232, 34), Color(0.207843, 0.215686, 0.278431, 1))
	_add_wall(walls_layer, Vector2(-486, -40), Vector2(76, 184), Color(0.121569, 0.137255, 0.2, 1))
	_add_wall(walls_layer, Vector2(486, 46), Vector2(76, 184), Color(0.121569, 0.137255, 0.2, 1))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(-486, -40))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(486, 46))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(0, 110))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(0, -116))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(-60, -18))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(214, 40))
	_add_prop_sprite(props_layer, TEX_BARREL_GREEN, Vector2(-336, 102))


func _build_level5(walls_layer: Node, props_layer: Node) -> void:
	_add_wall(walls_layer, Vector2(0, -154), Vector2(224, 34), Color(0.321569, 0.12549, 0.121569, 1))
	_add_wall(walls_layer, Vector2(0, 154), Vector2(224, 34), Color(0.321569, 0.12549, 0.121569, 1))
	_add_wall(walls_layer, Vector2(-268, 0), Vector2(40, 254), Color(0.243137, 0.0901961, 0.0980392, 1))
	_add_wall(walls_layer, Vector2(268, 0), Vector2(40, 254), Color(0.243137, 0.0901961, 0.0980392, 1))
	_add_wall(walls_layer, Vector2(0, 0), Vector2(140, 140), Color(0.431373, 0.129412, 0.113725, 0.95))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(0, -154))
	_add_prop_sprite(props_layer, TEX_BARRIER, Vector2(0, 154))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(-472, 0))
	_add_prop_sprite(props_layer, TEX_CONSOLE, Vector2(472, 0))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(0, -294))
	_add_prop_sprite(props_layer, TEX_VENT, Vector2(0, 302))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(-158, 0), Vector2(0.9, 0.9))
	_add_prop_sprite(props_layer, TEX_MACHINE, Vector2(156, 0), Vector2(0.9, 0.9))


func _add_wall(parent: Node, center: Vector2, size: Vector2, color: Color) -> void:
	var wall := StaticBody2D.new()
	wall.position = center

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	wall.add_child(collision)

	var shadow := Polygon2D.new()
	shadow.position = Vector2(8, 10)
	shadow.polygon = _rect_polygon(size)
	shadow.color = Color(0, 0, 0, 0.18)
	wall.add_child(shadow)

	var face := Polygon2D.new()
	face.polygon = _rect_polygon(size)
	face.color = color
	wall.add_child(face)

	var cap := Polygon2D.new()
	cap.position = Vector2(0, -size.y * 0.34)
	cap.polygon = _rect_polygon(Vector2(size.x, max(size.y * 0.2, 10.0)))
	cap.color = color.lightened(0.15)
	wall.add_child(cap)

	parent.add_child(wall)


func _add_prop_sprite(parent: Node, texture: Texture2D, pos: Vector2, scale_value: Vector2 = Vector2.ONE) -> void:
	var sprite := Sprite2D.new()
	sprite.position = pos
	sprite.scale = scale_value
	sprite.texture = texture
	parent.add_child(sprite)


func _rect_polygon(size: Vector2) -> PackedVector2Array:
	var half := size * 0.5
	return PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	])
