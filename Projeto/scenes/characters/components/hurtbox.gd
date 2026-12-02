class_name Hurtbox
extends Area2D

## What takes damage, such as the man.

## Hit by hitbox this physics frame.
signal hit_received(hitbox: Hitbox)

## The Hitboxes it overlaps, kept up to date by area_entered and area_exited.
var _overlapping: Array[Hitbox] = []
## Physics frames left in which no hit lands, but one that pierces a pierceable invulnerability.
var _invulnerable_frames_left: int = 0
## Of those, the frames left in which no hit lands at all, not even one that pierces.
var _unpierceable_frames_left: int = 0
## True while its owner keeps it closed: no hit lands.
var _closed: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


## The hits land first and the invulnerability runs down after them.
func _physics_process(_delta: float) -> void:
	for i: int in range(_overlapping.size() - 1, -1, -1):
		if not is_instance_valid(_overlapping[i]):
			_overlapping.remove_at(i)
			continue
		var hitbox: Hitbox = _overlapping[i]
		if _lets_in(hitbox) and hitbox.can_land_on(self):
			hitbox.land_on(self)
			hit_received.emit(hitbox)
	if _invulnerable_frames_left > 0:
		_invulnerable_frames_left -= 1
	if _unpierceable_frames_left > 0:
		_unpierceable_frames_left -= 1


## No hit lands for the next seconds, in whole physics frames.
func start_invulnerability(seconds: float, pierceable: bool = false) -> void:
	var frames: int = roundi(seconds * Engine.physics_ticks_per_second)
	_invulnerable_frames_left = maxi(_invulnerable_frames_left, frames)
	if not pierceable:
		_unpierceable_frames_left = maxi(_unpierceable_frames_left, frames)


func is_invulnerable() -> bool:
	return _invulnerable_frames_left > 0


## Closed, no hit lands until it is opened again; it does not count as invulnerable meanwhile.
func set_closed(closed: bool) -> void:
	_closed = closed


## True while closed with set_closed().
func is_closed() -> bool:
	return _closed


## True while a hit can land: neither invulnerable nor closed.
func takes_hits() -> bool:
	return not _closed and not is_invulnerable()


## True while a hit that pierces invulnerability can land: not closed, and invulnerable, if at all.
func can_be_pierced() -> bool:
	return not _closed and _unpierceable_frames_left == 0


## True while hitbox can land now: as any hit.
func _lets_in(hitbox: Hitbox) -> bool:
	return takes_hits() or (hitbox.pierces_invulnerability and can_be_pierced()) \
			or (hitbox.pierces_any_invulnerability and not _closed)


func _on_area_entered(area: Area2D) -> void:
	var hitbox: Hitbox = area as Hitbox
	if hitbox != null and not _overlapping.has(hitbox):
		_overlapping.append(hitbox)


func _on_area_exited(area: Area2D) -> void:
	var hitbox: Hitbox = area as Hitbox
	if hitbox != null:
		_overlapping.erase(hitbox)
