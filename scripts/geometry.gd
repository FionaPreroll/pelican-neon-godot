extends RefCounted

## Shared primitives, material cache, and input hitboxes for the procedural scene.

const PAINT := preload("res://shaders/paint.gdshader")
const PICK_LAYER := 1

var materials: Dictionary = {}
var sphere: SphereMesh
var unit_tube: CylinderMesh
var cube: BoxMesh


# Build unit meshes once. Instance transforms supply the final dimensions and pose.
func _init() -> void:
	sphere = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	unit_tube = CylinderMesh.new()
	unit_tube.top_radius = 1.0
	unit_tube.bottom_radius = 1.0
	unit_tube.height = 1.0
	unit_tube.radial_segments = 16
	unit_tube.rings = 0
	cube = BoxMesh.new()
	cube.size = Vector3.ONE


# Repeated parts share a material when their shader parameters match.
func paint(color: String, grain := 0.0, glow := 0.0, polish := 0.25) -> ShaderMaterial:
	var key := [color, grain, glow, polish]
	if not materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = PAINT
		material.set_shader_parameter("pigment", Color.html(color))
		material.set_shader_parameter("grain", grain)
		material.set_shader_parameter("glow", glow)
		material.set_shader_parameter("polish", polish)
		materials[key] = material
	return materials[key]


func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var part := Node3D.new()
	parent.add_child(part)
	part.position = at
	return part


func mesh(parent: Node3D, shape: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = material
	parent.add_child(part)
	return part


# The shared sphere has a unit radius, so the scale directly sets the three radii.
func ellipsoid(parent: Node3D, at: Vector3, radii: Vector3, color: String, tilt := 0.0, glow := 0.0) -> MeshInstance3D:
	var part := mesh(parent, sphere, paint(color, 0.0, glow))
	part.position = at
	part.scale = radii
	part.rotation.z = tilt
	return part


# The shared cube has unit side lengths, so size is the full extent on each axis.
func box(parent: Node3D, at: Vector3, size: Vector3, color: String, glow := 0.0) -> MeshInstance3D:
	var part := mesh(parent, cube, paint(color, 0.0, glow))
	part.position = at
	part.scale = size
	return part


func tube(parent: Node3D, start: Vector3, end: Vector3, radius: float, color: String) -> MeshInstance3D:
	var part := mesh(parent, unit_tube, paint(color))
	pose_tube(part, start, end, radius)
	return part


# Aim the cylinder's local Y axis along the segment and scale it to reach both endpoints.
func pose_tube(part: Node3D, start: Vector3, end: Vector3, radius: float) -> void:
	var axis := end - start
	var up := axis.normalized()
	var right := up.cross(Vector3.BACK).normalized()
	# A tube parallel to Z needs a different perpendicular axis.
	if right.is_zero_approx():
		right = Vector3.RIGHT
	var forward := right.cross(up)
	part.transform = Transform3D(Basis(right * radius, axis, forward * radius), (start + end) * 0.5)


# Pick areas follow the animated parent and are queried on a dedicated layer.
func pick_box(parent: Node3D, at: Vector3, size: Vector3, action: String) -> void:
	var area := Area3D.new()
	area.collision_layer = PICK_LAYER
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = false
	area.set_meta("action", action)
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	area.add_child(shape)
	parent.add_child(area)
	area.position = at
