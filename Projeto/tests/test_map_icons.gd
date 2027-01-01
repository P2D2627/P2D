extends "res://tests/support/map_test.gd"

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const MapEnemies := preload("res://scenes/screens/level_map/map_enemies.gd")
const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")
const MapIconLayer := preload("res://scenes/screens/level_map/map_icon_layer.gd")
const MapMark := preload("res://scenes/screens/level_map/map_mark.gd")
const MapMarks := preload("res://scenes/screens/level_map/map_marks.gd")
const GateCheckpoint = preload("res://scenes/objects/gates/gate_checkpoint.gd")
const ICONS_FOLDER: String = "res://scenes/screens/level_map/icons"
const OFFERS_ANSWERED: Array[StringName] = [
	&"velvet_met", &"answered_asmodeus_offer", &"answered_asmodeus_second_offer",
]
const BESIDE_THE_DOG: float = 240.0
const CLOSE: float = 0.01
const BIGGEST_STEP: float = 0.25
const SETTLE_FRAMES: int = 60
const MOVED_FRAMES: int = 3
const WALL_HALF_WIDTH: float = 8.0
const WALL_HEIGHT: float = 1200.0
const SAME_DOT: float = 2.0
const A_SOURCE: StringName = &"test_map_icons"


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_every_icon_has_a_name_and_a_shape())
	var main: Node = await main_in_the_level(OFFERS_ANSWERED)
	put_a_stand_in((level_in(main) as Level).player)
	_keep_the_dogs_calm(main)
	results.append(_the_level_gives_the_icons(main))
	results.append(await _an_icon_waits_for_its_cell(main))
	results.append(await _a_gate_turns_when_it_opens(main))
	results.append(await _a_statue_lights_up(main))
	results.append(await _a_save_shows_once_reached(main))
	results.append(await _velvet_walks_on_the_map(main))
	results.append(await _the_dots_are_the_dogs_he_sees(main))
	results.append(await _the_big_map_has_the_same_dogs(main))
	results.append(await _a_wall_hides_the_dot_with_the_dog(main))
	results.append(await _show_hidden_stays_on_the_screen(main))
	results.append(await _a_gate_that_is_a_checkpoint_shows_a_star(main))
	results.append(_the_same_level_again_gives_the_same_icons(main))
	await remove_main(main)
	finish(results)


func _every_icon_has_a_name_and_a_shape() -> bool:
	var icons: int = 0
	var wrong: PackedStringArray = []
	for file: String in DirAccess.get_files_at(ICONS_FOLDER):
		var icon: MapIcon = load(ICONS_FOLDER.path_join(file)) as MapIcon
		icons += 1
		if icon == null or icon.label.is_empty() or icon.layers.is_empty():
			wrong.append(file)
			continue
		for layer: MapIconLayer in icon.layers:
			if layer.line_width <= 0.0 and Geometry2D.triangulate_polygon(layer.get_shape()).is_empty():
				wrong.append("%s, layer %d" % [file, icon.layers.find(layer)])
	return report(icons == 11 and wrong.is_empty(), "%d icons, each with a name and shapes that fill; wrong: %s" % [icons, wrong])


func _the_level_gives_the_icons(main: Node) -> bool:
	var counts: Dictionary[String, int] = {}
	for mark: MapMark in _marks_of(main).get_children():
		counts[mark.icon.label] = counts.get(mark.icon.label, 0) + 1
	var gates: int = _count_of(main, "Gate")
	var statues: int = _count_of(main, "GateUnlocker")
	var saves: int = _count_of(main, "SavePoint")
	var expected: Dictionary[String, int] = {"Closed gate": gates, "Open gate": gates, "Gate statue": statues,
			"Lit statue": statues, "Saved here": saves, "Asmodeus": 1, "Velvet": 1}
	return report(mini(gates, mini(statues, saves)) > 0 and counts == expected,
			"level 1 gives %s (expected %s)" % [counts, expected])


func _an_icon_waits_for_its_cell(main: Node) -> bool:
	var gate: Gate = _first_of(main, "Gate") as Gate
	var marks: MapMarks = _marks_of(main)
	var spot: MapMarks.Spot = _spot_of(marks, gate)
	var at: Vector2 = gate.shut_rect().get_center()
	var before: bool = marks.seen_icons().has(marks.gate_shut)
	await bring_him_to(main, at + Vector2(200.0, 60.0))
	await wait_until(func() -> bool: return not map_of(main).get_painted().is_moving())
	await wait_frames(2)
	var shown: bool = spot.first.visible and not spot.then.visible
	var off: float = (spot.first.position - (map_of(main).place_of(at) - map_of(main).man_place())
			* float(uniform(minimap_of(main), &"cell_size"))).length()
	return report(not before and shown and marks.seen_icons().has(marks.gate_shut) and off < 1.0,
			"a gate he has not found is off the map %s; once he comes near it shows %s, %.2f px from its place"
			% [not before, shown, off])


