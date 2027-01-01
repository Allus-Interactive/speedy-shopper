extends CanvasLayer

const SETTINGS_FILE: String = "user://speedy_shopper_settings.cfg"

@onready var music_slider: HSlider = $SettingsScreen/MusicSlider
@onready var sfx_slider: HSlider = $SettingsScreen/SfxSlider
@onready var sfx_player: SfxPlayer = $SettingsScreen/SFXPlayer
@onready var time_check_button: CheckButton = $SettingsScreen/TimeCheckButton
@onready var arrow_navigation_button: CheckButton = $SettingsScreen/ArrowNavigationButton
@onready var disable_prompts_button: CheckButton = $SettingsScreen/DisablePromptsButton
@onready var vehicle_camera_button: CheckButton = $SettingsScreen/VehicleCameraButton
@onready var static_minimap_button: CheckButton = $SettingsScreen/StaticMinimapButton
@onready var minimap_zoom_slider: HSlider = $SettingsScreen/MinimapZoomSlider
@onready var delete_label: Label = $SettingsScreen/DeleteLabel
@onready var delete_data_button: TextureButton = $SettingsScreen/DeleteDataButton
@onready var delete_confirm_label: Label = $SettingsScreen/DeleteConfirmLabel
@onready var back_button: TextureButton = $SettingsScreen/BackButton
@onready var confirmation_popup_overlay: ColorRect = $SettingsScreen/ConfirmationPopupOverlay
@onready var cancel_button: TextureButton = $SettingsScreen/ConfirmationPopupOverlay/ConfirmationPopup/CancelButton
@onready var button_press_sfx: AudioStream = preload("res://assets/sfx/button_press.mp3")

var config = ConfigFile.new()

# The button that opened the settings, so focus can go back to it
var opened_from: Control = null

func _ready() -> void:
	visible = false
	# keep this node's logic running even when the game tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()

func _process(_delta: float) -> void:
	if not visible:
		return
	
	if Input.is_action_just_pressed("pause"):
		# deferred so that PauseOverlay doesn't see the same press and resume the game
		_go_back.call_deferred()

# Clearing data would reset the stats and time mid-game, so only allow it from the main menu
func open(allow_clear_data: bool) -> void:
	opened_from = get_viewport().gui_get_focus_owner()
	
	delete_label.visible = allow_clear_data
	delete_data_button.visible = allow_clear_data
	delete_confirm_label.visible = false
	confirmation_popup_overlay.visible = false
	
	_show_current_settings()
	_link_focus()
	
	visible = true
	back_button.grab_focus()

func close() -> void:
	save_settings()
	visible = false
	if is_instance_valid(opened_from):
		opened_from.grab_focus()
	opened_from = null

func _go_back() -> void:
	if confirmation_popup_overlay.visible:
		_on_cancel_button_pressed()
	else:
		_on_back_button_pressed()

func _show_current_settings() -> void:
	# no_signal, as nothing has changed yet
	music_slider.set_value_no_signal(GameManager.music_volume)
	sfx_slider.set_value_no_signal(GameManager.sfx_volume)
	time_check_button.set_pressed_no_signal(GameManager.use_24_hour)
	arrow_navigation_button.set_pressed_no_signal(GameManager.use_directional_arrow)
	disable_prompts_button.set_pressed_no_signal(GameManager.disable_prompts)
	vehicle_camera_button.set_pressed_no_signal(GameManager.default_first_person_driving)
	static_minimap_button.set_pressed_no_signal(GameManager.static_minimap)
	minimap_zoom_slider.set_value_no_signal(GameManager.minimap_zoom_level)

