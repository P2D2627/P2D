extends SceneTree

const DrawOrder := preload("res://tests/support/draw_order.gd")
const MenuTest := preload("res://tests/support/menu_test.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const SETUP_FRAMES: int = 10
const OPAQUE: float = 0.5
const FAINT: float = 0.1
const MARGIN: int = 32
const ROWS: int = 56
const FOOT_BAND: float = 24.0
const MAN_STEP: int = 2
const TAG: String = "HZ| "
const KINDS: Array[String] = ["floor", "wall, rock on the left", "wall, rock on the right", "other"]
const TAG_CONTACT: String = "HC| "
const TOUCH_DEPTH: float = 1.0
const CONTACT_STEP: float = 4.0
const CONTACT_PAD: int = 48
const CONTACT_BELOW: int = 8
const OUTLINE_STEP: int = 3
const FAR: float = 1e20
const FIELD_CHECKS: int = 200
const FALL_FRAMES: Array[int] = [PlayerAnimation.FALL_FRAME, PlayerAnimation.FAST_FALL_FRAME]
const BRAMBLE_SHAPE_PATH: NodePath = ^"BrambleHurtbox/BrambleHurtboxShape"
const TOUCH_ENV: String = "PROBE_TOUCH"
const LEVEL_ENV: String = "PROBE_LEVEL"
const PROFILE_BAND: float = 12.0
const PROFILE_BANDS: int = 8
const PROFILE_ANIMATIONS: Array[StringName] = [PlayerAnimation.WALK, PlayerAnimation.JUMP, PlayerAnimation.WALL_SLIDE]
const FRAME_VALUES: int = 8
const MOSTLY: float = 0.5
const FIELD_CHECK_STRIDE: int = 7919

var _images: Dictionary[String, Image] = {}
var _outlines: Dictionary[String, PackedVector2Array] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var given: String = OS.get_environment(LEVEL_ENV)
	var level_path: String = LEVEL_PATH if given.is_empty() else given
	var level: Node = (load(level_path) as PackedScene).instantiate()
	root.add_child(level)
	for _frame: int in SETUP_FRAMES:
		await process_frame
	var tiles := level.get_node(^"Tiles") as TileMapLayer
	var covers: Array[Cover] = []
	for node: Node in level.get_node(^"Art").find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture != null and sprite.is_visible_in_tree():
			covers.append(Cover.new(sprite, _image_of(sprite.texture)))
	var strips: Array[LethalSpikes] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		var strip := node as LethalSpikes
		if strip != null and strip.art != null:
			strips.append(strip)
	if strips.is_empty():
		push_error("measure_hazard_hitboxes: no strip of lethal spikes with art in %s" % level_path)
		quit(1)
		return
	print(TAG + "%s: %d strips of lethal spikes with art, %d other hazards, %d pieces of rock art"
			% [level_path.get_file(), strips.size(), get_nodes_in_group(Hazard.GROUP).size(), covers.size()])
	_report_art(strips[0])
	print(TAG + "strip | kind | tiles | brambles | kill px | rock drawn over | kill in the open px2 | open from the top px"
			+ " (columns) | open from an end px | seen bramble top over the kill top px: median, least"
			+ " | seen bramble past the kill's ends px: left, right | seen bramble outside the kill %")
	var tallies: Dictionary[String, Tally] = {}
	var rows: Array[Row] = []
	for strip: LethalSpikes in strips:
		var row: Row = _measure(strip, covers, tiles)
		rows.append(row)
		if not tallies.has(row.kind):
			tallies[row.kind] = Tally.new()
		tallies[row.kind].add(row)
		print(TAG + "%s | %s | %d | %d | %.0f x %.0f | %s | %d | %d (%d) | %d | %.0f, %.0f | %.0f, %.0f | %.0f"
				% [strip.name, row.kind, strip.width_tiles, strip.get_brambles().size(), row.kill_size.x,
				row.kill_size.y, row.rock_over, row.kill_air, row.air_top, row.air_top_columns, row.air_side,
				row.spare_median, row.spare_least, row.past_left, row.past_right,
				100.0 * row.seen_outside / maxi(row.seen_cells, 1)])
	for kind: String in KINDS:
		if tallies.has(kind):
			print(TAG + "SUM %s: %s" % [kind, tallies[kind].summary()])
	var player := level.get_node(^"Player") as Player
	_report_man(player)
	_report_contact(strips, rows, player, tiles)
	level.queue_free()
	await process_frame
	OS.delay_msec(MenuTest.AUDIO_SETTLE_MS)
	for _frame: int in MenuTest.AUDIO_SETTLE_FRAMES:
		await process_frame
	quit(0)


func _report_art(strip: LethalSpikes) -> void:
	var image: Image = _image_of(strip.art)
	var size: Vector2i = image.get_size()
	var opaque: int = 0
	var faint: int = 0
	var from := Vector2i(size.x, size.y)
	var to := Vector2i(-1, -1)
	for y: int in size.y:
		for x: int in size.x:
			var alpha: float = image.get_pixel(x, y).a
			if alpha >= OPAQUE:
				opaque += 1
				from = Vector2i(mini(from.x, x), mini(from.y, y))
				to = Vector2i(maxi(to.x, x), maxi(to.y, y))
			elif alpha >= FAINT:
				faint += 1
	var drawn: float = strip.tooth_height / size.y
	var area: float = float(size.x * size.y)
	print(TAG + ("Art %s: %d x %d px (the texture says %d x %d), drawn %.0f px tall on average, %.3f px a source px;"
			+ " opaque (alpha >= %.1f) %.1f %% of the rectangle, faint (%.1f to %.1f) %.1f %%;"
			+ " empty edges as drawn, px: left %.1f, right %.1f, top %.1f, bottom %.1f; sway at rest +-%.1f px at the top")
			% [strip.art.resource_path.get_file(), size.x, size.y, strip.art.get_width(), strip.art.get_height(),
			strip.tooth_height, drawn, OPAQUE, 100.0 * opaque / area, FAINT, OPAQUE, 100.0 * faint / area,
			from.x * drawn, (size.x - 1 - to.x) * drawn, from.y * drawn, (size.y - 1 - to.y) * drawn,
			strip.motion_stats.sway_amplitude])


func _measure(strip: LethalSpikes, covers: Array[Cover], tiles: TileMapLayer) -> Row:
	var row := Row.new()
	var turn: float = wrapf(strip.global_rotation, -PI, PI)
	row.kind = KINDS[3]
	if is_zero_approx(turn):
		row.kind = KINDS[0]
	elif is_equal_approx(turn, PI / 2.0):
		row.kind = KINDS[1]
	elif is_equal_approx(turn, -PI / 2.0):
		row.kind = KINDS[2]
	var kill: Rect2 = _part_of(strip, ^"Shape")
	row.kill_size = kill.size
	row.tips = _part_of(strip, ^"Tips")
	var half: float = strip.width_tiles * LethalSpikes.TILE / 2.0
	var left: float = -half - MARGIN
	var columns: int = roundi(2.0 * half) + 2 * MARGIN
	var to_world: Transform2D = strip.get_global_transform()
	var reach: Rect2 = to_world * Rect2(left, -ROWS, columns, ROWS)
	var near: Array[Cover] = []
	for cover: Cover in covers:
		if cover.bounds.intersects(reach):
			near.append(cover)
	row.rock_over = DrawOrder.drawn_over(tiles, strip)
	var art: PackedByteArray = _bramble_cells(strip, left, columns)
	var seen := PackedByteArray()
	seen.resize(columns * ROWS)
	var air := PackedByteArray()
	air.resize(columns * ROWS)
	var seen_from: int = columns
	var seen_to: int = -1
	for line: int in ROWS:
		for column: int in columns:
			var at := Vector2(left + column + 0.5, -(line + 0.5))
			var index: int = line * columns + column
			var in_kill: bool = kill.has_point(at)
			var drawn: bool = art[index] == 1
			if not drawn and not in_kill:
				continue
			var rock: bool = _rock_at(to_world * at, near, tiles)
			var shown: bool = drawn and not (row.rock_over and rock)
			if shown:
				seen[index] = 1
				row.seen_cells += 1
				seen_from = mini(seen_from, column)
				seen_to = maxi(seen_to, column)
				if not in_kill:
					row.seen_outside += 1
			if not in_kill:
				continue
			row.kill_cells += 1
			if shown:
				row.kill_seen += 1
			elif rock:
				row.kill_rock += 1
			else:
				row.kill_air += 1
				air[index] = 1
	var first: int = ceili(kill.position.x - left - 0.5)
	var last: int = ceili(kill.end.x - left - 0.5) - 1
	var top: int = floori(-kill.position.y - 0.5)
	var bottom: int = maxi(floori(-kill.end.y - 0.5) + 1, 0)
	var spare: Array[float] = []
	for column: int in range(first, last + 1):
		var highest: int = 0
		for line: int in range(ROWS - 1, -1, -1):
			if seen[line * columns + column] == 1:
				highest = line + 1
				break
		spare.append(highest + kill.position.y)
		if highest > top:
			continue
		var depth: int = 0
		while top - depth >= bottom and air[(top - depth) * columns + column] == 1:
			depth += 1
		if depth > 0:
			row.air_top_columns += 1
		row.air_top = maxi(row.air_top, depth)
	for line: int in range(bottom, top + 1):
		var from_left: int = 0
		if not _any(seen, line * columns, line * columns + first):
			while first + from_left <= last and air[line * columns + first + from_left] == 1:
				from_left += 1
		var from_right: int = 0
		if not _any(seen, line * columns + last + 1, (line + 1) * columns):
			while last - from_right >= first and air[line * columns + last - from_right] == 1:
				from_right += 1
		row.air_side = maxi(row.air_side, maxi(from_left, from_right))
	row.spare_median = _median(spare)
	row.spare_least = spare.min()
	if seen_to >= 0:
		row.past_left = kill.position.x - (left + seen_from)
		row.past_right = left + seen_to + 1.0 - kill.end.x
	row.left = left
	row.columns = columns
	row.kill = kill
	row.seen = seen
	return row


func _part_of(strip: LethalSpikes, path: NodePath) -> Rect2:
	var node := strip.get_node(path) as CollisionShape2D
	return node.transform * node.shape.get_rect()


func _bramble_cells(strip: LethalSpikes, left: float, columns: int) -> PackedByteArray:
	var image: Image = _image_of(strip.art)
	var size: Vector2i = image.get_size()
	var cells := PackedByteArray()
	cells.resize(columns * ROWS)
	for bramble: LethalSpikes.Bramble in strip.get_brambles():
		var rect: Rect2 = bramble.rect
		for column: int in range(maxi(floori(rect.position.x - left), 0), mini(ceili(rect.end.x - left), columns)):
			var x: float = left + column + 0.5
			if x < rect.position.x or x >= rect.end.x:
				continue
			var u: float = (x - rect.position.x) / rect.size.x
			if bramble.mirrored:
				u = 1.0 - u
			var pixel_x: int = clampi(floori(u * size.x), 0, size.x - 1)
			for line: int in mini(ceili(rect.size.y), ROWS):
				var y: float = -(line + 0.5)
				if y < rect.position.y:
					continue
				var pixel_y: int = clampi(floori((y - rect.position.y) / rect.size.y * size.y), 0, size.y - 1)
				if image.get_pixel(pixel_x, pixel_y).a >= OPAQUE:
					cells[line * columns + column] = 1
	return cells


func _rock_at(world: Vector2, near: Array[Cover], tiles: TileMapLayer) -> bool:
	if tiles.get_cell_source_id(tiles.local_to_map(tiles.to_local(world))) != -1:
		return true
	for cover: Cover in near:
		if cover.alpha_at(world) >= OPAQUE:
			return true
	return false


func _report_man(player: Node2D) -> void:
	var body := player.get_node(^"CollisionShape2D") as CollisionShape2D
	var size: Vector2 = (body.shape as RectangleShape2D).size
	var box := Rect2(body.position - size / 2.0, size)
	var sprite := player.get_node(^"Sprite") as AnimatedSprite2D
	var frames: SpriteFrames = sprite.sprite_frames
	print(TAG + "The man's body: %.0f x %.0f px, from %s to %s in his own space; sprite scale %.4f, facing as drawn"
			% [size.x, size.y, box.position, box.end, sprite.scale.x])
	print(TAG + ("animation | frames | body past the art px, mean (least): left | right | top | art below the feet"
			+ " | in the lowest %.0f px: left | right | bottom corner to the nearest art: left | right") % FOOT_BAND)
	for animation: String in frames.get_animation_names():
		var spreads: Array[Spread] = []
		for _value: int in FRAME_VALUES:
			spreads.append(Spread.new())
		for index: int in frames.get_frame_count(animation):
			var values: PackedFloat32Array = _measure_frame(frames.get_frame_texture(animation, index), sprite, box)
			for value: int in values.size():
				spreads[value].add(values[value])
		var parts: PackedStringArray = []
		for spread: Spread in spreads:
			parts.append(spread.text())
		print(TAG + "%s | %d | %s" % [animation, frames.get_frame_count(animation), " | ".join(parts)])


func _measure_frame(texture: Texture2D, sprite: AnimatedSprite2D, box: Rect2) -> PackedFloat32Array:
	var atlas := texture as AtlasTexture
	var image: Image = _image_of(atlas.atlas if atlas != null else texture)
	var region: Rect2i = Rect2i(atlas.region) if atlas != null else Rect2i(Vector2i.ZERO, image.get_size())
	var origin: Vector2 = sprite.offset - (Vector2(region.size) / 2.0 if sprite.centered else Vector2.ZERO)
	var low_left := Vector2(box.position.x, box.end.y)
	var art_from := Vector2(INF, INF)
	var art_to := Vector2(-INF, -INF)
	var foot_from: float = INF
	var foot_to: float = -INF
	var corner_left: float = INF
	var corner_right: float = INF
	for y: int in range(0, region.size.y, MAN_STEP):
		for x: int in range(0, region.size.x, MAN_STEP):
			if image.get_pixel(region.position.x + x, region.position.y + y).a < OPAQUE:
				continue
			var at: Vector2 = sprite.position + sprite.scale * (origin + Vector2(x + 0.5, y + 0.5))
			art_from = art_from.min(at)
			art_to = art_to.max(at)
			if at.y >= box.end.y - FOOT_BAND:
				foot_from = minf(foot_from, at.x)
				foot_to = maxf(foot_to, at.x)
			corner_left = minf(corner_left, at.distance_to(low_left))
			corner_right = minf(corner_right, at.distance_to(box.end))
	if is_inf(art_from.x):
		return PackedFloat32Array()
	return PackedFloat32Array([art_from.x - box.position.x, box.end.x - art_to.x, art_from.y - box.position.y,
			art_to.y - box.end.y, foot_from - box.position.x, box.end.x - foot_to, corner_left, corner_right])


func _report_contact(strips: Array[LethalSpikes], rows: Array[Row], player: Player, tiles: TileMapLayer) -> void:
	var body := player.get_node(^"CollisionShape2D") as CollisionShape2D
	var size: Vector2 = (body.shape as RectangleShape2D).size
	var box := Rect2(body.position - size / 2.0, size)
	var sprite := player.get_node(^"Sprite") as AnimatedSprite2D
	var given: bool = not OS.get_environment(TOUCH_ENV).is_empty()
	var touch: PackedVector2Array = _touch_shape(player)
	var corners: PackedStringArray = []
	for point: Vector2 in touch:
		corners.append("(%.0f, %.0f)" % [point.x, point.y])
	var tick: float = 1.0 / Engine.physics_ticks_per_second
	print(TAG_CONTACT + ("First touch: the man's bramble hurtbox %.0f px into the part that kills, the seen brambles"
			+ " at rest. Its points, %s, from his feet: %s. He is moved the way he comes, toward the base from above"
			+ " and along the base at an end, until it is that deep."
			+ " Air = empty px between his art and the nearest seen bramble px; 0 = they touch, %d = %d or more."
			+ " In = how deep his art is in the seen bramble while he still lives, %.0f px back the way he comes,"
			+ " with the hurtbox just out of the part that kills; 0 = not in it, 1 = on its edge px."
			+ " In play the touch is found up to one tick later: %.0f px deeper walking, %.0f px falling fast.")
			% [TOUCH_DEPTH, "given in %s" % TOUCH_ENV if given else "read from his scene", ", ".join(corners),
			CONTACT_PAD, CONTACT_PAD, TOUCH_DEPTH, player.stats.max_run_speed * tick,
			player.stats.max_fall_speed * tick])
	_report_profile(sprite)
	print(TAG_CONTACT + "strip | kind | air: from above | near an end, in the air | at an end, on the floor or the wall"
			+ " | places his body cannot be, inside rock | in: from above | near an end | at an end"
			+ " (each: samples, median, 90th percentile, worst, % >= 1 px, % >= 4 px)")
	print(TAG_CONTACT + "Distance field of %s against brute force, %d cells: largest error %.3f px"
			% [strips[0].name, FIELD_CHECKS, _field_error(rows[0])])
	var sums: Dictionary[String, Contact] = {}
	for index: int in strips.size():
		var row: Row = rows[index]
		var contact: Contact = _contact(strips[index], row, sprite, box, touch, tiles)
		if not sums.has(row.kind):
			sums[row.kind] = Contact.new()
		sums[row.kind].merge(contact)
		print(TAG_CONTACT + "%s | %s | %s | %s | %s | %d | %s | %s | %s" % [strips[index].name, row.kind,
				contact.above.text(), contact.near_end.text(), contact.at_end.text(), contact.blocked,
				contact.above_in.text(), contact.near_end_in.text(), contact.at_end_in.text()])
	for kind: String in KINDS:
		if sums.has(kind):
			var sum: Contact = sums[kind]
			print(TAG_CONTACT + "SUM %s | %s | %s | %s | %d | %s | %s | %s" % [kind, sum.above.text(),
					sum.near_end.text(), sum.at_end.text(), sum.blocked, sum.above_in.text(), sum.near_end_in.text(),
					sum.at_end_in.text()])
			print(TAG_CONTACT + "WORST %s: from above %s; near an end %s; at an end %s" % [kind, sum.above.worst_at,
					sum.near_end.worst_at, sum.at_end.worst_at])
			print(TAG_CONTACT + "DEEPEST %s: from above %s; near an end %s; at an end %s" % [kind,
					sum.above_in.worst_at, sum.near_end_in.worst_at, sum.at_end_in.worst_at])


func _touch_shape(player: Player) -> PackedVector2Array:
	var given: String = OS.get_environment(TOUCH_ENV)
	if not given.is_empty():
		var points := PackedVector2Array()
		for pair: String in given.split(" ", false):
			points.append(Vector2(pair.get_slice(",", 0).to_float(), pair.get_slice(",", 1).to_float()))
		return points
	var node := player.get_node(BRAMBLE_SHAPE_PATH) as CollisionShape2D
	return (player.get_global_transform().affine_inverse() * node.get_global_transform()
			* (node.shape as ConvexPolygonShape2D).points)


func _report_profile(sprite: AnimatedSprite2D) -> void:
	print(TAG_CONTACT + ("PROFILE: his art's farthest px from his middle, in bands of %.0f px from the feet up,"
			+ " facing right") % PROFILE_BAND)
	var widest := PackedFloat32Array()
	widest.resize(PROFILE_BANDS)
	for animation: StringName in PROFILE_ANIMATIONS:
		var front := PackedFloat32Array()
		front.resize(PROFILE_BANDS)
		var back := PackedFloat32Array()
		back.resize(PROFILE_BANDS)
		for frame: int in _every_frame(sprite, animation):
			for point: Vector2 in _outline(sprite, sprite.sprite_frames.get_frame_texture(animation, frame), true):
				var band: int = clampi(floori(-point.y / PROFILE_BAND), 0, PROFILE_BANDS - 1)
				front[band] = maxf(front[band], point.x)
				back[band] = maxf(back[band], -point.x)
				widest[band] = maxf(widest[band], absf(point.x))
		print(TAG_CONTACT + "PROFILE %s: front %s | back %s" % [animation, _list(front), _list(back)])
	print(TAG_CONTACT + "PROFILE widest: %s" % _list(widest))


func _list(values: PackedFloat32Array) -> String:
	var parts: PackedStringArray = []
	for value: float in values:
		parts.append("%.1f" % value)
	return ", ".join(parts)


func _contact(strip: LethalSpikes, row: Row, sprite: AnimatedSprite2D, box: Rect2, touch: PackedVector2Array,
		tiles: TileMapLayer) -> Contact:
	var contact := Contact.new()
	contact.tiles = tiles
	contact.to_world = strip.get_global_transform()
	var to_world: Transform2D = strip.get_global_transform()
	var to_strip: Transform2D = to_world.affine_inverse()
	var turn := Transform2D(to_strip.x, to_strip.y, Vector2.ZERO)
	var body: Rect2 = turn * box
	var shape: PackedVector2Array = turn * touch
	var reach: Rect2 = _bounds(shape)
	var toward_base: Vector2 = to_world.basis_xform(Vector2.DOWN)
	var on_wall: bool = absf(toward_base.x) > MOSTLY
	var on_floor: bool = toward_base.y > MOSTLY
	var field: Field = _field_of(row)
	var kill: Rect2 = row.kill
	var tips: Rect2 = row.tips
	var jump_frames: Array[int] = _every_frame(sprite, PlayerAnimation.JUMP)
	var facings: Array[bool] = [false, true]
	if on_wall:
		facings = [toward_base.x > 0.0]
	var from_above: Array[Pose] = _poses_for(sprite, PlayerAnimation.JUMP, FALL_FRAMES if on_floor else jump_frames,
			facings, turn)
	var steps: int = ceili((kill.size.x + reach.size.x - 2.0 * TOUCH_DEPTH) / CONTACT_STEP)
	for step: int in steps + 1:
		var x: float = minf(kill.position.x + TOUCH_DEPTH - reach.end.x + step * CONTACT_STEP,
				kill.end.x - TOUCH_DEPTH - reach.position.x)
		var origin := Vector2(x, minf(_height_over(shape, kill, x), _height_over(shape, tips, x)))
		var by_one_end: bool = (x + reach.position.x < kill.position.x) != (x + reach.end.x > kill.end.x)
		_sample(contact, contact.near_end if by_one_end else contact.above,
				contact.near_end_in if by_one_end else contact.above_in, field, from_above, origin, Vector2.UP, body,
				"%s, from above, hurtbox %+.0f px from the kill's left end"
				% [strip.name, x + reach.position.x - kill.position.x])
	for from_left: bool in [true, false]:
		var inward: Vector2 = Vector2.RIGHT if from_left else Vector2.LEFT
		var faces_right: bool = toward_base.x > 0.0 if on_wall else to_world.basis_xform(inward).x > 0.0
		var end_name: String = "left" if from_left else "right"
		var in_air: Array[Pose] = _poses_for(sprite, PlayerAnimation.JUMP, jump_frames, [faces_right], turn)
		var bottom: float = minf(kill.position.y, tips.position.y) + TOUCH_DEPTH
		while bottom < 0.0:
			_sample(contact, contact.near_end, contact.near_end_in, field, in_air,
					_at_end(shape, body, [kill, tips], from_left, bottom), -inward, body,
					"%s, %s end, body %.0f px off the base" % [strip.name, end_name, -bottom])
			bottom += CONTACT_STEP
		if on_floor or on_wall:
			var animation: StringName = PlayerAnimation.WALL_SLIDE if on_wall else PlayerAnimation.WALK
			var resting: Array[Pose] = _poses_for(sprite, animation, _every_frame(sprite, animation), [faces_right], turn)
			_sample(contact, contact.at_end, contact.at_end_in, field, resting,
					_at_end(shape, body, [kill, tips], from_left, 0.0), -inward, body, "%s, %s end" % [strip.name, end_name])
	return contact


func _height_over(shape: PackedVector2Array, part: Rect2, x: float) -> float:
	return part.position.y + TOUCH_DEPTH - _furthest(shape, Vector2.AXIS_Y, 1.0, part.position.x - x, part.end.x - x)


func _at_end(shape: PackedVector2Array, body: Rect2, parts: Array[Rect2], from_left: bool, bottom: float) -> Vector2:
	var y: float = bottom - body.end.y
	var way: float = 1.0 if from_left else -1.0
	var first: float = INF
	for part: Rect2 in parts:
		var edge: float = part.position.x if from_left else part.end.x
		var foremost: float = _furthest(shape, Vector2.AXIS_X, way, part.position.y - y, part.end.y - y)
		first = minf(first, way * edge + TOUCH_DEPTH - foremost)
	return Vector2(way * first, y)


func _furthest(shape: PackedVector2Array, axis: int, way: float, from: float, to: float) -> float:
	var across: int = 1 - axis
	var best: float = -INF
	for index: int in shape.size():
		var here: Vector2 = shape[index]
		var next: Vector2 = shape[(index + 1) % shape.size()]
		if here[across] >= from and here[across] <= to:
			best = maxf(best, way * here[axis])
		for limit: float in [from, to]:
			if (here[across] - limit) * (next[across] - limit) < 0.0:
				var weight: float = (limit - here[across]) / (next[across] - here[across])
				best = maxf(best, way * lerpf(here[axis], next[axis], weight))
	return best


func _bounds(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	return bounds


func _sample(contact: Contact, airs: Airs, depths: Airs, field: Field, poses: Array[Pose], origin: Vector2,
		back: Vector2, body: Rect2, where: String) -> void:
	if not origin.is_finite():
		return
	if _in_rock(contact.to_world * Rect2(origin + body.position, body.size), contact.tiles):
		contact.blocked += 1
		return
	var alive: Vector2 = origin + back * TOUCH_DEPTH
	for pose: Pose in poses:
		airs.add(_air(field, pose.points, origin), "%s, %s" % [where, pose.label])
		depths.add(_depth(field, pose.points, alive), "%s, %s" % [where, pose.label])


func _in_rock(area: Rect2, tiles: TileMapLayer) -> bool:
	var inner: Rect2 = area.grow(-TOUCH_DEPTH)
	var from: Vector2i = tiles.local_to_map(tiles.to_local(inner.position))
	var to: Vector2i = tiles.local_to_map(tiles.to_local(inner.end))
	for y: int in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
		for x: int in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			if tiles.get_cell_source_id(Vector2i(x, y)) != -1:
				return true
	return false


func _air(field: Field, points: PackedVector2Array, origin: Vector2) -> float:
	var least: float = INF
	for point: Vector2 in points:
		var at: Vector2 = point + origin - field.origin
		var column: int = floori(at.x)
		var line: int = floori(at.y)
		if column < 0 or line < 0 or column >= field.width or line >= field.height:
			continue
		least = minf(least, field.squared[line * field.width + column])
		if least == 0.0:
			return 0.0
	return minf(maxf(sqrt(least) - 1.0, 0.0), CONTACT_PAD)


func _depth(field: Field, points: PackedVector2Array, origin: Vector2) -> float:
	var deepest: float = 0.0
	for point: Vector2 in points:
		var at: Vector2 = point + origin - field.origin
		var column: int = floori(at.x)
		var line: int = floori(at.y)
		if column < 0 or line < 0 or column >= field.width or line >= field.height:
			continue
		deepest = maxf(deepest, field.inside[line * field.width + column])
	return sqrt(deepest)


func _poses_for(sprite: AnimatedSprite2D, animation: StringName, frames: Array[int], facings: Array[bool],
		turn: Transform2D) -> Array[Pose]:
	var poses: Array[Pose] = []
	for faces_right: bool in facings:
		for frame: int in frames:
			var key: String = "%s %d facing %s" % [animation, frame, "right" if faces_right else "left"]
			if not _outlines.has(key):
				_outlines[key] = _outline(sprite, sprite.sprite_frames.get_frame_texture(animation, frame), faces_right)
			var pose := Pose.new()
			pose.label = key
			pose.points = turn * _outlines[key]
			poses.append(pose)
	return poses


func _every_frame(sprite: AnimatedSprite2D, animation: StringName) -> Array[int]:
	var frames: Array[int] = []
	frames.assign(range(sprite.sprite_frames.get_frame_count(animation)))
	return frames


func _outline(sprite: AnimatedSprite2D, texture: Texture2D, faces_right: bool) -> PackedVector2Array:
	var atlas := texture as AtlasTexture
	var image: Image = _image_of(atlas.atlas if atlas != null else texture)
	var region: Rect2i = Rect2i(atlas.region) if atlas != null else Rect2i(Vector2i.ZERO, image.get_size())
	var origin: Vector2 = sprite.offset - (Vector2(region.size) / 2.0 if sprite.centered else Vector2.ZERO)
	var middle: float = origin.x + region.size.x / 2.0
	var points := PackedVector2Array()
	for y: int in range(0, region.size.y, OUTLINE_STEP):
		for x: int in range(0, region.size.x, OUTLINE_STEP):
			if not _opaque(image, region, x, y):
				continue
			if (_opaque(image, region, x - OUTLINE_STEP, y) and _opaque(image, region, x + OUTLINE_STEP, y)
					and _opaque(image, region, x, y - OUTLINE_STEP) and _opaque(image, region, x, y + OUTLINE_STEP)):
				continue
			var local: Vector2 = origin + Vector2(x + 0.5, y + 0.5)
			if faces_right:
				local.x = 2.0 * middle - local.x
			points.append(sprite.position + sprite.scale * local)
	return points


func _opaque(image: Image, region: Rect2i, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= region.size.x or y >= region.size.y:
		return false
	return image.get_pixel(region.position.x + x, region.position.y + y).a >= OPAQUE


func _field_of(row: Row) -> Field:
	var field := Field.new()
	field.width = row.columns + 2 * CONTACT_PAD
	field.height = ROWS + CONTACT_PAD + CONTACT_BELOW
	field.origin = Vector2(row.left - CONTACT_PAD, -(ROWS + CONTACT_PAD))
	field.squared.resize(field.width * field.height)
	field.squared.fill(FAR)
	field.inside.resize(field.width * field.height)
	field.inside.fill(0.0)
	for line: int in ROWS:
		for column: int in row.columns:
			if row.seen[line * row.columns + column] == 1:
				var cell: int = (ROWS + CONTACT_PAD - 1 - line) * field.width + CONTACT_PAD + column
				field.squared[cell] = 0.0
				field.inside[cell] = FAR
	field.squared = _transformed(field.squared, field.width, field.height)
	field.inside = _transformed(field.inside, field.width, field.height)
	return field


func _transformed(given: PackedFloat64Array, width: int, height: int) -> PackedFloat64Array:
	var grid: PackedFloat64Array = given.duplicate()
	var cells := PackedFloat64Array()
	cells.resize(height)
	for column: int in width:
		for line: int in height:
			cells[line] = grid[line * width + column]
		var done: PackedFloat64Array = _squared_distances(cells)
		for line: int in height:
			grid[line * width + column] = done[line]
	for line: int in height:
		var done: PackedFloat64Array = _squared_distances(grid.slice(line * width, (line + 1) * width))
		for column: int in width:
			grid[line * width + column] = done[column]
	return grid


func _field_error(row: Row) -> float:
	var field: Field = _field_of(row)
	var seen_at := PackedVector2Array()
	for line: int in ROWS:
		for column: int in row.columns:
			if row.seen[line * row.columns + column] == 1:
				seen_at.append(Vector2(CONTACT_PAD + column, ROWS + CONTACT_PAD - 1 - line))
	var largest: float = 0.0
	var cells: int = field.width * field.height
	for check: int in FIELD_CHECKS:
		var index: int = (check * FIELD_CHECK_STRIDE) % cells
		var at := Vector2(index % field.width, floori(float(index) / field.width))
		var least: float = INF
		for point: Vector2 in seen_at:
			least = minf(least, at.distance_squared_to(point))
		if least < FAR:
			largest = maxf(largest, absf(sqrt(least) - sqrt(field.squared[index])))
	return largest


static func _squared_distances(costs: PackedFloat64Array) -> PackedFloat64Array:
	var count: int = costs.size()
	var result := PackedFloat64Array()
	result.resize(count)
	var roots := PackedInt32Array()
	roots.resize(count)
	var bounds := PackedFloat64Array()
	bounds.resize(count + 1)
	var top: int = 0
	bounds[0] = -INF
	bounds[1] = INF
	for cell: int in range(1, count):
		var meet: float = _meeting(costs, cell, roots[top])
		while meet <= bounds[top]:
			top -= 1
			meet = _meeting(costs, cell, roots[top])
		top += 1
		roots[top] = cell
		bounds[top] = meet
		bounds[top + 1] = INF
	top = 0
	for cell: int in count:
		while bounds[top + 1] < cell:
			top += 1
		var apart: int = cell - roots[top]
		result[cell] = apart * apart + costs[roots[top]]
	return result


static func _meeting(costs: PackedFloat64Array, cell: int, root: int) -> float:
	return ((costs[cell] + cell * cell) - (costs[root] + root * root)) / (2.0 * (cell - root))


func _image_of(texture: Texture2D) -> Image:
	var path: String = texture.resource_path
	if not _images.has(path):
		_images[path] = Image.load_from_file(ProjectSettings.globalize_path(path))
	return _images[path]


func _any(cells: PackedByteArray, from: int, to: int) -> bool:
	for index: int in range(from, to):
		if cells[index] == 1:
			return true
	return false


func _median(values: Array[float]) -> float:
	if values.is_empty():
		return NAN
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[floori(sorted.size() / 2.0)]


class Cover:
	var inverse: Transform2D
	var rect: Rect2
	var bounds: Rect2
	var image: Image
	var flip_h: bool
	var flip_v: bool
	var region: Vector2

	func _init(sprite: Sprite2D, pixels: Image) -> void:
		var to_world: Transform2D = sprite.get_global_transform()
		inverse = to_world.affine_inverse()
		rect = sprite.get_rect()
		bounds = to_world * rect
		image = pixels
		flip_h = sprite.flip_h
		flip_v = sprite.flip_v
		region = sprite.region_rect.position if sprite.region_enabled else Vector2.ZERO

	func alpha_at(world: Vector2) -> float:
		if not bounds.has_point(world):
			return 0.0
		var at: Vector2 = inverse * world - rect.position
		if at.x < 0.0 or at.y < 0.0 or at.x >= rect.size.x or at.y >= rect.size.y:
			return 0.0
		if flip_h:
			at.x = rect.size.x - at.x
		if flip_v:
			at.y = rect.size.y - at.y
		at += region
		return image.get_pixel(posmod(floori(at.x), image.get_width()), posmod(floori(at.y), image.get_height())).a


class Row:
	var kind: String
	var kill_size: Vector2
	var rock_over: bool
	var kill_cells: int = 0
	var kill_seen: int = 0
	var kill_rock: int = 0
	var kill_air: int = 0
	var air_top: int = 0
	var air_top_columns: int = 0
	var air_side: int = 0
	var spare_median: float = NAN
	var spare_least: float = NAN
	var past_left: float = NAN
	var past_right: float = NAN
	var seen_cells: int = 0
	var seen_outside: int = 0
	var left: float
	var columns: int
	var kill: Rect2
	var tips: Rect2
	var seen: PackedByteArray


class Tally:
	var strips: int = 0
	var with_air: int = 0
	var kill_cells: int = 0
	var kill_seen: int = 0
	var kill_rock: int = 0
	var kill_air: int = 0
	var air_top: int = 0
	var air_side: int = 0
	var spare_medians: Array[float] = []
	var spare_least: float = INF
	var past_ends: Array[float] = []
	var seen_cells: int = 0
	var seen_outside: int = 0

	func add(row: Row) -> void:
		strips += 1
		with_air += 1 if row.air_top > 0 or row.air_side > 0 else 0
		kill_cells += row.kill_cells
		kill_seen += row.kill_seen
		kill_rock += row.kill_rock
		kill_air += row.kill_air
		air_top = maxi(air_top, row.air_top)
		air_side = maxi(air_side, row.air_side)
		spare_medians.append(row.spare_median)
		spare_least = minf(spare_least, row.spare_least)
		if not is_nan(row.past_left):
			past_ends.append(row.past_left)
			past_ends.append(row.past_right)
		seen_cells += row.seen_cells
		seen_outside += row.seen_outside

	func summary() -> String:
		spare_medians.sort()
		past_ends.sort()
		var area: float = maxf(kill_cells, 1.0)
		return ("%d strips; kill %d px2: %.1f %% under seen bramble, %.1f %% behind rock, %.1f %% in the open;"
				+ " %d strips kill in the open at an edge, at worst %d px from the top and %d px from an end;"
				+ " seen bramble top over the kill top: median %.0f px, least %.0f px;"
				+ " seen bramble past the kill's ends: median %.0f px, least %.0f px;"
				+ " %.1f %% of the seen bramble is outside the kill") % [strips, kill_cells, 100.0 * kill_seen / area,
				100.0 * kill_rock / area, 100.0 * kill_air / area, with_air, air_top, air_side,
				spare_medians[floori(spare_medians.size() / 2.0)], spare_least,
				past_ends[floori(past_ends.size() / 2.0)] if not past_ends.is_empty() else NAN,
				past_ends[0] if not past_ends.is_empty() else NAN,
				100.0 * seen_outside / maxf(seen_cells, 1.0)]


class Spread:
	var total: float = 0.0
	var least: float = INF
	var count: int = 0

	func add(value: float) -> void:
		total += value
		least = minf(least, value)
		count += 1

	func text() -> String:
		return "%.1f (%.1f)" % [total / count, least] if count > 0 else "none"


class Pose:
	var label: String
	var points: PackedVector2Array


class Field:
	var origin: Vector2
	var width: int
	var height: int
	var squared := PackedFloat64Array()
	var inside := PackedFloat64Array()


class Airs:
	const APART: float = 1.0
	const CLEAR: float = 4.0
	const HIGH_SHARE: float = 0.9

	var samples: Array[float] = []
	var worst: float = -1.0
	var worst_at: String = "none"

	func add(value: float, where: String) -> void:
		samples.append(value)
		if value > worst:
			worst = value
			worst_at = "%s (%.1f px)" % [where, value]

	func merge(other: Airs) -> void:
		samples.append_array(other.samples)
		if other.worst > worst:
			worst = other.worst
			worst_at = other.worst_at

	func text() -> String:
		if samples.is_empty():
			return "none"
		var sorted: Array[float] = samples.duplicate()
		sorted.sort()
		var apart: int = 0
		var clear: int = 0
		for value: float in samples:
			apart += 1 if value >= APART else 0
			clear += 1 if value >= CLEAR else 0
		return "%d, %.1f, %.1f, %.1f, %.0f %%, %.0f %%" % [samples.size(), sorted[floori(sorted.size() / 2.0)],
				sorted[floori(sorted.size() * HIGH_SHARE)], worst, 100.0 * apart / samples.size(), 100.0 * clear / samples.size()]


class Contact:
	var above := Airs.new()
	var near_end := Airs.new()
	var at_end := Airs.new()
	var above_in := Airs.new()
	var near_end_in := Airs.new()
	var at_end_in := Airs.new()
	var blocked: int = 0
	var tiles: TileMapLayer
	var to_world: Transform2D

	func merge(other: Contact) -> void:
		above.merge(other.above)
		near_end.merge(other.near_end)
		at_end.merge(other.at_end)
		above_in.merge(other.above_in)
		near_end_in.merge(other.near_end_in)
		at_end_in.merge(other.at_end_in)
		blocked += other.blocked
