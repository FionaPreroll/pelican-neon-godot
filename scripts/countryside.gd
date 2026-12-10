extends Node3D

## A moving road and planted median sit inside a persistent orbital skyline.

const Geo := preload("res://scripts/geometry.gd")
const CHUNK := 12
const FIRST := -7
const LAST := 8
const SHOULDER := 3.11

var g: Geo
var chunks: Dictionary = {}
var motes: Array[Node3D] = []
var shadow: MeshInstance3D
var rng := RandomNumberGenerator.new()
var road: ShaderMaterial
var palm_crown: ArrayMesh
var ferns: ArrayMesh


static func center(x: float) -> float:
	return 1.5 * sin(x * 0.05) + 0.75 * sin(x * 0.13 + 1.0)


static func slope(x: float) -> float:
	return 0.075 * cos(x * 0.05) + 0.0975 * cos(x * 0.13 + 1.0)


func build(geo: Geo) -> void:
	g = geo
	rng.seed = 48172
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/dusk.gdshader")
	sky.sky_material = material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	world_environment.environment = environment
	add_child(world_environment)
	road = ShaderMaterial.new()
	road.shader = preload("res://shaders/wet_road.gdshader")
	palm_crown = build_leaves(12, 17, 1.0)
	ferns = build_leaves(9, 13, 0.64)
	build_skyline()
	for index in 42:
		var color := "9ef9ff" if index % 3 else "ff84de"
		motes.append(g.ellipsoid(self, Vector3.ZERO, Vector3(0.008, 0.065 + index % 4 * 0.016, 0.008), color, -0.26, 0.82))
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.7, 2.24)
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = preload("res://shaders/shadow.gdshader")
	shadow = g.mesh(self, plane, shadow_material)
	shadow.position = Vector3(0.10, 0.010, 0.30)
	update_world(0.0, 0.0, 0.0)


func build_skyline() -> void:
	var facade := ShaderMaterial.new()
	facade.shader = preload("res://shaders/tower.gdshader")
	for layer in 2:
		var radius := 69.0 - layer * 22.0
		for index in 42:
			var angle := (index + layer * 0.51) * TAU / 42.0
			var distance := radius + rng.randf_range(-4.0, 4.0)
			var height := rng.randf_range(3.0, 11.0 + layer * 4.0)
			var width := rng.randf_range(1.8, 5.1)
			var center_at := Vector3(cos(angle) * distance, height * 0.5, sin(angle) * distance)
			var tower := g.mesh(self, g.cube, facade)
			tower.position = center_at
			tower.scale = Vector3(width, height, rng.randf_range(2.2, 5.0))
			tower.rotation.y = -angle
			if index % 3 == 0:
				var color := "ff4cbd" if index % 2 else "30ecff"
				var roof := g.mesh(self, g.cube, facade)
				roof.position = center_at + Vector3.UP * (height * 0.5 + 0.49)
				roof.scale = Vector3(width * 0.59, 0.99, tower.scale.z * 0.62)
				roof.rotation.y = tower.rotation.y
				var trim := g.box(self, center_at + Vector3.UP * (height * 0.5 + 0.04),
					Vector3(width * 0.92, 0.10, tower.scale.z * 0.92), color, 0.88)
				trim.rotation.y = tower.rotation.y
				var antenna := trim.position + Vector3.UP * 0.88
				g.tube(self, trim.position, antenna, 0.025, "797390")
				g.ellipsoid(self, antenna, Vector3.ONE * 0.078, color, 0.0, 1.0)


func make_chunk(id: int) -> Node3D:
	var chunk := g.group(self)
	var start := float(id * CHUNK)
	rng.seed = 910057 + id
	var terrain := g.paint("172438", 0.18)
	strip(chunk, start, -89, -SHOULDER, -0.035, terrain)
	strip(chunk, start, SHOULDER, 89, -0.034, terrain)
	strip(chunk, start, -SHOULDER, SHOULDER, -0.014, g.paint("333657", 0.23))
	strip(chunk, start, -2.72, 2.72, 0.0, road)
	for side: int in [-1, 1]:
		var edge := float(side) * 2.53
		var hue := "fd4fc4" if side < 0 else "26eaff"
		strip(chunk, start, edge - 0.026, edge + 0.026, 0.006, g.paint(hue, 0.0, 0.93))
		strip(chunk, start, edge * 1.13 - 0.061, edge * 1.13 + 0.061, 0.025, g.paint("525981"))
		for index in 10:
			var x := start + rng.randf_range(0.0, CHUNK)
			var z := center(x) + rng.randf_range(3.48, 7.7) * side
			var size := rng.randf_range(0.35, 0.91)
			plant(chunk, Vector3(x - start, 0.02, z), size)
		for index in 2:
			var x := start + rng.randf_range(0.6, CHUNK - 0.6)
			var z := center(x) + rng.randf_range(6.7, 14.0) * side
			palm(chunk, Vector3(x - start, 0, z), rng.randf_range(0.70, 1.44))
	for index in 3:
		var x := start + 0.78 + index * 4.0
		var dash := g.box(chunk, Vector3(x - start, 0.007, center(x)), Vector3(1.31, 0.007, 0.047), "b8e4ff", 0.34)
		dash.rotation.y = -atan(slope(x))
	if posmod(id, 3) != 2:
		make_lamp(chunk, Vector3(5.5, 0, center(start + 5.5) - 3.51), "6acaff" if posmod(id, 2) else "ff50c8")
	if posmod(id, 4) <= 1:
		make_sign(chunk, Vector3(9.8, 0, center(start + 9.8) - 5.1), posmod(id, 2))
	return chunk


func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex in [a, b, c, a, c, d]:
		surface.add_vertex(vertex)


func strip(chunk: Node3D, start: float, left: float, right: float, height: float, material: ShaderMaterial) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in CHUNK:
		var z0 := center(start + index)
		var z1 := center(start + index + 1)
		quad(surface, Vector3(index, height, z0 + left), Vector3(index + 1, height, z1 + left),
			Vector3(index + 1, height, z1 + right), Vector3(index, height, z0 + right))
	surface.generate_normals()
	g.mesh(chunk, surface.commit(), material)


# Each frond is a spine with individually tapered, folded leaflets.
func build_leaves(fronds: int, leaflets: int, lift: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for frond in fronds:
		var angle := frond * TAU / fronds + sin(frond * 2.1) * 0.14
		var forward := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-sin(angle), 0, cos(angle))
		var length := 1.32 + sin(frond * 2.89) * 0.24
		for leaflet in leaflets:
			var u := (leaflet + 1.0) / (leaflets + 1.0)
			var base := forward * u * length + Vector3.UP * (sin(u * 3.2) * 0.49 - u * u * 0.27) * lift
			var width := (0.10 + sin(u * PI) * 0.30) * (1.0 - u * 0.39)
			for side: int in [-1, 1]:
				var end := base + across * side * width + forward * (0.15 + u * 0.10) - Vector3.UP * (0.06 + u * 0.07)
				var ridge := base.lerp(end, 0.52) + Vector3.UP * 0.022
				var edge := forward * (0.070 * (1.0 - u))
				quad(surface, base - edge, ridge, end, ridge - edge)
				quad(surface, base + edge, ridge + edge, end, ridge)
	surface.generate_normals()
	return surface.commit()


func plant(chunk: Node3D, at: Vector3, size: float) -> void:
	var foliage := g.mesh(chunk, ferns, g.paint("2a927e" if rng.randf() > 0.5 else "4a538a", 0.16))
	foliage.position = at
	foliage.scale = Vector3(size, size * 1.85, size)
	foliage.rotation.y = rng.randf_range(0, TAU)


func palm(chunk: Node3D, at: Vector3, size: float) -> void:
	var tree := g.group(chunk, at)
	tree.scale = Vector3.ONE * size
	tree.rotation.y = rng.randf_range(0, TAU)
	var top := Vector3(0.38, 3.33, 0.0)
	for index in 8:
		var u := index / 8.0
		var v := (index + 1) / 8.0
		var a := Vector3(top.x * u * u, top.y * u, 0)
		var b := Vector3(top.x * v * v, top.y * v, 0)
		g.tube(tree, a, b, 0.125 - u * 0.075, "50445f" if index % 2 else "6b586f")
	var crown := g.mesh(tree, palm_crown, g.paint("246e62", 0.14))
	crown.position = top
	crown.scale = Vector3(1.45, 1.12, 1.45)
	var second := g.mesh(tree, palm_crown, g.paint("3f8288", 0.13))
	second.position = top + Vector3.UP * 0.12
	second.scale = Vector3(0.91, 0.82, 0.91)
	second.rotation.y = 0.33


func make_lamp(chunk: Node3D, at: Vector3, color: String) -> void:
	var lamp := g.group(chunk, at)
	g.tube(lamp, Vector3.ZERO, Vector3(0, 4.41, 0), 0.071, "343454")
	g.tube(lamp, Vector3(0, 4.41, 0), Vector3(0, 4.41, 1.16), 0.052, "343454")
	g.box(lamp, Vector3(0, 4.37, 1.03), Vector3(0.18, 0.05, 0.84), color, 1.0)
	g.box(lamp, Vector3(0, 2.7, 0.058), Vector3(0.033, 0.71, 0.024), color, 0.82)


func make_sign(chunk: Node3D, at: Vector3, style: int) -> void:
	var sign := g.group(chunk, at)
	var color := "85edff" if style else "ff6acb"
	g.box(sign, Vector3(0, 1.49, 0), Vector3(0.10, 2.98, 0.10), "363756")
	g.box(sign, Vector3(0, 2.71, 0.01), Vector3(2.55, 1.03, 0.14), color, 0.82)
	g.box(sign, Vector3(0, 2.71, 0.08), Vector3(2.48, 0.96, 0.10), "211c42")
	var message := Label3D.new()
	message.text = "NIGHT DRIVE" if style else "AFTER HOURS"
	message.font_size = 66
	message.pixel_size = 0.005
	message.outline_size = 0
	message.modulate = Color.html(color)
	message.position = Vector3(0, 2.72, 0.141)
	sign.add_child(message)


func update_world(travel: float, time: float, hop: float) -> void:
	var current := floori(travel / CHUNK)
	for id: int in chunks.keys():
		if id < current + FIRST or id > current + LAST:
			chunks[id].queue_free()
			chunks.erase(id)
	var offset := center(travel)
	road.set_shader_parameter("travel", travel)
	road.set_shader_parameter("road_offset", offset)
	for id in range(current + FIRST, current + LAST + 1):
		if not chunks.has(id):
			chunks[id] = make_chunk(id)
		chunks[id].position = Vector3(id * CHUNK - travel, 0, -offset)
	shadow.scale = Vector3.ONE * (1.0 + hop * 0.18)
	for index in motes.size():
		var x := fposmod(index * 3.71 - travel * 0.9, 45.0) - 22.0
		var z := fposmod(index * 9.29, 21.0) - 11.0
		var height := fposmod(index * 7.1 - time * (4.1 + index % 4 * 0.29), 11.0)
		motes[index].position = Vector3(x + height * 0.25, height, z)
