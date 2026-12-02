class_name OfferData
extends Resource

## One temptation of the game, as data: who offers it, what, its price.

## The id the lines use, as in Offers.accept(&"lust_shortcut").
@export var id: StringName = &""
## Who offers it, as the lines name the speaker.
@export var offerer: String = ""
## What is offered, in a few words, for whoever reads the data.
@export_multiline var what: String = ""
## The price as the offerer tells it.
@export_multiline var cost: String = ""
## What accepting does; empty for an offer that only weighs on the record.
@export var effect: OfferEffect
## Points it adds to the moral record once accepted.
@export_range(0.0, 5.0, 0.05) var moral_weight: float = 1.0
