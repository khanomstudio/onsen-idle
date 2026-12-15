class_name VoxMesh
## MagicaVoxel の .vox を読み、そのまま 3D のメッシュにする（取り込みの手間なし。.vox を置き換えればすぐ反映）。
##
## 座標：.vox は z が上・正面が -y。Godot では y が上・正面が +z になるように回す（x はそのまま）。
## 中の見えない面は作らない。あたたかい明るい色（行灯・障子の明かり）は光の影響を受けない別の面にして、夜も光って見える。

const GLOW_MIN := 225

const DISK_CACHE := "user://voxcache"
const VERSION := "greedy1"   # メッシュの作り方を変えたら上げる（古いとっておきを使わない）

static var _cache := {}


## path の .vox をメッシュに。size＝1ボクセルの大きさ（m）。center＝足もとの真ん中を原点に（人物向け）
## min_z より下のボクセルは作らない（湯につかった人の肩から上だけ、など）
static func load_mesh(path: String, size := 0.1, center := false, min_z := -1) -> ArrayMesh:
	var key := "%s|%f|%s|%d" % [path, size, center, min_z]
	if _cache.has(key):
		return _cache[key]
	# 作ったメッシュは user:// にとっておき、次からはそれを読む（.vox が変わったら作り直す）
	var disk := "%s/%s.res" % [DISK_CACHE, ("%s|%s" % [FileAccess.get_md5(path), key.get_slice("|", 1) + key.get_slice("|", 2) + key.get_slice("|", 3) + VERSION]).md5_text()]
	if ResourceLoader.exists(disk):
		var saved := ResourceLoader.load(disk, "ArrayMesh") as ArrayMesh
		if saved != null:
			_cache[key] = saved
			return saved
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
	DirAccess.make_dir_recursive_absolute(DISK_CACHE)
	ResourceSaver.save(mesh, disk)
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


# 面の向き（.vox の座標）と、その面を並べる2つの軸（u, v）
const DIRS := [
	[Vector3i(1, 0, 0), 0, 1, 2], [Vector3i(-1, 0, 0), 0, 1, 2],
	[Vector3i(0, 1, 0), 1, 0, 2], [Vector3i(0, -1, 0), 1, 0, 2],
	[Vector3i(0, 0, 1), 2, 0, 1], [Vector3i(0, 0, -1), 2, 0, 1],
]


static func _to_godot(v: Vector3) -> Vector3:
	return Vector3(v.x, v.z, -v.y)


## 見える面を、同じ色・同じ向きの隣どうしで大きな四角にまとめて作る（面の数がぐっと減り、描くのが軽い）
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
	for di in DIRS.size():
		var d: Vector3i = DIRS[di][0]
		var ax: int = DIRS[di][1]
		var au: int = DIRS[di][2]
		var av: int = DIRS[di][3]
		var slices := {}   # 面の高さ（ax の座標） → { Vector2i(u, v): 色番号 }
		for p: Vector3i in voxels:
			if voxels.has(p + d):
				continue
			var k: int = p[ax]
			if not slices.has(k):
				slices[k] = {}
			slices[k][Vector2i(p[au], p[av])] = voxels[p]
		var nrm := _to_godot(Vector3(d))
		var plane_add := 1 if (d[ax] > 0) else 0
		for k: int in slices:
			var cells: Dictionary = slices[k]
			var keys: Array = cells.keys()
			keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
			var used := {}
			for c: Vector2i in keys:
				if used.has(c):
					continue
				var ci: int = cells[c]
				var w := 1
				while cells.get(Vector2i(c.x + w, c.y), -1) == ci and not used.has(Vector2i(c.x + w, c.y)):
					w += 1
				var h := 1
				var grow := true
				while grow:
					for i in w:
						var q := Vector2i(c.x + i, c.y + h)
						if cells.get(q, -1) != ci or used.has(q):
							grow = false
							break
					if grow:
						h += 1
				for j in h:
					for i in w:
						used[Vector2i(c.x + i, c.y + j)] = true
				var col: Color = palette[(ci - 1 + 256) % 256]
				var part: Array = parts[1 if is_glow(col) else 0]
				var corners := []
				for uv in [Vector2i(c.x, c.y), Vector2i(c.x + w, c.y), Vector2i(c.x + w, c.y + h), Vector2i(c.x, c.y + h)]:
					var v := Vector3.ZERO
					v[ax] = k + plane_add
					v[au] = uv.x
					v[av] = uv.y
					corners.append(_to_godot(v + offset) * size)
				if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(nrm) < 0.0:
					corners.reverse()
				var verts: PackedVector3Array = part[0]
				var start := verts.size()
				for v: Vector3 in corners:
					verts.append(v)
					part[1].append(nrm)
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
