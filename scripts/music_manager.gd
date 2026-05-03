extends Node

const MUSIC_BY_SCENE := {
	"TitleScreen": "res://assets/audio/music/main_theme.wav",
	"Main": "res://assets/audio/music/main_theme.wav",
	"Level2": "res://assets/audio/music/level_2_theme.wav",
	"Level3": "res://assets/audio/music/level_3_theme.wav",
	"Level4": "res://assets/audio/music/level_4_theme.wav",
	"Level5": "res://assets/audio/music/level_5_theme.wav",
	"Victory": "res://assets/audio/music/victory_theme.wav",
}

const SFX_PATHS := {
	"shoot": "res://assets/audio/sfx/shoot.wav",
	"chest_open": "res://assets/audio/sfx/chest_open.wav",
	"monster_hit": "res://assets/audio/sfx/monster_hit.wav",
	"monster_die": "res://assets/audio/sfx/monster_die.wav",
	"player_hit": "res://assets/audio/sfx/player_hit.wav",
	"player_die": "res://assets/audio/sfx/player_die.wav",
}

var _player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _current_scene_name := ""
var _loaded_music: Dictionary = {}
var _loaded_sfx: Dictionary = {}


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = &"Master"
	_player.volume_db = -10.0
	_player.finished.connect(_on_finished)
	add_child(_player)
	for _index in range(6):
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.bus = &"Master"
		sfx_player.volume_db = -8.0
		add_child(sfx_player)
		_sfx_players.append(sfx_player)
	_update_music_for_current_scene()


func _process(_delta: float) -> void:
	_update_music_for_current_scene()


func _on_finished() -> void:
	if _player == null or _player.stream == null:
		return

	_player.play()


func play_sfx(name: String) -> void:
	if not SFX_PATHS.has(name):
		return

	var stream: AudioStream = _loaded_sfx.get(name)
	if stream == null:
		stream = load(SFX_PATHS[name])
		_loaded_sfx[name] = stream
	if stream == null:
		return

	for sfx_player in _sfx_players:
		if not sfx_player.playing:
			sfx_player.stream = stream
			sfx_player.play()
			return

	_sfx_players[0].stop()
	_sfx_players[0].stream = stream
	_sfx_players[0].play()


func _update_music_for_current_scene() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return

	var scene_name := tree.current_scene.name
	if scene_name == _current_scene_name:
		return

	_current_scene_name = scene_name
	var music_path: String = MUSIC_BY_SCENE.get(scene_name, "")
	if music_path == "":
		_player.stop()
		_player.stream = null
		return

	var stream: AudioStream = _loaded_music.get(scene_name)
	if stream == null:
		stream = load(music_path)
		_loaded_music[scene_name] = stream
	if stream == null:
		return

	_player.stop()
	_player.stream = stream
	_player.play()


func _exit_tree() -> void:
	if _player == null:
		return

	_player.stop()
	_player.stream = null
	for sfx_player in _sfx_players:
		sfx_player.stop()
		sfx_player.stream = null
	_loaded_music.clear()
	_loaded_sfx.clear()
