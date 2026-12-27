extends SceneTree
## Turns the .bin and .json files that the Python generators write into Godot meshes and textures.
## godot --headless --path . --script res://tools/pack_to_res.gd -- PACK_FOLDER PACK_NAME res://assets/people


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [args[0], args[1]]))
	var blob := FileAccess.get_file_as_bytes("%s/%s.bin" % [args[0], args[1]])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(args[2]))
	for item: Dictionary in items:
		var res: Resource = _mesh(item, blob) if item.kind == "mesh" else _image(item, blob)
		var err := ResourceSaver.save(res, "%s/%s.res" % [args[2], item.name], ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("could not save %s: %s" % [item.name, error_string(err)])
	print("saved %d files to %s" % [items.size(), args[2]])
	quit()


func _floats(blob: PackedByteArray, at: Variant) -> PackedFloat32Array:
	return blob.slice(int(at[0]), int(at[0]) + int(at[1])).to_float32_array()


func _vec3(f: PackedFloat32Array) -> PackedVector3Array:
	return f.to_byte_array().to_vector3_array()


func _image(item: Dictionary, blob: PackedByteArray) -> ImageTexture:
	var bytes := blob.slice(int(item.px[0]), int(item.px[0]) + int(item.px[1]))
	return ImageTexture.create_from_image(Image.create_from_data(int(item.w), int(item.h), false, Image.FORMAT_RGBAF, bytes))


func _mesh(item: Dictionary, blob: PackedByteArray) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _vec3(_floats(blob, item.v))
	a[Mesh.ARRAY_NORMAL] = _vec3(_floats(blob, item.n))
	a[Mesh.ARRAY_INDEX] = blob.slice(int(item.i[0]), int(item.i[0]) + int(item.i[1])).to_int32_array()
	var flags := 0
	if item.has("color"):
		a[Mesh.ARRAY_COLOR] = _floats(blob, item.color).to_byte_array().to_color_array()
	if item.has("uv"):
		a[Mesh.ARRAY_TEX_UV] = _floats(blob, item.uv).to_byte_array().to_vector2_array()
	if item.has("uv2"):
		a[Mesh.ARRAY_TEX_UV2] = _floats(blob, item.uv2).to_byte_array().to_vector2_array()
	if item.has("c0"):
		a[Mesh.ARRAY_CUSTOM0] = _floats(blob, item.c0)
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if item.has("c1"):
		a[Mesh.ARRAY_CUSTOM1] = _floats(blob, item.c1)
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	return mesh