func _a_gate_turns_when_it_opens(main: Node) -> bool:
	var gate: Gate = _first_of(main, "Gate") as Gate
	var spot: MapMarks.Spot = _spot_of(_marks_of(main), gate)
	gate.unlock()
	var biggest: float = 0.0
	var frames: int = 0
	while spot.turn < 1.0 and frames < MAX_FRAMES:
		var before: float = spot.turn
		await process_frame
		biggest = maxf(biggest, spot.turn - before)
		frames += 1
	await wait_frames(2)
	return report(spot.then.visible and not spot.first.visible and frames > 5 and biggest < BIGGEST_STEP,
			"an unlocked gate turns into an open one over %d frames, by %.2f at most in one: open %s, closed %s"
			% [frames, biggest, spot.then.visible, spot.first.visible])


func _a_statue_lights_up(main: Node) -> bool:
	var statue: GateUnlocker = _first_of(main, "GateUnlocker") as GateUnlocker
	var spot: MapMarks.Spot = _spot_of(_marks_of(main), statue)
	await show_to_him(map_of(main), statue.global_position + HALF_A_TILE)
	var unlit: bool = spot.get_icon() != null and spot.get_icon() == statue.map_icon
	statue.open_as_before()
	await wait_until(func() -> bool: return spot.turn >= 1.0)
	var lit: bool = spot.get_icon() != null and spot.get_icon() == statue.map_icon_lit
	return report(unlit and lit and statue.map_icon != statue.map_icon_lit,
			"a statue is %s unlit, then lit %s" % [unlit, lit])


