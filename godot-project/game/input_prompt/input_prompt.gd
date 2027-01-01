extends CanvasLayer

class_name InputPrompt

@onready var icon: TextureRect = $TooltipPanel/HBoxContainer/Icon
@onready var label: Label = $TooltipPanel/HBoxContainer/Label

var action: String = ""
# true while there is a prompt to show, even if prompts are disabled
var has_prompt: bool = false

func _ready() -> void:
	hide_prompt()
	InputManager.input_type_changed.connect(_on_input_type_changed)
	SignalManager.input_prompts_setting_changed.connect(_update_visibility)

func hide_prompt() -> void:
	has_prompt = false
	_update_visibility()

func display_prompt(input_action: String, text: String) -> void:
	action = input_action
	label.text = text
	
	if input_action == "none":
		icon.visible = false
	else:
		icon.visible = true
		_update_icon()
	
	has_prompt = true
	_update_visibility()

func _update_visibility() -> void:
	self.visible = has_prompt and not GameManager.disable_prompts

func _update_icon() -> void:
	icon.texture = InputManager.get_icon(action)

func _on_input_type_changed(_new_type: InputManager.InputType) -> void:
	_update_icon()
