extends MenuDialog

signal chosen(mode: GameProgress.Difficulty)

const OPTION: StringName = &"MenuSlot"
const NAMES: PackedStringArray = ["Easy", "Normal", "Hardcore"]
const TEXTS: PackedStringArray = [
	"Each gate you pass through saves the game.",
	"The game saves at set points along the way.",
	"One death ends the run for good.",
]

@onready var _buttons: Container = %DifficultyButtons
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	super()
	get_ok_button().hide()
	get_cancel_button().hide()
	for mode: int in NAMES.size():
		var button: Button = Button.new()
		button.theme_type_variation = OPTION
		button.text = "%s\n%s" % [NAMES[mode], TEXTS[mode]]
		button.pressed.connect(_on_mode_pressed.bind(mode))
		_buttons.add_child(button)
	_back_button.pressed.connect(_on_back_pressed)


func ask() -> void:
	popup_centered()
	(_buttons.get_child(GameProgress.Difficulty.NORMAL) as Control).grab_focus()


func _on_mode_pressed(mode: int) -> void:
	hide()
	confirmed.emit()
	chosen.emit(mode as GameProgress.Difficulty)


func _on_back_pressed() -> void:
	hide()
	canceled.emit()
