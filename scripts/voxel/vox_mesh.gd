class_name VoxMesh
## MagicaVoxel の .vox を読み、そのまま 3D のメッシュにする（取り込みの手間なし。.vox を置き換えればすぐ反映）。
##
## 座標：.vox は z が上・正面が -y。Godot では y が上・正面が +z になるように回す（x はそのまま）。
## 中の見えない面は作らない。あたたかい明るい色（行灯・障子の明かり）は光の影響を受けない別の面にして、夜も光って見える。

const GLOW_MIN := 225

static var _cache := {}


## path の .vox をメッシュに。size＝1ボクセルの大きさ（m）。center＝足もとの真ん中を原点に（人物向け）
## min_z より下のボクセルは作らない（湯につかった人の肩から上だけ、など）
static func load_mesh(path: String, size := 0.1, center := false, min_z := -1) -> ArrayMesh:
	var key := "%s|%f|%s|%d" % [path, size, center, min_z]
	if _cache.has(key):
		return _cache[key]
	var vox := read(path)
	if vox.is_empty():
		push_warning("VoxMesh: 読めない " + path)
		return ArrayMesh.new()
	var voxels: Dictionary = vox["voxels"]
	if min_z >= 0:
		var cut := {}
		for p: Vector3i in voxels:
			if p.z >= min_z:
				cut[p] = voxels[p]
		voxels = cut
	var mesh := build(voxels, vox["palette"], size, center)
	_cache[key] = mesh
	return mesh


## { "voxels": { Vector3i: 色番号 }, "palette": PackedColorArray(256) }。読めなければ空
static func read(path: String) -> Dictionary:
	var data := FileAccess.get_file_as_bytes(path)
	if data.size() < 8 or data.slice(0, 4).get_string_from_ascii() != "VOX ":
		return {}
	var voxels := {}
	var palette := PackedColorArray()
	var got_model := false
	var pos := 8
	while pos + 12 <= data.size():
		var id := data.slice(pos, pos + 4).get_string_from_ascii()
		var n := data.decode_s32(pos + 4)
		var m := data.decode_s32(pos + 8)
		var body := pos + 12
		if id == "MAIN":
			pos = body + n
			continue
		if id == "XYZI" and not got_model:
			got_model = true
			var count := data.decode_s32(body)
			for i in count:
				var o := body + 4 + i * 4
				voxels[Vector3i(data[o], data[o + 1], data[o + 2])] = data[o + 3]
		elif id == "RGBA":
			for i in 256:
				var o := body + i * 4
				palette.append(Color8(data[o], data[o + 1], data[o + 2], 255))
		pos = body + n + m
	if palette.is_empty():
		for i in 256:
			palette.append(Color(0.7, 0.7, 0.7))
	return {"voxels": voxels, "palette": palette}


static func is_glow(c: Color) -> bool:
	return c.r8 >= GLOW_MIN and c.g8 >= 170 and c.b8 < c.g8 - 20


# 面：.vox の向き、4隅（.vox の座標、ボクセルの原点から）
const FACES := [
	[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]],
	[Vector3i(-1, 0, 0), [Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1)]],
	[Vector3i(0, 1, 0), [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1)]],
	[Vector3i(0, -1, 0), [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, 1), [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
	[Vector3i(0, 0, -1), [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 0)]],
]


static func _to_godot(v: Vector3) -> Vector3:
	return Vector3(v.x, v.z, -v.y)


static func build(voxels: Dictionary, palette: PackedColorArray, size: float, center: bool) -> ArrayMesh:
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in voxels:
		lo = Vector3i(mini(lo.x, p.x), mini(lo.y, p.y), mini(lo.z, p.z))
		hi = Vector3i(maxi(hi.x, p.x), maxi(hi.y, p.y), maxi(hi.z, p.z))
	var offset := Vector3.ZERO
	if center:
		offset = Vector3(-(lo.x + hi.x + 1) / 2.0, -(lo.y + hi.y + 1) / 2.0, -lo.z)
	# 2つの面：ふつう（光が当たる）と発光
	var parts := [[PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()],
		[PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]]
	for p: Vector3i in voxels:
		var col: Color = palette[(int(voxels[p]) - 1 + 256) % 256]
		var part: Array = parts[1 if is_glow(col) else 0]
		var base := Vector3(p) + offset
		for f in FACES:
			var nb: Vector3i = p + f[0]
			if voxels.has(nb):
				continue
			var verts: PackedVector3Array = part[0]
			var start := verts.size()
			var n := _to_godot(Vector3(f[0]))
			for c: Vector3 in f[1]:
				verts.append(_to_godot(base + c) * size)
				part[1].append(n)
				part[2].append(col)
			var idx: PackedInt32Array = part[3]
			# Godot は時計回りが表
			idx.append_array([start, start + 2, start + 1, start, start + 3, start + 2])
	var mesh := ArrayMesh.new()
	for i in 2:
		var part: Array = parts[i]
		if (part[0] as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = part[0]
		arrays[Mesh.ARRAY_NORMAL] = part[1]
		arrays[Mesh.ARRAY_COLOR] = part[2]
		arrays[Mesh.ARRAY_INDEX] = part[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		if i == 1:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh
