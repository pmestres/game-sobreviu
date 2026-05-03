extends CharacterBody2D

@export var walk_speed: float = 180.0
@export var sprint_speed: float = 280.0

@onready var sprite: AnimatedSprite2D = $Sprite

var _knockback_velocity := Vector2.ZERO
var _aim_direction := Vector2.RIGHT
var _facing_back := false


func _physics_process(_delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var is_sprinting := Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)
	var current_speed := sprint_speed if is_sprinting else walk_speed
	velocity = input_vector * current_speed + _knockback_velocity
	move_and_slide()
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 950.0 * _delta)
	_update_sprite_state(input_vector)


func _update_sprite_state(input_vector: Vector2) -> void:
	if input_vector == Vector2.ZERO:
		sprite.play("idle_back" if _facing_back else "idle_front")
		return

	_aim_direction = input_vector.normalized()
	_facing_back = input_vector.y < -0.25
	sprite.flip_h = input_vector.x < 0.0 and abs(input_vector.x) >= abs(input_vector.y)
	sprite.play("walk_back" if _facing_back else "walk_front")


func apply_knockback(direction: Vector2, force: float) -> void:
	if direction == Vector2.ZERO:
		return

	_knockback_velocity = direction.normalized() * force


func get_aim_direction() -> Vector2:
	return _aim_direction


func get_shoot_origin() -> Vector2:
	return global_position + _aim_direction * 28.0
