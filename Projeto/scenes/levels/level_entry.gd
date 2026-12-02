class_name LevelEntry
extends Resource

## A level in the list the main menu offers: the name on its button and the scene that runs.

## The name on the level's button.
@export var title: String = ""
## The level's scene.
@export var scene: PackedScene
## On, this level is the start of the game: choosing it starts a new game, and the save follows it
## from there. Off, as in a test room, it plays with nothing saved.
@export var starts_game: bool = false
## On, this level comes next in the run: the end of the run's level before it in the list leads
## here. Off, as for a level a build leaves out, the run passes it by; with every later one off, the
## run ends at the level before, back to the main menu.
@export var continues_run: bool = false
## The GameState event this level's end marks, as lust_done for level 1 (its AsmodeusDirector's
## Done Event). A save of the level with it marked is of a level done, as from a build where it was
## the run's last: Continue goes on to the run's next level, and comes back to it with none. Empty,
## Continue always comes back to the level.
@export var done_event: StringName = &""
## Off, the main menu leaves this level out, as it does the rooms made for development: the entry
## stays in the list, so switching it back on brings its button back, and its scene still runs on
## its own with F6.
@export var in_menu: bool = true
