extends RefCounted

const EXPECT_ARG: String = "--expect="
const SHOWN_HEX: int = 16


static func expected() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(EXPECT_ARG):
			return argument.trim_prefix(EXPECT_ARG)
	return ""


static func of_lines(lines: PackedStringArray) -> String:
	return _sha("\n".join(lines).to_utf8_buffer())


static func describe(value: Variant) -> String:
	if value is float:
		return "%.4f" % value
	if value is Vector2:
		return "(%.2f, %.2f)" % [value.x, value.y]
	if value is Vector3:
		return "(%.4f, %.4f, %.4f)" % [value.x, value.y, value.z]
	if value is Color:
		return "#" + (value as Color).to_html(true)
	if value is Texture2D:
		return _texture(value as Texture2D)
	if value is Gradient:
		var gradient := value as Gradient
		return "gradient %s %s" % [describe(gradient.offsets), describe(gradient.colors)]
	if value is PackedFloat32Array or value is PackedColorArray or value is PackedVector2Array:
		var parts := PackedStringArray()
		for item: Variant in value:
			parts.append(describe(item))
		return "[%s]" % ", ".join(parts)
	return str(value)


static func describe_material(look: Material, skipped: Array[StringName]) -> String:
	if look == null:
		return "no material"
	var item_look := look as CanvasItemMaterial
	if item_look != null:
		return "blend %d, light %d" % [item_look.blend_mode, item_look.light_mode]
	var shader_look := look as ShaderMaterial
	if shader_look == null or shader_look.shader == null:
		return look.get_class()
	var parts := PackedStringArray()
	for uniform: Dictionary in shader_look.shader.get_shader_uniform_list():
		var uniform_name := StringName(uniform["name"])
		if not skipped.has(uniform_name):
			parts.append("%s=%s" % [uniform_name, describe(shader_look.get_shader_parameter(uniform_name))])
	return " ".join(parts)


static func _texture(texture: Texture2D) -> String:
	if not texture.resource_path.is_empty():
		return texture.resource_path
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return "texture %d x %d" % [texture.get_width(), texture.get_height()]
	return "image %d x %d %s" % [image.get_width(), image.get_height(), _sha(image.get_data())]


static func _sha(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode().left(SHOWN_HEX)
