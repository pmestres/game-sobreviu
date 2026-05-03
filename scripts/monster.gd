extends CharacterBody2D

@export var monster_name: String = "Monstre"
@export var move_speed: float = 70.0
@export var chase_speed: float = 135.0
@export var vision_range: float = 220.0
@export var patrol_center: Vector2
@export var patrol_radius: float = 110.0
@export var hit_points: int = 1

var _time := 0.0
var _player: CharacterBody2D
var _knockback_velocity := Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	if patrol_center == Vector2.ZERO:
		patrol_center = global_position

	add_to_group("monsters")
	sprite.play("idle")


func setup(player: CharacterBody2D) -> void:
	_player = player


func _physics_process(delta: float) -> void:
	_time += delta

	if _player == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_player := _player.global_position - global_position
	if to_player.length() <= vision_range:
		velocity = to_player.normalized() * chase_speed
	else:
		var patrol_target := patrol_center + Vector2(cos(_time), sin(_time * 0.7)) * patrol_radius
		velocity = (patrol_target - global_position).normalized() * move_speed

	velocity += _knockback_velocity
	if abs(velocity.x) > 4.0:
		sprite.flip_h = velocity.x < 0.0
	move_and_slide()
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 750.0 * delta)


func apply_knockback(direction: Vector2, force: float) -> void:
	if direction == Vector2.ZERO:
		return

	_knockback_velocity = direction.normalized() * force


func take_damage(amount: int, direction: Vector2 = Vector2.ZERO) -> void:
	hit_points -= amount
	if direction != Vector2.ZERO:
		apply_knockback(direction, 180.0)

	if hit_points <= 0:
		MusicManager.play_sfx("monster_die")
		queue_free()
		return

	MusicManager.play_sfx("monster_hit")
