class_name FixedFramingStats
extends Resource
## How FixedFraming frames the man: one zoom.

@export_group("Framing")
@export_range(1.0, 2.5, 0.01) var zoom_level: float = 1.4
## How far under the screen's centre the man's middle sits when he stands.
@export_range(0.0, 0.4, 0.01) var below_centre: float = 0.25
## How close to the screen's edges his body may ever come, as a share of the screen.
@export_range(0.0, 0.45, 0.01) var edge_margin: float = 0.1

@export_group("Dead Zone")
## How far he moves to either side, in px of the world, before the screen follows.
@export_range(0.0, 200.0, 1.0, "suffix:px") var dead_zone_across: float = 28.0
## In the air, how far above where the screen frames him he may go before it follows: a whole jump.
@export_range(0.0, 100.0, 1.0, "suffix:px") var jump_room: float = 8.0
## In the air, how far below where the screen frames him he may go before it follows.
@export_range(0.0, 300.0, 1.0, "suffix:px") var dead_zone_down: float = 40.0

@export_group("Follow")
## How fast the screen closes on where it should be, per second: a critically damped spring.
@export_range(0.5, 30.0, 0.1, "suffix:1/s") var follow_sharpness: float = 8.0
## The screen never moves faster than this, in px/s: the zones camera's Zone Change Speed.
@export_range(100.0, 10000.0, 10.0, "suffix:px/s") var max_speed: float = 2000.0
## How fast the zoom eases to Zoom Level after a switch, per second, on a log scale.
@export_range(0.5, 20.0, 0.1, "suffix:1/s") var zoom_sharpness: float = 2.5

@export_group("Look Ahead")
## How far the screen leads to the side he runs, as a share of its width.
@export_range(0.0, 0.3, 0.01) var look_ahead: float = 0.05
## Above this speed across he counts as running, in px/s.
@export_range(0.0, 1000.0, 10.0, "suffix:px/s") var look_ahead_speed: float = 100.0
@export_range(0.5, 20.0, 0.1, "suffix:1/s") var look_ahead_sharpness: float = 3.0

@export_group("Look Down")
## After falling this long, in s, the screen shows what is under him.
@export_range(0.0, 2.0, 0.01, "suffix:s") var fall_delay: float = 0.35
## Where his middle sits while he falls, as a share of the screen's height under the centre.
@export_range(-0.4, 0.4, 0.01) var fall_below_centre: float = -0.15
@export_range(0.5, 30.0, 0.1, "suffix:1/s") var look_down_sharpness: float = 7.0

@export_group("Peek")
## The deepest floor under an edge the screen comes down to show, in tiles; 0 never peeks.
@export_range(0, 30, 1, "suffix:tiles") var peek_depth: int = 0
## How close to an edge he must stand, facing it, for the screen to peek over it, in tiles.
@export_range(0, 10, 1, "suffix:tiles") var peek_edge: int = 3
## How far past the edge it looks for the floor he would land on, in tiles: a running jump's reach.
@export_range(1, 20, 1, "suffix:tiles") var peek_across: int = 10
## How much under that floor the screen shows, in px.
@export_range(0.0, 300.0, 1.0, "suffix:px") var peek_margin: float = 48.0
## While peeking, how far out the zoom may go to show his jump up and the floor below together.
@export_range(0.5, 2.5, 0.01) var peek_zoom: float = 1.0
@export_range(0.5, 20.0, 0.1, "suffix:1/s") var peek_sharpness: float = 4.0
@export_group("Map")
## How far past the outermost open cell he can reach the screen may show, in tiles.
@export_range(0, 20, 1, "suffix:tiles") var map_margin: int = 2
## The widest open space across, in tiles, between rock on both sides of his middle.
@export_range(0, 20, 1, "suffix:tiles") var chimney_width: int = 6
## How many rows, in tiles, that narrow space must run up and down for a chimney.
@export_range(1, 30, 1, "suffix:tiles") var chimney_height: int = 6
