class_name CameraShakeStats
extends Resource

## How the screen shakes after an impact (ShakeTrauma).

## The farthest the screen moves from where the camera puts it, to each side and up and down.
@export_range(0.0, 64.0, 1.0, "suffix:px") var max_offset: float = 32.0
## How much trauma goes away each second.
@export_range(2.0, 10.0, 0.1, "suffix:1/s") var decay: float = 2.0
## The shake is the trauma to this power.
@export_range(1.0, 4.0, 0.1) var exponent: float = 2.0
## How fast the screen trembles.
@export_range(1.0, 40.0, 0.5) var speed: float = 10.0
