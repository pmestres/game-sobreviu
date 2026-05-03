extends RefCounted

static var lives: int = 3
static var has_keycard: bool = false
static var has_pistol: bool = false


static func reset() -> void:
	lives = 3
	has_keycard = false
	has_pistol = false
