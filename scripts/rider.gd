extends Node3D

## Procedural bicycle and pelican rig. Local +X is forward and +Z is the near side.

const Geo := preload("res://scripts/geometry.gd")
const CREAM := "d9e8fe"
const WHITE := "ecf5ff"
const SLATE := "222844"
const ORANGE := "e6a167"
const SEA := "1cf6ff"
const METAL := "777fa2"
const RUBBER := "101223"
const RED := "b61a75"

var g: Geo
var pivot: Node3D
var bike: Node3D
var bird: Node3D
var head: Node3D
var jaw: Node3D
var pouch: Node3D
var wave_wing: Node3D
var far_wing: Node3D
var tail: Node3D
var horn_anchor: Node3D
var scanner: Node3D
var dock_cell: Node3D
var wheels: Array[Node3D] = []
var scarf: Array[Node3D] = []
var scanner_segments: Array[ShaderMaterial] = []


func build(geometry: Geo) -> void:
	g = geometry
	# Place the pitch pivot at the rear axle so a hop lifts the front wheel.
	pivot = g.group(self, Vector3(-1.6, 0.98, 0.0))
	bike = g.group(pivot, -pivot.position)
	build_bike()
	build_bird()


func build_bike() -> void:
	var tire := TorusMesh.new()
	tire.inner_radius = 0.61
	tire.outer_radius = 0.98
	tire.rings = 64
	tire.ring_segments = 24
	var light_rim := TorusMesh.new()
	light_rim.inner_radius = 0.725
	light_rim.outer_radius = 0.779
	light_rim.rings = 64
	light_rim.ring_segments = 10
	for x: float in [-1.6, 1.6]:
		var wheel := g.group(bike, Vector3(x, 0.98, 0))
		wheels.append(wheel)
		var rubber := g.mesh(wheel, tire, g.paint(RUBBER))
		rubber.rotation.x = PI * 0.5
		rubber.scale.y = 1.60
		for side: int in [-1, 1]:
			var rim := g.mesh(wheel, light_rim, g.paint(SEA, 0.0, 1.0))
			rim.rotation.x = PI * 0.5
			rim.position.z = side * 0.303
			var hub := g.ellipsoid(wheel, Vector3(0, 0, side * 0.11), Vector3(0.65, 0.65, 0.126), SLATE)
			hub.material_override = g.paint(SLATE, 0.0, 0.0, 0.8)
			g.ellipsoid(wheel, Vector3(0, 0, side * 0.234), Vector3(0.26, 0.26, 0.039), METAL)
			for index in 5:
				var angle := index * TAU / 5.0
				var offset := Vector3(cos(angle), sin(angle), 0) * 0.42
				g.ellipsoid(wheel, offset + Vector3(0, 0, side * 0.215), Vector3(0.24, 0.057, 0.035), METAL, angle)
	for side: int in [-1, 1]:
		var z := side * 0.34
		g.tube(bike, Vector3(-1.6, 0.98, z), Vector3(-0.49, 1.56, z), 0.14, SLATE)
		g.tube(bike, Vector3(1.6, 0.98, z), Vector3(1.15, 2.43, z), 0.13, METAL)
		g.tube(bike, Vector3(1.58, 1.14, z * 1.06), Vector3(1.26, 2.20, z * 1.06), 0.142, SLATE)
		g.tube(bike, Vector3(1.55, 1.40, z * 1.47), Vector3(1.34, 2.11, z * 1.47), 0.028, SEA)

	# Sections are (X, center Y, half-height, half-width). The profile forms a continuous shell.
	shell([
		Vector4(-2.28, 1.91, 0.09, 0.27), Vector4(-1.55, 2.18, 0.32, 0.48),
		Vector4(-0.82, 2.07, 0.47, 0.52), Vector4(0.29, 1.98, 0.60, 0.57),
		Vector4(1.04, 2.32, 0.43, 0.52), Vector4(1.93, 2.15, 0.15, 0.35),
		Vector4(2.07, 2.11, 0.075, 0.28),
	], "252751")
	shell([
		Vector4(-1.42, 1.54, 0.11, 0.28), Vector4(-0.48, 1.35, 0.34, 0.43),
		Vector4(0.50, 1.41, 0.36, 0.48), Vector4(1.11, 1.78, 0.16, 0.36),
	], "12172f")
	g.ellipsoid(bike, Vector3(-0.65, 2.56, 0), Vector3(0.58, 0.13, 0.31), "121326", -0.07)
	for side: int in [-1, 1]:
		var neon_path := [
			Vector3(-2.21, 1.94, side * 0.28), Vector3(-1.54, 2.28, side * 0.47),
			Vector3(-0.60, 2.24, side * 0.53), Vector3(0.28, 2.34, side * 0.58),
			Vector3(1.10, 2.49, side * 0.52), Vector3(1.93, 2.21, side * 0.34),
		]
		for index in neon_path.size() - 1:
			var segment := g.tube(bike, neon_path[index], neon_path[index + 1], 0.025, SEA)
			segment.material_override = g.paint(SEA, 0.0, 1.0)
		for index in 6:
			var vent := g.box(bike, Vector3(-0.51 + index * 0.16, 1.67, side * 0.50), Vector3(0.071, 0.26, 0.043), SLATE)
			vent.rotation.z = -0.39
			var accent := g.box(bike, vent.position + Vector3(0.018, 0.015, side * 0.024), Vector3(0.023, 0.18, 0.018), "fa36be", 0.85)
			accent.rotation.z = vent.rotation.z
		g.box(bike, Vector3(-1.93, 2.01, side * 0.33), Vector3(0.23, 0.042, 0.045), "ff386e", 1.0).rotation.z = 0.45
		g.tube(bike, Vector3(0.99, 2.64, 0), Vector3(0.82, 2.79, side * 0.53), 0.049, METAL)
		g.ellipsoid(bike, Vector3(0.82, 2.79, side * 0.53), Vector3(0.11, 0.079, 0.105), RUBBER)
		build_leg(side)

	scanner = g.group(bike, Vector3(2.035, 2.14, 0))
	g.box(scanner, Vector3.ZERO, Vector3(0.15, 0.161, 0.88), RUBBER)
	for index in 17:
		var segment := g.box(scanner, Vector3(0.073, 0.001, (index - 8) * 0.047), Vector3(0.047, 0.106, 0.040), "ff0c30")
		var led := g.paint("ff0c30").duplicate() as ShaderMaterial
		segment.material_override = led
		scanner_segments.append(led)
	horn_anchor = g.group(bike, Vector3(1.1, 2.84, 0.38))
	g.pick_box(bike, Vector3(1.14, 2.76, 0), Vector3(0.58, 0.35, 1.19), "horn")
	var dock := g.group(bike, Vector3(1.42, 2.52, 0.0))
	g.box(dock, Vector3.ZERO, Vector3(0.42, 0.11, 0.40), SLATE)
	g.pick_box(dock, Vector3(0.0, 0.18, 0), Vector3(0.42, 0.42, 0.48), "cell")
	dock_cell = cell(dock)
	dock_cell.position.y = 0.16


