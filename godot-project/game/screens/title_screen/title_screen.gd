extends Control

class_name TitleScreen

@onready var sfx_player: SfxPlayer = $SFXPlayer
@onready var version_label: Label = $VersionLabel
@onready var play_button: TextureButton = $PlayButton
@onready var button_press_sfx: AudioStream = preload("res://assets/sfx/button_press.mp3")

func _ready() -> void:
	SaveLoadManager.load_game_data()
	SceneTransition.fade_in(1.5)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	version_label.text = "v" + ProjectSettings.get_setting("application/config/version")
	play_button.grab_focus()

func _on_play_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	GameManager.is_in_game = true
	GameManager.previous_scene = "Title"

	await get_tree().create_timer(0.1).timeout
	
	TutorialManager.tutorial_enabled = false
	
	GameManager.thread_load_scene(Constants.DRIVING_SCENE)

func _on_tutorial_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	GameManager.is_in_game = true
	
	await get_tree().create_timer(0.1).timeout
	
	TutorialManager.tutorial_enabled = true
	
	GameManager.thread_load_scene(Constants.SHOP_SCENE)

func _on_settings_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	SettingsOverlay.open(true)

func _on_stats_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	await get_tree().create_timer(0.1).timeout
	
	get_tree().change_scene_to_file(Constants.STATS_SCREEN)

func _on_controls_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	await get_tree().create_timer(0.1).timeout
	
	get_tree().change_scene_to_file(Constants.CONTROLS_SCREEN)

func _on_credits_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	await get_tree().create_timer(0.1).timeout
	
	get_tree().change_scene_to_file(Constants.CREDITS_SCREEN)

func _on_exit_button_pressed() -> void:
	SceneTransition.fade_out(1.0)
	await get_tree().create_timer(1).timeout
	get_tree().quit()
