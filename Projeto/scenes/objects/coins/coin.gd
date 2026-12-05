class_name Coin
extends Area2D

## A coin of level 3: he takes it by walking over it, once; picked up, it stays gone.

## The coin's name in the ledger; empty takes its place in the level.
@export var id: StringName = &""
@export_range(1, 100000, 1) var value: int = 1000
## True for the coins an imp dropped, which count as stolen.
@export var stolen: bool = false

var _ledger: CoinLedger


func _ready() -> void:
	if id.is_empty():
		id = StringName("%s/%s" % [owner.name, owner.get_path_to(self)]) if owner != null \
				else StringName(str(get_path()))
	_ledger = (get_node(^"/root/GameState") as GameProgress).ledger
	if _ledger.was_picked(id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_ledger.pick(id, value, stolen)
		queue_free()
