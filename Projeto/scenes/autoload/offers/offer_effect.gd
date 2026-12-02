class_name OfferEffect
extends Resource

## What an accepted offer does, applied by Offers once the lines are over.


## Does what the offer gave.
func apply(_offers: GameOffers) -> void:
	push_warning("OfferEffect: %s does not say what it does; give it a subclass of OfferEffect."
			% resource_path)
