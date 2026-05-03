extends Area2D

@export var speed: float = 620.0
@export var lifetime: float = 1.2
@export var damage: int = 1

var _direction := Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	global_position += _direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func launch(direction: Vector2) -> void:
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	rotation = _direction.angle()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("monsters") and body.has_method("take_damage"):
		body.take_damage(damage, _direction)
		queue_free()
		return

	if body is StaticBody2D:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var parent := area.get_parent()
	if parent != null and parent.is_in_group("monsters") and parent.has_method("take_damage"):
		parent.take_damage(damage, _direction)
		queue_free()
