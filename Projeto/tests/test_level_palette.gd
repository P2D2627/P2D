# Checks the levels' palettes: level 1's gives the colours that were written in the code, and level 2's its own.
extends "res://tests/support/base_test.gd"

const GLUTTONY_PATH: String = "res://scenes/levels/palette/gluttony_palette.tres"
const LEVEL1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const LEVEL1_BACKGROUND: String = "141218"
## How far each colour may be from the one it replaced, in any channel: 16 of 255.
const TOLERANCE: float = 16.0 / 255.0
## The colours the code had, before the palette.
const BEFORE: Dictionary[StringName, Color] = {
	&"background": Color(30.0 / 255.0, 18.0 / 255.0, 24.0 / 255.0), &"outline": Color(0.1, 0.05, 0.09),
	&"haze": Color(0.22, 0.15, 0.21), &"depth": Color(0.6, 0.48, 0.54), &"wine": Color(0.3, 0.05, 0.18),
	&"deep": Color(0.62, 0.1, 0.42), &"fire": Color(1.0, 0.36, 0.78), &"peach": Color(1.0, 0.84, 0.76),
	&"white": Color(1.0, 0.97, 0.92), &"background_fire": Color(0.85, 0.75, 0.85),
	&"lightning": Color(1.0, 0.45, 0.82), &"dust": Color(1.0, 0.85, 0.92), &"puff": Color(0.66, 0.58, 0.66),
	&"debris": Color(0.5, 0.4, 0.45), &"smoke": Color(0.42, 0.18, 0.36),
}


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_level_1_keeps_its_colours())
	results.append(_level_1_keeps_its_approved_background())
	results.append(_level_2_takes_its_ramp())
	results.append(_a_level_without_one_takes_level_1_s())
	var passed: bool = results.all(func(one: bool) -> bool: return one)
	quit(0 if passed else 1)


func _level_1_keeps_its_colours() -> bool:
	var palette: LevelPalette = LevelPalette.lust()
	var off: Array[String] = []
	var most: float = 0.0
	for name: StringName in BEFORE:
		var now: Color = palette.pick(name)
		var was: Color = BEFORE[name]
		var distance: float = maxf(absf(now.r - was.r), maxf(absf(now.g - was.g), absf(now.b - was.b)))
		most = maxf(most, distance)
		if distance > TOLERANCE:
			off.append("%s %s (was %s)" % [name, now, was])
	return _report(off.is_empty(), "Level 1's palette: %d colours, at most %d of 255 from the code's, off %s"
			% [BEFORE.size(), roundi(most * 255.0), off])


func _level_1_keeps_its_approved_background() -> bool:
	var lust: Color = LevelPalette.lust().pick(&"background")
	var gluttony: LevelPalette = load(GLUTTONY_PATH) as LevelPalette
	var from_ramp: Color = gluttony.color_at(gluttony.background_at.x)
	var grey := Color(gluttony.background_at.y, gluttony.background_at.y, gluttony.background_at.y)
	var ramp_kept: bool = gluttony.pick(&"background").is_equal_approx(from_ramp.lerp(grey, gluttony.background_at.z))
	return _report(lust.to_html(false) == LEVEL1_BACKGROUND and ramp_kept,
			"Level 1's background is #%s (#%s); level 2's still comes from its ramp %s"
			% [lust.to_html(false), LEVEL1_BACKGROUND, ramp_kept])


## The same points on the orange ramp: the fire is warm (more red than blue), the warm whites stay.
func _level_2_takes_its_ramp() -> bool:
	var gluttony: LevelPalette = load(GLUTTONY_PATH) as LevelPalette
	var fire: Color = gluttony.pick(&"fire")
	var lust_fire: Color = LevelPalette.lust().pick(&"fire")
	var warm: bool = fire.r > fire.b and fire.g > fire.b and not fire.is_equal_approx(lust_fire)
	var same_whites: bool = (gluttony.pick(&"peach").is_equal_approx(LevelPalette.lust().pick(&"peach"))
			and gluttony.pick(&"white").is_equal_approx(LevelPalette.lust().pick(&"white")))
	return _report(warm and same_whites, "Level 2's palette: its fire %s is orange %s; the warm whites stay %s"
			% [fire, warm, same_whites])


func _a_level_without_one_takes_level_1_s() -> bool:
	var level: Level = (load(LEVEL1_PATH) as PackedScene).instantiate() as Level
	var child := Node.new()
	level.add_child(child)
	var found: LevelPalette = LevelPalette.of(child)
	var alone := Node.new()
	var outside: LevelPalette = LevelPalette.of(alone)
	alone.free()
	level.free()
	return _report(found == LevelPalette.lust() and outside == LevelPalette.lust(),
			"Without a palette, in level 1 or out of any level: level 1's %s" % (found == LevelPalette.lust()))


func _report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed
