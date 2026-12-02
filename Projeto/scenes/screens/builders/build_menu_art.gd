# Brings the menu art into the project from the drawings as they were sent (3840 x 2160, transparent
# around the drawing): the cross that marks the selected option and the main character, already
# painted with its light and shade, each cut to its drawing. Either may be given alone; cutting a
# picture already cut leaves it as it is, so the cross can be made again from its own file. From
# the repository root:
# godot --headless --path Projeto --script res://scenes/screens/builders/build_menu_art.gd -- \
#     --cross=<cross.png> --character=<character.png>
# The exit code is 0 when every image given was saved.
extends SceneTree

const OUT_DIR: String = "res://assets/sprites/menu/"


func _initialize() -> void:
	var args: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		args[pair[0]] = pair[1] if pair.size() > 1 else ""
	if not args.has("cross") and not args.has("character"):
		printerr("build_menu_art.gd: give --cross=<png>, --character=<png> or both")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var ok: bool = true
	# A path that does not load gives null, and Godot says why; the rest still runs, and then quits.
	if args.has("cross"):
		var cross: Image = Image.load_from_file(args["cross"])
		ok = cross != null and _save(_whiten(_cut(cross)), "menu_cross.png")
	if args.has("character"):
		var character: Image = Image.load_from_file(args["character"])
		ok = character != null and _save(_cut(character), "menu_character.png") and ok
	quit(0 if ok else 1)


## The image cut to the box around what is not transparent.
func _cut(image: Image) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	return image.get_region(image.get_used_rect())


## The cross is drawn in one colour, white, its shape in its alpha alone, so every pixel turns white
## and keeps its alpha. The clear pixels around the stroke came black, and the mipmaps, each pixel
## the mean of those under it, mixed that black into the thin stroke and greyed it; white, they
## mix white.
func _whiten(image: Image) -> Image:
	for y: int in image.get_height():
		for x: int in image.get_width():
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, image.get_pixel(x, y).a))
	return image


func _save(image: Image, file: String) -> bool:
	var error: Error = image.save_png(ProjectSettings.globalize_path(OUT_DIR + file))
	print("%s %s %s" % [file, image.get_size(), error_string(error)])
	return error == OK