func _a_save_shows_once_reached(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var marks: MapMarks = _marks_of(main)
	var save: SavePoint = null
	for node: Node in get_nodes_in_group(SavePoint.GROUP):
		if level.is_ancestor_of(node) and not (node as SavePoint).is_reached():
			save = node as SavePoint
	var spot: MapMarks.Spot = _spot_of(marks, save)
	await show_to_him(map_of(main), save.respawn.global_position + HALF_A_TILE)
	var before: bool = spot.get_icon() != null
	(root.get_node(^"GameState") as GameProgress).mark_event(save.event)
	await wait_until(func() -> bool: return spot.turn >= 1.0)
	return report(not before and spot.get_icon() == marks.saved,
			"a save he has not reached shows %s, and once reached %s" % [before, spot.get_icon() == marks.saved])


func _velvet_walks_on_the_map(main: Node) -> bool:
	var velvet: TutorialDemon = _first_of(main, "TutorialDemon") as TutorialDemon
	var spot: MapMarks.Spot = _spot_of(_marks_of(main), velvet)
	await bring_him_to(main, velvet.global_position + Vector2(400.0, -4.0))
	var least: float = INF
	var most: float = -INF
	var off: float = 0.0
	for _frame: int in 240:
		await process_frame
		least = minf(least, spot.place.x)
		most = maxf(most, spot.place.x)
		off = maxf(off, absf(spot.place.x - map_of(main).place_of(velvet.get_figure().global_position).x))
	return report(most - least > 1.0 and off < 0.1 and spot.first.visible,
			"Velvet strolls %.1f cells on the map, %.2f from where she is at most" % [most - least, off])


func _the_dots_are_the_dogs_he_sees(main: Node) -> bool:
	var enemies: MapEnemies = _enemies_of(main)
	var demon: Demon = _dog_in_the_open(main)
	var far: int = enemies.get_dots().size()
	await bring_him_to(main, demon.global_position + Vector2(BESIDE_THE_DOG * _open_side(main, demon), -4.0))
	var came: bool = await wait_until(func() -> bool: return _reveal_of(demon).get_opacity() >= 1.0 and not enemies.get_dots().is_empty())
	await wait_frames(20)
	var expected: int = _dogs_he_sees(main).size()
	var off: float = _furthest_dot(main)
	return report(far == 0 and came and expected > 0 and enemies.get_dots().size() == expected and off < SAME_DOT,
			"away from the dogs there are %d dots; by one, %d dots for %d dogs he sees, %.2f px off at most"
			% [far, enemies.get_dots().size(), expected, off])


func _the_big_map_has_the_same_dogs(main: Node) -> bool:
	var big_map: BigMap = main.get_node(^"%BigMap") as BigMap
	var small: float = uniform(minimap_of(main), &"cell_size")
	await tap(KEY_M)
	await wait_until(func() -> bool: return big_map.get_growth() >= 1.0)
	await wait_frames(MOVED_FRAMES)
	var big: float = uniform(minimap_of(main), &"cell_size")
	var expected: int = _dogs_he_sees(main).size()
	var dots: int = _enemies_of(main).get_dots().size()
	var off: float = _furthest_dot(main)
	var names: PackedStringArray = big_map.get_legend().get_names()
	await tap(KEY_M)
	await wait_until(func() -> bool: return not big_map.visible)
	await process_frame
	return report(big > small and expected > 0 and dots == expected and off < SAME_DOT and names.count("Dog") == 1,
			"the big map, with cells of %.1f px, has %d dots for %d dogs he sees, %.2f px off at most; the legend is %s"
			% [big, dots, expected, off, names])


func _a_wall_hides_the_dot_with_the_dog(main: Node) -> bool:
	var demon: Demon = _dog_in_the_open(main)
	var reveal: SightReveal = _reveal_of(demon)
	var player: Player = (level_in(main) as Level).player
	demon.set_physics_process(false)
	await bring_him_to(main, demon.global_position + Vector2(BESIDE_THE_DOG * _open_side(main, demon), -4.0))
	await wait_frames(SETTLE_FRAMES)
	await wait_until(func() -> bool: return _dot_of(main, demon) >= 1.0)
	var before: float = _dot_of(main, demon)
	var middle: float = (player.global_position.x + demon.global_position.x) / 2.0
	var wall: StaticBody2D = make_wall(middle - WALL_HALF_WIDTH, middle + WALL_HALF_WIDTH,
			demon.global_position.y - WALL_HEIGHT, demon.global_position.y)
	var biggest: float = 0.0
	var off: float = 0.0
	var last: float = before
	var frames: int = 0
	while last > 0.0 and frames < MAX_FRAMES:
		await process_frame
		var now: float = _dot_of(main, demon)
		off = maxf(off, absf(now - reveal.get_opacity()))
		biggest = maxf(biggest, last - now)
		last = now
		frames += 1
	var gone: bool = last == 0.0 and reveal.get_opacity() == 0.0
	wall.queue_free()
	var back: bool = await wait_until(func() -> bool: return _dot_of(main, demon) >= 1.0)
	demon.set_physics_process(true)
	return report(before == 1.0 and gone and biggest < BIGGEST_STEP and off < CLOSE and back,
			("a wall between them takes the dot from %.2f to %.2f in %d frames, by %.2f at most in one and %.3f from "
			+ "the dog's own opacity; without the wall it is back %s") % [before, last, frames, biggest, off, back])


func _show_hidden_stays_on_the_screen(main: Node) -> bool:
	var was: bool = settings.is_show_hidden_on()
	var demon: Demon = _dog_in_the_open(main)
	settings.set_show_hidden(true)
	await wait_frames(SETTLE_FRAMES)
	var before: float = _dot_of(main, demon)
	demon.process_mode = Node.PROCESS_MODE_DISABLED
	var home: Vector2 = demon.global_position
	var up: float = 0.0
	while demon.is_on_screen() and up < WALL_HEIGHT:
		up += 1.0
		demon.global_position = home + Vector2.UP * up
	await wait_frames(MOVED_FRAMES)
	var biggest: float = 0.0
	var last: float = _dot_of(main, demon)
	var frames: int = 0
	while last > 0.0 and frames < MAX_FRAMES:
		await process_frame
		var now: float = _dot_of(main, demon)
		biggest = maxf(biggest, last - now)
		last = now
		frames += 1
	var drawn: float = _reveal_of(demon).get_opacity()
	demon.global_position = home
	demon.process_mode = Node.PROCESS_MODE_INHERIT
	settings.set_show_hidden(was)
	return report(before == 1.0 and last == 0.0 and drawn == 1.0 and frames > 3 and biggest < BIGGEST_STEP,
			("with Show Hidden a dog %.0f px up, off the screen, is still drawn (%.2f), and its dot goes from %.2f to "
			+ "%.2f over %d frames, by %.2f at most in one") % [up, drawn, before, last, frames, biggest])


## In Easy, the gate he has passed (the checkpoint) wears a star over its icon; in Normal none does.
func _a_gate_that_is_a_checkpoint_shows_a_star(main: Node) -> bool:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	var was: GameProgress.Difficulty = progress.difficulty
	var level: Level = level_in(main) as Level
	var marks: MapMarks = _marks_of(main)
	var gate: Gate = _first_of(main, "Gate") as Gate
	var id: StringName = GateCheckpoint.id_of(gate, level)
	progress.difficulty = GameProgress.Difficulty.NORMAL
	marks.follow(map_of(main), level.find_children("*", "", true, false))
	var none_in_normal: bool = _star_of(marks, gate) == null
	progress.difficulty = GameProgress.Difficulty.EASY
	marks.follow(map_of(main), level.find_children("*", "", true, false))
	var star: MapMarks.Spot = _star_of(marks, gate)
	var before: bool = star != null and star.get_icon() == null
	progress.mark_event(id)
	await show_to_him(map_of(main), gate.shut_rect().get_center())
	await wait_until(func() -> bool: return star != null and star.turn >= 1.0)
	var lit: bool = star != null and star.get_icon() == marks.saved
	progress.forget_event(id)
	progress.difficulty = was
	marks.follow(map_of(main), level.find_children("*", "", true, false))
	return report(none_in_normal and before and lit,
			"a gate shows no star in Normal %s; in Easy it has none before it is a checkpoint %s and a star after %s"
			% [none_in_normal, before, lit])


func _star_of(marks: MapMarks, gate: Gate) -> MapMarks.Spot:
	for spot: MapMarks.Spot in marks.get(&"_spots"):
		if spot.node == gate and spot.then == null:
			continue
		if spot.node == gate and spot.first == null:
			return spot
	return null


func _the_same_level_again_gives_the_same_icons(main: Node) -> bool:
	var marks: MapMarks = _marks_of(main)
	var before: int = marks.get_child_count()
	map_of(main).follow(level_in(main) as Level)
	var again: int = marks.get_child_count()
	map_of(main).let_go()
	var gone: int = marks.get_child_count()
	return report(before > 0 and again == before and gone == 0 and _enemies_of(main).get_dots().is_empty(),
			"opened again it has %d icons (expected %d), and none once the level goes: %d" % [again, before, gone])


func _marks_of(main: Node) -> MapMarks:
	return minimap_of(main).get_node(^"%Marks") as MapMarks


func _enemies_of(main: Node) -> MapEnemies:
	return minimap_of(main).get_node(^"%Enemies") as MapEnemies


func _count_of(main: Node, type: String) -> int:
	return level_in(main).find_children("*", type, true, false).size()


func _first_of(main: Node, type: String) -> Node:
	return level_in(main).find_children("*", type, true, false)[0]


func _spot_of(marks: MapMarks, node: Node2D) -> MapMarks.Spot:
	for spot: MapMarks.Spot in marks.get(&"_spots"):
		if spot.node == node:
			return spot
	return null


func _reveal_of(demon: Demon) -> SightReveal:
	for child: Node in demon.get_children():
		if child is SightReveal:
			return child as SightReveal
	return null


func _dog_in_the_open(main: Node) -> Demon:
	for node: Node in level_in(main).find_children("*", "Demon", true, false):
		if _open_side(main, node as Demon) != 0.0:
			return node as Demon
	return null


func _open_side(main: Node, demon: Demon) -> float:
	for side: float in [-1.0, 1.0]:
		var clear: bool = true
		for share: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2]:
			var spot: Vector2 = demon.get_box_center() + Vector2(BESIDE_THE_DOG * side * share, 0.0)
			clear = clear and _is_open(main, spot) and not _is_open(main, spot + Vector2(0.0, 2.0 * demon.get_half_size().y))
		if clear:
			return side
	return 0.0


