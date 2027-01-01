extends CanvasLayer

@onready var sfx_player: SfxPlayer = $SFXPlayer
@onready var resume_button: TextureButton = $ResumeButton
@onready var button_press_sfx: AudioStream = preload("res://assets/sfx/button_press.mp3")

func _ready() -> void:
	visible = false
	# keep this node's logic running even when the game tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	# the settings overlay handles the pause button while it is open
	if SettingsOverlay.visible:
		return
	
	if Input.is_action_just_pressed("pause") and GameManager.is_in_game:
		PauseOverlay.toggle_pause(GameManager.is_paused)

func toggle_pause(is_paused: bool) -> void:
	GameManager.is_paused = !is_paused
	visible = !is_paused
	get_tree().paused = !is_paused
	if GameManager.is_paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		resume_button.grab_focus()
	else:
		if GameManager.is_inspecting_product:
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_resume_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	toggle_pause(GameManager.is_paused)

func _on_settings_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	SettingsOverlay.open(false)

func _on_menu_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	await get_tree().create_timer(0.1).timeout
	toggle_pause(GameManager.is_paused)
	_save_town_position()
	TutorialManager.end_tutorial()
	GameManager.is_in_game = false
	get_tree().change_scene_to_file(Constants.TITLE_SCREEN)

# The shop and tutorial aren't saved, as the game always loads into the town
func _save_town_position() -> void:
	var town := get_tree().current_scene as Town
	if town:
		town.player.store_position()
		SaveLoadManager.save_game_data()
