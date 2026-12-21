extends Resource

const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")

@export var team: PackedStringArray = PackedStringArray()
@export var third_party: Array[CreditEntry] = []
