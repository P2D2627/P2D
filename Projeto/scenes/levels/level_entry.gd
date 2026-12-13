class_name LevelEntry
extends Resource

## A level in the list the main menu offers: the name on its button and the scene that runs.

## The name on the level's button.
@export var title: String = ""
@export var scene: PackedScene
## On, this level is the start of the game: choosing it starts a new game.
@export var starts_game: bool = false
## On, this level comes next in the run: the end of the run's level before it leads here.
@export var continues_run: bool = false
## The GameState event this level's end marks (lust_done for level 1); Continue then goes on.
@export var done_event: StringName = &""
## Off, the main menu leaves this level out, as it does the rooms made for development.
@export var in_menu: bool = true
