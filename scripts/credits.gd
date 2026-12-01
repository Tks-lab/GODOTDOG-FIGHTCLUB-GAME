extends Control
## In-game credits. Assets that require attribution must be listed here while they are in use.
## Keep in step with CREDITS.md.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const CREDITS_TEXT: String = """UNDERDOG FIGHT CLUB

ART
Dog sprites based on "Pixel Dogs" by Benvictus (benvictus.itch.io)
  recoloured and reshaped into fifteen breeds for this game
Interface: Pixel UI Pack by Kenney (kenney.nl), CC0
Arena, crowd and backdrops: made for this game

MUSIC
"Cyber Tracks Volume 1" by FabienC @ Rusted Studio
  (rustedstudio.itch.io), CC BY-SA 4.0

SOUND
Crowd: "Free Crowd Cheering Sounds" by Gregor Quendel
  (gregorquendel.com), CC BY 4.0, converted to OGG
Impacts and interface sounds by Kenney (kenney.nl), CC0
Dog barks by pauliuw, growls by qubodup (opengameart.org), CC0

FONT
m5x7 by Daniel Linssen (managore.itch.io), CC0

ENGINE AND TOOLS
Godot Engine, MIT licence, godotengine.org
Dialogue Manager by Nathan Hoad, MIT
LimboAI by Serhii Snitsaruk, MIT
Aseprite Wizard by Vinicius Gerevini, MIT

No dogs were harmed. They are all in it for the belts."""

@onready var _text_label: Label = %CreditsText
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_text_label.text = CREDITS_TEXT
	_back_button.pressed.connect(get_tree().change_scene_to_file.bind(MAIN_MENU_SCENE))
	_back_button.grab_focus()
