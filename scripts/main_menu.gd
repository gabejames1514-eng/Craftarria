extends CanvasLayer

signal continue_requested
signal quit_requested

@export var world_name := "My World"

@onready var world_label: Label = $Layout/CenterPanel/Margins/Content/WorldLabel


func _ready() -> void:
	world_label.text = "READY TO EXPLORE   |   %s" % world_name
	$Layout/CenterPanel/Margins/Content/ContinueButton.pressed.connect(_on_continue_pressed)
	$Layout/CenterPanel/Margins/Content/QuitButton.pressed.connect(_on_quit_pressed)


func _on_continue_pressed() -> void:
	_play_ui_click()
	continue_requested.emit()


func _on_quit_pressed() -> void:
	_play_ui_click()
	quit_requested.emit()


func _play_ui_click() -> void:
	var audio_manager := get_tree().get_first_node_in_group("audio_manager")
	if is_instance_valid(audio_manager):
		audio_manager.call("play_ui_click")