func shell(sections: Array[Vector4], color: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in sections.size() - 1:
		for side in 12:
			var a := shell_point(sections[index], side)
			var b := shell_point(sections[index + 1], side)
			var c := shell_point(sections[index + 1], side + 1)
			var d := shell_point(sections[index], side + 1)
			for point in [a, b, c, a, c, d]:
				surface.add_vertex(point)
	for cap in [sections.front(), sections.back()]:
		for side in 12:
			var rim_a := shell_point(cap, side)
			var rim_b := shell_point(cap, side + 1)
			var center := Vector3(cap.x, cap.y, 0)
			for point in ([center, rim_a, rim_b] if cap == sections.front() else [center, rim_b, rim_a]):
				surface.add_vertex(point)
	surface.index()
	surface.generate_normals()
	g.mesh(bike, surface.commit(), g.paint(color, 0.04, 0.0, 0.84))


func shell_point(section: Vector4, side: int) -> Vector3:
	var angle := side * TAU / 12.0
	return Vector3(section.x, section.y + cos(angle) * section.z, sin(angle) * section.w)


func build_leg(side: int) -> void:
	var hip := Vector3(-0.44, 2.98, side * 0.35)
	var knee := Vector3(0.32, 2.34, side * 0.58)
	var ankle := Vector3(0.05, 1.67, side * 0.61)
	g.tube(bike, hip, knee, 0.107, CREAM)
	g.ellipsoid(bike, knee, Vector3(0.15, 0.16, 0.14), SLATE)
	g.tube(bike, knee, ankle, 0.078, METAL)
	g.tube(bike, knee + Vector3(0, 0, side * 0.08), ankle + Vector3(0, 0, side * 0.08), 0.021, SEA).material_override = g.paint(SEA, 0.0, 1.0)
	g.ellipsoid(bike, ankle + Vector3(0.08, -0.022, 0), Vector3(0.24, 0.081, 0.108), SLATE)
	g.tube(bike, Vector3(ankle.x, 1.57, side * 0.38), Vector3(ankle.x, 1.57, side * 0.75), 0.05, METAL)


func cell(parent: Node3D) -> Node3D:
	var model := g.group(parent)
	g.box(model, Vector3.ZERO, Vector3(0.28, 0.19, 0.22), METAL)
	for side: int in [-1, 1]:
		g.box(model, Vector3(side * 0.125, 0, 0), Vector3(0.065, 0.23, 0.25), SLATE)
		g.box(model, Vector3(0.0, 0.01, side * 0.118), Vector3(0.17, 0.093, 0.036), SEA, 1.0)
	g.box(model, Vector3(0, 0.102, 0), Vector3(0.15, 0.022, 0.13), "fda9ff", 1.0)
	return model


# Layer the feathers over the body, then mount mechanical accents on the same pivots.
func build_bird() -> void:
	bird = g.group(bike)
	g.ellipsoid(bird, Vector3(-0.29, 3.17, 0), Vector3(0.87, 0.56, 0.53), CREAM, 0.12)
	g.ellipsoid(bird, Vector3(0.21, 3.33, 0), Vector3(0.54, 0.49, 0.45), WHITE, 0.46)
	tail = g.group(bird, Vector3(-0.88, 3.17, 0))
	for index in 5:
		g.ellipsoid(tail, Vector3(-0.27, 0.065, (index - 2) * 0.125), Vector3(0.40, 0.077, 0.10), WHITE if index % 2 else CREAM, -0.19)
	g.ellipsoid(bird, Vector3(0.62, 3.68, 0), Vector3(0.27, 0.55, 0.25), CREAM, -0.52)
	g.ellipsoid(bird, Vector3(0.73, 4.12, 0), Vector3(0.23, 0.40, 0.224), WHITE, 0.34)
	wave_wing = wing(1)
	far_wing = wing(-1)
	g.ellipsoid(bird, Vector3(0.75, 4.08, 0), Vector3(0.25, 0.116, 0.251), RED, 0.27)
	g.ellipsoid(bird, Vector3(0.58, 4.06, 0.22), Vector3(0.13, 0.11, 0.11), "c32486")
	for index in 7:
		scarf.append(g.box(bird, Vector3.ZERO, Vector3(0.23, 0.115 - index * 0.008, 0.043), RED if index < 5 else "fc58bd"))

	# The neck pivot controls the gaze. The lower bill responds to the visor pulse.
	head = g.group(bird, Vector3(0.66, 4.35, 0))
	g.ellipsoid(head, Vector3(0.08, 0.23, 0), Vector3(0.39, 0.33, 0.32), WHITE, -0.13)
	for index in 3:
		g.ellipsoid(head, Vector3(-0.23, 0.51 - index * 0.035, (index - 1) * 0.10), Vector3(0.25, 0.041, 0.062), CREAM, -0.51 + index * 0.13)
	# The wraparound lenses and temple arms ride on the head joint.
	for side: int in [-1, 1]:
		var lens := g.ellipsoid(head, Vector3(0.29, 0.32, side * 0.278), Vector3(0.174, 0.133, 0.065), SLATE, -0.16)
		lens.material_override = g.paint("111e47", 0.0, 0.0, 1.0)
		g.tube(head, Vector3(0.185, 0.389, side * 0.321), Vector3(0.421, 0.358, side * 0.319), 0.016, SEA).material_override = g.paint(SEA, 0.0, 0.92)
		g.tube(head, Vector3(-0.246, 0.345, side * 0.257), Vector3(0.190, 0.363, side * 0.319), 0.032, SLATE)
		g.ellipsoid(head, Vector3(-0.19, 0.263, side * 0.264), Vector3(0.117, 0.121, 0.066), METAL)
		g.ellipsoid(head, Vector3(-0.19, 0.263, side * 0.319), Vector3(0.071, 0.073, 0.024), "ff47d2", 0.0, 1.0)
	g.tube(head, Vector3(0.39, 0.34, -0.27), Vector3(0.39, 0.34, 0.27), 0.031, SLATE)
	g.tube(head, Vector3(-0.23, 0.30, 0.29), Vector3(-0.39, 0.57, 0.32), 0.018, METAL)
	g.ellipsoid(head, Vector3(-0.39, 0.57, 0.32), Vector3.ONE * 0.032, SEA, 0.0, 1.0)

	var bill := g.group(head, Vector3(0.31, 0.19, 0))
	bill.rotation.z = -0.21
	g.ellipsoid(bill, Vector3(0.65, 0, 0), Vector3(0.77, 0.105, 0.19), "e5a56d")
	g.ellipsoid(bill, Vector3(1.35, -0.022, 0), Vector3(0.137, 0.078, 0.117), "a7527d", -0.48)
	jaw = g.group(bill)
	g.ellipsoid(jaw, Vector3(0.65, -0.115, 0), Vector3(0.74, 0.044, 0.153), "8c5580")
	pouch = g.ellipsoid(jaw, Vector3(0.62, -0.171, 0), Vector3(0.64, 0.175, 0.167), "c480a5", 0.10)
	g.pick_box(bird, Vector3(-0.24, 3.25, 0), Vector3(1.7, 0.93, 1.19), "scan")
	g.pick_box(head, Vector3(0.68, 0.18, 0), Vector3(1.92, 0.73, 0.67), "scan")


func wing(side: int) -> Node3D:
	var wing_joint := g.group(bird, Vector3(0.22, 3.46, side * 0.37))
	g.ellipsoid(wing_joint, Vector3(-0.44, -0.12, side * 0.11), Vector3(0.71, 0.30, 0.16), CREAM, 0.17)
	for index in 5:
		g.ellipsoid(wing_joint, Vector3(-0.64 - index * 0.065, -0.22 + index * 0.088, side * 0.17), Vector3(0.44, 0.07, 0.067), SLATE, 0.11 + index * 0.11)
	g.ellipsoid(wing_joint, Vector3(-0.33, -0.02, side * 0.21), Vector3(0.54, 0.20, 0.083), WHITE, 0.21)
	var plate := g.ellipsoid(wing_joint, Vector3(-0.32, 0.038, side * 0.275), Vector3(0.36, 0.134, 0.049), SLATE, 0.22)
	plate.material_override = g.paint(SLATE, 0.0, 0.0, 0.84)
	for index in 3:
		g.box(wing_joint, Vector3(-0.45 + index * 0.10, 0.043 + index * 0.021, side * 0.318),
			Vector3(0.15, 0.021, 0.027), SEA, 1.0).rotation.z = 0.53
	return wing_joint


func animate(time: float, spin: float, throttle: float, lean: float, hop: float,
		wave: float, scan: float, charge: float, horn: float, aim: Vector2) -> void:
	position.y = hop * 0.44
	rotation.x = lean
	pivot.rotation.z = hop * 0.19
	for wheel in wheels:
		wheel.rotation.z = -spin
	bird.position.y = sin(time * 10.0) * 0.014
	wave_wing.rotation.x = wave * (-0.8 + sin(time * 13.0) * 0.19)
	wave_wing.rotation.z = -wave * (1.80 + sin(time * 13.0) * 0.18)
	far_wing.rotation.y = sin(time * 3.2) * 0.04
	tail.rotation.z = sin(time * 4.2) * 0.045
	head.rotation.y = aim.x
	head.rotation.z = aim.y + sin(time * 1.9) * 0.027 + scan * 0.08
	jaw.rotation.z = -scan * 0.12
	pouch.scale.y = 0.175 + charge * 0.06
	pouch.scale.z = 0.167 + charge * 0.048
	for index in scarf.size():
		var wind := time * (4.0 + throttle * 5.4) - index * 0.8
		scarf[index].position = Vector3(0.53 - index * 0.192, 4.06 - index * 0.019 + sin(wind) * index * 0.024, 0.22 + index * 0.037)
		scarf[index].rotation.z = cos(wind) * index * 0.098
	dock_cell.rotation.y = time * 1.4
	dock_cell.position.y = 0.18 + sin(time * 4.3) * 0.045

	# A triangular phase sweeps the bright core across the bar and back.
	var cycle := fposmod(time * (0.63 + throttle * 0.27), 1.0)
	var cursor := (1.0 - absf(cycle * 2.0 - 1.0)) * (scanner_segments.size() - 1)
	for index in scanner_segments.size():
		var intensity := exp(-absf(cursor - index) * 0.72)
		scanner_segments[index].set_shader_parameter("glow", 0.23 + intensity * 1.54 + horn * 0.15)


func scanner_point() -> Vector3:
	return scanner.to_global(Vector3(0.11, 0.0, 0.0))