# Loop focus through the settings, so it can't move to a button behind the overlay
func _link_focus() -> void:
	var controls: Array[Control] = [
		music_slider,
		sfx_slider,
		time_check_button,
		arrow_navigation_button,
		disable_prompts_button,
		vehicle_camera_button,
		static_minimap_button,
		minimap_zoom_slider,
	]
	if delete_data_button.visible:
		controls.append(delete_data_button)
	controls.append(back_button)
	
	for i in controls.size():
		var control: Control = controls[i]
		var previous: NodePath = control.get_path_to(controls[i - 1])
		var next: NodePath = control.get_path_to(controls[(i + 1) % controls.size()])
		control.focus_neighbor_top = previous
		control.focus_previous = previous
		control.focus_neighbor_bottom = next
		control.focus_next = next
		control.focus_neighbor_left = ^"."
		control.focus_neighbor_right = ^"."

func save_settings() -> void:
	config.set_value("audio", "music", GameManager.music_volume)
	config.set_value("audio", "sfx", GameManager.sfx_volume)
	config.set_value("button", "time", GameManager.use_24_hour)
	config.set_value("button", "arrow", GameManager.use_directional_arrow)
	config.set_value("button", "prompts", GameManager.disable_prompts)
	config.set_value("button", "driving_camera", GameManager.default_first_person_driving)
	config.set_value("minimap", "static_minimap", GameManager.static_minimap)
	config.set_value("minimap", "zoom_level", GameManager.minimap_zoom_level)
	config.save(SETTINGS_FILE)

func load_settings() -> void:
	if config.load(SETTINGS_FILE) == OK:
		GameManager.music_volume = config.get_value("audio", "music", 0)
		GameManager.sfx_volume = config.get_value("audio", "sfx", 0)
		GameManager.use_24_hour = config.get_value("button", "time", 0)
		GameManager.use_directional_arrow = config.get_value("button", "arrow", 0)
		GameManager.disable_prompts = config.get_value("button", "prompts", 0)
		GameManager.default_first_person_driving = config.get_value("button", "driving_camera", 0)
		GameManager.static_minimap = config.get_value("minimap", "static_minimap", 0)
		GameManager.minimap_zoom_level = config.get_value("minimap", "zoom_level", -50.0)
		
		AudioServer.set_bus_volume_db(GameManager.music_bus, GameManager.music_volume)
		AudioServer.set_bus_volume_db(GameManager.sfx_bus, GameManager.sfx_volume)

func _on_music_slider_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(GameManager.music_bus, value)
	GameManager.music_volume = value

func _on_sfx_slider_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(GameManager.sfx_bus, value)
	GameManager.sfx_volume = value

func _on_time_check_button_toggled(toggled_on: bool) -> void:
	GameManager.use_24_hour = toggled_on

func _on_arrow_navigation_button_toggled(toggled_on: bool) -> void:
	GameManager.use_directional_arrow = toggled_on
	SignalManager.arrow_navigation_setting_changed.emit()

func _on_disable_prompts_button_toggled(toggled_on: bool) -> void:
	GameManager.disable_prompts = toggled_on
	SignalManager.input_prompts_setting_changed.emit()

func _on_vehicle_camera_button_toggled(toggled_on: bool) -> void:
	GameManager.default_first_person_driving = toggled_on
	SignalManager.driving_camera_setting_changed.emit()

func _on_static_minimap_button_toggled(toggled_on: bool) -> void:
	GameManager.static_minimap = toggled_on

func _on_minimap_zoom_slider_value_changed(value: float) -> void:
	GameManager.minimap_zoom_level = value

func _on_delete_data_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	confirmation_popup_overlay.visible = true
	cancel_button.grab_focus()

func _on_back_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	close()

func _on_confirm_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	DirAccess.remove_absolute("user://speedy_shopper_save_file.cfg")
	SaveLoadManager.reset_game_data()
	delete_confirm_label.visible = true
	confirmation_popup_overlay.visible = false
	back_button.grab_focus()

func _on_cancel_button_pressed() -> void:
	sfx_player.play_sfx(button_press_sfx)
	confirmation_popup_overlay.visible = false
	back_button.grab_focus()
