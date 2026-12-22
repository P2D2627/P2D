class_name RumbleStats
extends Resource

## How the controller vibrates at each moment and in each state the man's body feels.

@export_group("Ticks")
## A jump, off the floor or off a wall: a short thump, mostly on the strong motor.
@export var jump: RumblePulse = RumblePulse.new(0.2, 0.4, 0.1, 0.5)
## The shortest landing PlayerSounds hears: a softer thud than a jump, as he lands all the time.
@export var landing: RumblePulse = RumblePulse.new(0.15, 0.3, 0.08, 0.5)
## How a landing grows from Landing to Hard Landing as the fall gets longer: 1 in a straight line.
@export_range(1.0, 4.0, 0.1) var landing_growth: float = 2.0
## His head hits a ceiling: a bump on both motors.
@export var head_bump: RumblePulse = RumblePulse.new(0.4, 0.3, 0.08, 0.5)
## He gets on a wall: a soft contact on both motors.
@export var on_wall: RumblePulse = RumblePulse.new(0.25, 0.25, 0.07, 0.5)
## Each press of Jump that counts towards breaking free.
@export var struggle: RumblePulse = RumblePulse.new(0.7, 0.0, 0.08)
## The share of Struggle's level while he has made no headway towards breaking free.
@export_range(0.0, 1.0, 0.05) var struggle_start_share: float = 0.8
## Something the crucifix pushes comes into its light, such as a demon running at it.
@export var crucifix_struck: RumblePulse = RumblePulse.new(0.5, 0.0, 0.08)

@export_group("Blows")
## A hit from a demon or a hazard: the blow felt most often, so the options play it as a sample.
@export var hit: RumblePulse = RumblePulse.new(0.5, 0.45, 0.16, 0.8)
## A demon grabs him, right after the hit that grabs; Grab Sink then holds while he is held.
@export var grab: RumblePulse = RumblePulse.new(0.3, 0.35, 0.2, 0.7)
## He breaks free: a light snap, as the relief comes from Grab Sink stopping.
@export var break_free: RumblePulse = RumblePulse.new(0.45, 0.15, 0.12, 0.6)
## A landing after a fall of Hard Land Height (PlayerSounds) or more: the top of the landings.
@export var hard_landing: RumblePulse = RumblePulse.new(0.35, 0.45, 0.16, 0.8)
## He raises the crucifix; Crucifix Held then holds while it is up.
@export var crucifix_raised: RumblePulse = RumblePulse.new(0.4, 0.1, 0.12, 0.6)
## The crucifix's use runs out with Crucifix still held.
@export var crucifix_ran_out: RumblePulse = RumblePulse.new(0.5, 0.15, 0.5, 1.0)

@export_group("Grave")
## He dies: the strongest on both motors and the longest.
@export var death: RumblePulse = RumblePulse.new(0.7, 1.0, 0.6, 0.9)
## His death on lethal spikes, on top of Death: a sharp, short stab on the weak motor.
@export var spike_death: RumblePulse = RumblePulse.new(1.0, 0.0, 0.06)
## He loses the crucifix, for good.
@export var crucifix_lost: RumblePulse = RumblePulse.new(0.35, 0.75, 0.45, 0.85)
## A rock that breaks right where he is.
@export var rock: RumblePulse = RumblePulse.new(0.3, 0.7, 0.3, 0.8)

@export_group("Held")
## While a demon holds him, mostly on the strong motor, so the ticks of his presses.
@export var grab_sink: RumbleSustain = RumbleSustain.new(0.2, 0.4, 0.6, 2.0, 0.5)
## While the crucifix is up, his hands shaking with the effort, on the weak motor.
@export var crucifix_held: RumbleSustain = RumbleSustain.new(0.35, 0.0, 0.6, 3.0, 0.4)


## The share of Struggle's level for a press at progress towards breaking free, from 0 to 1.
func struggle_share(progress: float) -> float:
	var kept: float = 0.0 if is_nan(progress) else clampf(progress, 0.0, 1.0)
	return lerpf(struggle_start_share, 1.0, kept)


## The pulse of a landing share of the way from the shortest PlayerSounds hears, at 0.
func landing_at(share: float) -> RumblePulse:
	var kept: float = 0.0 if is_nan(share) else clampf(share, 0.0, 1.0)
	return landing.blended_with(hard_landing, pow(kept, landing_growth))
