extends Node

@export var ui_click_stream: AudioStream
@export var mine_tap_stream: AudioStream
@export var block_break_stream: AudioStream
@export var enemy_hit_stream: AudioStream
@export var player_damage_stream: AudioStream
@export var block_place_stream: AudioStream
@export var jump_stream: AudioStream
@export_range(-24.0, 6.0, 0.5) var effects_volume_db := -5.0
@export_range(-24.0, 6.0, 0.5) var music_volume_db := -16.0

@onready var ui_player: AudioStreamPlayer = $UIPlayer
@onready var music_player: AudioStreamPlayer = $MusicPlayer

var world_players: Array[AudioStreamPlayer3D] = []
var next_world_player := 0


func _ready() -> void:
	add_to_group("audio_manager")
	ui_player.volume_db = effects_volume_db
	music_player.volume_db = music_volume_db
	for child in $WorldPlayers.get_children():
		if child is AudioStreamPlayer3D:
			var world_player := child as AudioStreamPlayer3D
			world_player.volume_db = effects_volume_db
			world_players.append(world_player)


func play_ui_click() -> void:
	if ui_click_stream == null:
		return
	ui_player.stream = ui_click_stream
	ui_player.play()


func play_world_sound(sound_name: String, world_position: Vector3) -> void:
	if world_players.is_empty():
		push_warning("AudioManager has no 3D sound players.")
		return
	var stream := get_world_stream(sound_name)
	if stream == null:
		push_warning("AudioManager has no stream for '%s'." % sound_name)
		return
	var player := world_players[next_world_player]
	next_world_player = (next_world_player + 1) % world_players.size()
	player.global_position = world_position
	player.stream = stream
	player.play()


func get_world_stream(sound_name: String) -> AudioStream:
	match sound_name:
		"mine_tap":
			return mine_tap_stream
		"block_break":
			return block_break_stream
		"enemy_hit":
			return enemy_hit_stream
		"player_damage":
			return player_damage_stream
		"block_place":
			return block_place_stream
		"jump":
			return jump_stream
	return null