func _is_open(main: Node, point: Vector2) -> bool:
	var discovery: MapDiscovery = map_of(main).get_discovery()
	var cell: Vector2i = Vector2i(map_of(main).place_of(point).floor())
	return (Rect2i(Vector2i.ZERO, discovery.size).has_point(cell)
			and discovery.is_open_at(cell.y * discovery.size.x + cell.x))


func _dogs_he_sees(main: Node) -> Array[Demon]:
	var dogs: Array[Demon] = []
	for node: Node in level_in(main).find_children("*", "Demon", true, false):
		var dog: Demon = node as Demon
		if _reveal_of(dog).get_opacity() > 0.0 and dog.is_on_screen():
			dogs.append(dog)
	return dogs


func _furthest_dot(main: Node) -> float:
	var furthest: float = 0.0
	for dog: Demon in _dogs_he_sees(main):
		var at: Vector2 = ((map_of(main).place_of(dog.get_box_center()) - map_of(main).man_place())
				* float(uniform(minimap_of(main), &"cell_size")))
		furthest = maxf(furthest, _nearest_dot(_enemies_of(main), at))
	return furthest


func _nearest_dot(enemies: MapEnemies, at: Vector2) -> float:
	var nearest: float = INF
	for dot: Vector3 in enemies.get_dots():
		nearest = minf(nearest, at.distance_to(Vector2(dot.x, dot.y)))
	return nearest


func _dot_of(main: Node, demon: Demon) -> float:
	var at: Vector2 = ((map_of(main).place_of(demon.get_box_center()) - map_of(main).man_place())
			* float(uniform(minimap_of(main), &"cell_size")))
	for dot: Vector3 in _enemies_of(main).get_dots():
		if at.distance_to(Vector2(dot.x, dot.y)) < SAME_DOT:
			return dot.z
	return 0.0


func _keep_the_dogs_calm(main: Node) -> void:
	for node: Node in level_in(main).find_children("*", "Demon", true, false):
		(node as Demon).keep_from_noticing(A_SOURCE)
