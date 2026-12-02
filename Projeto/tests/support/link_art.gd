# What a link of the answer wheel shows, for the tests that measure the links: the image as the node
# draws it, flipped and stretched, and the box it takes in its parent's pixels. A link is a TextureRect,
# its texture stretched whole over its box, or a NinePatchRect, whose patch margins keep the texture's
# pixels and whose middle stretches. A script uses it with
# const LinkArt = preload("res://tests/support/link_art.gd")
extends RefCounted


## link's box in its parent's pixels, as it shows: with its scale, and where a negative scale flips it.
static func box_of(link: Control) -> Rect2:
	return link.get_transform() * Rect2(Vector2.ZERO, link.size)


## The image link shows over box_of(link), stretched evenly over it: what it draws, flipped as it draws
## it.
static func shown_image(link: Control) -> Image:
	if not link is NinePatchRect:
		return art_image(link)
	var image: Image = _laid_out(link as NinePatchRect)
	_flip_as(link, image)
	return image


## The art link draws, at the texture's own pixels, never stretched, flipped as link draws it.
static func art_image(link: Control) -> Image:
	var image: Image = _source(link)
	_flip_as(link, image)
	return image


## The texture's pixels link draws from: its region, if it has one.
static func _source(link: Control) -> Image:
	var texture: Texture2D = (link as NinePatchRect).texture if link is NinePatchRect else (link as TextureRect).texture
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image = image.duplicate() as Image
	if link is NinePatchRect:
		var region: Rect2i = Rect2i((link as NinePatchRect).region_rect)
		if region.has_area():
			image = image.get_region(region)
	return image


## patch's image laid out over its size, one pixel per pixel of its own: the patch margins as they are,
## the middle stretched, with the nearest pixel, as Stretch does.
static func _laid_out(patch: NinePatchRect) -> Image:
	var source: Image = _source(patch)
	var size: Vector2i = Vector2i(patch.size.round())
	var columns: PackedInt32Array = _axis(source.get_width(), size.x, patch.patch_margin_left,
			patch.patch_margin_right)
	var rows: PackedInt32Array = _axis(source.get_height(), size.y, patch.patch_margin_top,
			patch.patch_margin_bottom)
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			image.set_pixel(x, y, source.get_pixel(columns[x], rows[y]))
	return image


## For each of length pixels along an axis, the source pixel it shows: the first margin and the last as
## they are, the middle stretched over what is left.
static func _axis(source: int, length: int, first: int, last: int) -> PackedInt32Array:
	var pixels: PackedInt32Array = []
	var middle: int = source - first - last
	var stretched: int = length - first - last
	for at: int in length:
		if at < first:
			pixels.append(at)
		elif at >= length - last:
			pixels.append(source - (length - at))
		else:
			pixels.append(first + floori(float(at - first) * middle / stretched))
	return pixels


## Flips image as link draws it: by its flips, if it has them, and by a negative scale.
static func _flip_as(link: Control, image: Image) -> void:
	var across: bool = link.scale.x < 0.0
	var down: bool = link.scale.y < 0.0
	if link is TextureRect:
		across = across != (link as TextureRect).flip_h
		down = down != (link as TextureRect).flip_v
	if across:
		image.flip_x()
	if down:
		image.flip_y()
