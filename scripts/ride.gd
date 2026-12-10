extends Control

## Coordinates the native-resolution world, camera, HUD, soundtrack, and ride state.

const Geo := preload("res://scripts/geometry.gd")
const Rider := preload("res://scripts/rider.gd")
const Countryside := preload("res://scripts/countryside.gd")
const START_THROTTLE := 0.44
const MOON_DIRECTION := Vector3(-0.68, 0.17, -1.0)
const SHOTS := [
	Vector3(0.62, 0.102, 9.65), Vector3(1.03, 0.16, 9.85),
	Vector3(-0.49, 0.17, 10.35), Vector3(0.56, 0.08, 9.10),
	Vector3(0.10, 0.28, 10.60),
]
const ICE := Color("#def6ff")
const MUTED := Color("#a6a7cd")
const CYAN := Color("#70f6ff")

var g := Geo.new()
var viewport: SubViewport
var screen: TextureRect
var post: ShaderMaterial
var camera: Camera3D
var rider: Rider
var countryside: Countryside
var telemetry: Label
var cell_count: Label
var boot_card: Panel
var boot_text: Label
var emote: Label
var audio: AudioStreamPlayer
var sounds: Dictionary = {}
var flying_cell: Node3D
var scan_rings: Array[MeshInstance3D] = []
var music: AudioStreamPlayer
var music_muted := false
var last_frame_size := Vector2i.ZERO

var time := 0.0
var boot_time := 0.0
var throttle := START_THROTTLE
var spin := 0.0
var travel := 0.0
var cells_charged := 0
var toss_time := -99.0
var cell_from_dock := false
var cell_origin := Vector3.ZERO
var hop_time := -99.0
var wave_time := -99.0
var scan_time := -99.0
var horn_time := -99.0
var charge_time := -99.0
var emote_until := 0.0
var emote_anchor: Node3D
var wave := 0.0
var aim := Vector2.ZERO
var orbit := Vector2.ZERO
var zoom := 1.0
var pointer := Vector2.ZERO
var last_motion := -99.0
var last_orbit := -99.0
var press_at := Vector2.ZERO
var press_orbit := Vector2.ZERO
var pressed := false
var dragged := false


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(1152, 648)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world := Node3D.new()
	world.name = "RideWorld"
	viewport.add_child(world)
	countryside = Countryside.new()
	world.add_child(countryside)
	countryside.build(g)
	rider = Rider.new()
	world.add_child(rider)
	rider.build(g)
	flying_cell = rider.cell(world)
	flying_cell.hide()
	var scan_mesh := TorusMesh.new()
	scan_mesh.inner_radius = 0.97
	scan_mesh.outer_radius = 1.0
	scan_mesh.rings = 64
	scan_mesh.ring_segments = 8
	for index in 3:
		var ring := g.mesh(world, scan_mesh, g.paint("2eefff", 0.0, 1.0))
		ring.hide()
		scan_rings.append(ring)
	camera = Camera3D.new()
	camera.fov = 39.0
	camera.near = 0.15
	camera.far = 115.0
	world.add_child(camera)
	camera.current = true
	update_camera(0.0)
	build_interface()
	audio = AudioStreamPlayer.new()
	add_child(audio)
	for action in ["horn", "scan", "charge"]:
		sounds[action] = synthesize(action)
	music = AudioStreamPlayer.new()
	music.stream = preload("res://audio/after_hours.ogg")
	music.volume_db = -12.0
	add_child(music)
	if not OS.has_feature("web"):
		music.play()
	get_window().size_changed.connect(resize_world)
	resize_world()


func resize_world() -> void:
	# Match the physical window pixels inside Godot's aspect-preserving canvas.
	var window_pixels := Vector2(get_window().size)
	var scale := minf(window_pixels.x / size.x, window_pixels.y / size.y)
	var output := Vector2i((size * scale).round()).max(Vector2i(2, 2))
	if output != last_frame_size:
		viewport.size = output
		last_frame_size = output


func build_interface() -> void:
	screen = TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = preload("res://shaders/neon_lens.gdshader")
	post.set_shader_parameter("reveal", 0.0)
	screen.material = post
	add_child(screen)
	panel(Vector2(24, 21), Vector2(280, 71), Color("#101127e9"), 5)
	caption("PELICAN NEON", Vector2(39, 27), 25, ICE)
	telemetry = caption("", Vector2(40, 61), 15, CYAN)
	panel(Vector2(size.x - 202, 21), Vector2(178, 71), Color("#101127e9"), 5)
	caption("POWER CELLS", Vector2(size.x - 186, 30), 14, MUTED)
	cell_count = caption("00", Vector2(size.x - 186, 48), 25, CYAN)
	panel(Vector2(24, size.y - 71), Vector2(size.x - 48, 53), Color("#101127ec"), 5)
	caption("DRAG  Orbit     UP/DOWN or SCROLL  Throttle     SHIFT+SCROLL  Zoom     SPACE  Stunt",
		Vector2(41, size.y - 65), 13, ICE)
	caption("W  Wave     S  Scan     H  Horn     C  Power cell     M  Music     R  Replay",
		Vector2(41, size.y - 42), 13, CYAN)
	emote = caption("", Vector2.ZERO, 19, CYAN)
	emote.add_theme_color_override("font_outline_color", Color("#15112d"))
	emote.add_theme_constant_override("outline_size", 6)
	emote.hide()
	boot_card = panel((size - Vector2(262, 77)) * 0.5, Vector2(262, 77), Color("#101127f4"), 5)
	boot_text = Label.new()
	boot_text.position = Vector2(16, 12)
	boot_text.size = Vector2(230, 52)
	boot_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boot_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boot_text.add_theme_font_size_override("font_size", 17)
	boot_text.add_theme_color_override("font_color", CYAN)
	boot_card.add_child(boot_text)


func panel(at: Vector2, dimensions: Vector2, color: Color, radius: int) -> Panel:
	var control := Panel.new()
	control.position = at
	control.size = dimensions
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#55dfff55")
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	control.add_theme_stylebox_override("panel", style)
	add_child(control)
	return control


func caption(value: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _process(delta: float) -> void:
	time += delta
	var speed := lerpf(3.0, 15.0, throttle)
	spin += speed / 0.98 * delta
	travel += speed * delta
	var hop := sin(clampf((time - hop_time) / 0.76, 0.0, 1.0) * PI)
	var scan := sin(clampf((time - scan_time) / 0.64, 0.0, 1.0) * PI)
	var glide := fposmod(time, 13.0) > 11.6
	var charge_age := time - charge_time
	var charge := clampf(charge_age * 6.0, 0.0, 1.0) * exp(-charge_age * 1.8)
	wave = lerpf(wave, 1.0 if time - wave_time < 2.2 or glide else 0.0, minf(delta * 6.0, 1.0))
	var horn_pulse := exp(-(time - horn_time) * 4.0)
	var slope := Countryside.slope(travel)
	rider.rotation.y = -atan(slope)
	var curve := Countryside.slope(travel + 0.5) - Countryside.slope(travel - 0.5)
	var lean := clampf(curve * speed * speed * 0.26, -0.29, 0.29)
	update_aim(delta, glide)
	rider.animate(time, spin, throttle, lean, hop, wave, scan, charge, horn_pulse, aim)
	countryside.update_world(travel, time, hop)
	update_camera(delta)
	update_effects(time - toss_time)
	var scanner_point := rider.scanner_point()
	var camera_side := (camera.position - scanner_point).normalized().dot(rider.scanner.global_basis.x.normalized())
	update_flare("scanner", scanner_point, smoothstep(0.04, 0.80, camera_side) * (0.50 + horn_pulse * 0.45))
	update_flare("beacon", camera.position + MOON_DIRECTION.normalized() * 92.0, 0.44)
	update_interface(speed)


func update_flare(prefix: String, point: Vector3, strength: float) -> void:
	var visible := not camera.is_position_behind(point)
	var uv := project(point) / screen.size if visible else Vector2(-1, -1)
	if not Rect2(Vector2(-0.08, -0.08), Vector2(1.16, 1.16)).has_point(uv):
		strength = 0.0
	post.set_shader_parameter(prefix + "_uv", uv)
	post.set_shader_parameter(prefix + "_strength", strength)


func update_aim(delta: float, glide: bool) -> void:
	var target := Vector2(sin(time * 0.75) * 0.12, sin(time * 1.15) * 0.048)
	if flying_cell.visible:
		var direction := rider.head.to_local(flying_cell.global_position)
		target = Vector2(clampf(atan2(-direction.z, maxf(direction.x, 0.35)), -0.65, 0.65),
			clampf(atan2(direction.y, maxf(direction.x, 0.47)) * 0.57, -0.28, 0.48))
	elif time - last_motion < 2.4 and not pressed:
		var to_mouse := (pointer - project(rider.head.global_position)) / screen.size
		target = Vector2(clampf(-0.33 - to_mouse.x, -0.64, 0.25), clampf(-to_mouse.y * 0.68, -0.20, 0.26))
	elif glide:
		target.x = -0.58
	aim = aim.lerp(target, minf(delta * 6.0, 1.0))


func update_camera(delta: float) -> void:
	if not pressed and time - last_orbit > 3.2:
		orbit = orbit.lerp(Vector2.ZERO, minf(delta * 1.2, 1.0))
	var shot := floori(time / 12.0) % SHOTS.size()
	# Hold each shot for nine seconds and blend to the next over the final three.
	var blend := smoothstep(9.0, 12.0, fposmod(time, 12.0))
	var view: Vector3 = SHOTS[shot].lerp(SHOTS[(shot + 1) % SHOTS.size()], blend)
	var yaw := view.x + orbit.x + sin(time * 0.23) * 0.045
	var pitch := clampf(view.y + orbit.y, -0.09, 1.06)
	var focus := Vector3(0.14, 2.48, 0.0)
	camera.position = focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * view.z * zoom
	camera.look_at(focus)


func update_effects(toss_age: float) -> void:
	if flying_cell.visible:
		var progress := clampf(toss_age / 1.10, 0.0, 1.0)
		var start := rider.dock_cell.global_position if cell_from_dock else cell_origin
		var socket := rider.head.to_global(Vector3(-0.19, 0.27, 0.34))
		flying_cell.position = start.lerp(socket, smoothstep(0.0, 1.0, progress))
		flying_cell.position.y += sin(progress * PI) * (1.45 if cell_from_dock else 0.75)
		flying_cell.rotation = Vector3(progress * TAU, progress * TAU * 1.7, progress * PI)
		if progress >= 1.0:
			flying_cell.hide()
			rider.dock_cell.show()
			cells_charged += 1
			charge_time = time
			play("charge")
			pop("CELL SYNCED", rider.head)
	for index in scan_rings.size():
		var age := time - scan_time - index * 0.13
		var ring := scan_rings[index]
		ring.visible = age > 0.0 and age < 0.48
		if ring.visible:
			ring.position = rider.head.global_position + Vector3(0.16, 0.22, 0.0)
			ring.scale = Vector3.ONE * (0.24 + age * 3.28)
			ring.rotation = Vector3(0.19 + index * 0.21, 0.0, -0.34 + index * 0.22)


func update_interface(speed: float) -> void:
	var age := time - boot_time
	post.set_shader_parameter("reveal", smoothstep(0.15, 1.25, age))
	boot_card.visible = age < 1.19
	boot_card.modulate.a = 1.0 - smoothstep(0.75, 1.19, age)
	boot_text.text = "PELICAN NEON\n" + ("LINKING VISOR" if age < 0.47 else "AFTER HOURS")
	telemetry.text = "%03d KM/H    %02d%% THROTTLE" % [roundi(speed * 8.4), roundi(throttle * 100.0)]
	cell_count.text = "%02d" % cells_charged
	emote.visible = time < emote_until and is_instance_valid(emote_anchor)
	if emote.visible:
		var at := emote_anchor.global_position + Vector3(0, 0.52 + (1.0 - emote_until + time) * 0.45, 0)
		emote.visible = not camera.is_position_behind(at)
		emote.position = (project(at) - emote.size * 0.5).clamp(Vector2(32, 96), size - Vector2(145, 95))
		emote.modulate.a = smoothstep(0.0, 0.26, emote_until - time)


func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * screen.size / Vector2(viewport.size)


func _input(event: InputEvent) -> void:
	if screen == null:
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		if not music_muted and not music.playing and not (event is InputEventKey and event.keycode == KEY_M):
			music.play()
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP: throttle = clampf(throttle + 0.06, 0.0, 1.0)
			KEY_DOWN: throttle = clampf(throttle - 0.06, 0.0, 1.0)
			KEY_SPACE:
				if not event.echo and time - hop_time > 0.9:
					hop_time = time
			KEY_W:
				if not event.echo:
					wave_time = time
			KEY_S, KEY_H, KEY_C:
				if not event.echo:
					perform({ KEY_S: "scan", KEY_H: "horn", KEY_C: "cell" }[event.keycode])
			KEY_M:
				if not event.echo:
					music_muted = not music_muted
					if not music_muted and not music.playing:
						music.play()
					music.stream_paused = music_muted
			KEY_R:
				if not event.echo:
					boot_time = time
	elif event is InputEventMouseMotion:
		pointer = event.position
		last_motion = time
		if pressed:
			var movement: Vector2 = event.position - press_at
			dragged = dragged or movement.length() > 6.0
			if dragged:
				orbit = press_orbit + Vector2(-movement.x * 0.007, movement.y * 0.005)
				orbit.y = clampf(orbit.y, -0.28, 0.96)
				last_orbit = time
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed = true
				dragged = false
				press_at = event.position
				press_orbit = orbit
			elif pressed:
				pressed = false
				if not dragged and Rect2(Vector2(0, 92), Vector2(size.x, size.y - 163)).has_point(event.position):
					click_at(event.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			var amount: float = event.factor if event.factor > 0.0 else 1.0
			if event.shift_pressed:
				zoom = clampf(zoom * pow(0.92, direction * amount), 0.60, 1.80)
			else:
				throttle = clampf(throttle + direction * amount * 0.04, 0.0, 1.0)


func click_at(position_on_screen: Vector2) -> void:
	# Convert HUD coordinates to the 3D viewport before casting the picking ray.
	var pixel := position_on_screen * Vector2(viewport.size) / screen.size
	var start := camera.project_ray_origin(pixel)
	var direction := camera.project_ray_normal(pixel)
	var query := PhysicsRayQueryParameters3D.create(start, start + direction * 40.0, Geo.PICK_LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var action: String = "cell" if hit.is_empty() else hit.collider.get_meta("action")
	perform(action, not hit.is_empty() and action == "cell")


func perform(action: String, from_dock := false) -> void:
	match action:
		"scan":
			scan_time = time
			play("scan")
			pop("VISOR SCAN", rider.head)
		"horn":
			horn_time = time
			play("horn")
			pop("HORN", rider.horn_anchor)
		"cell":
			if not flying_cell.visible:
				toss_time = time
				cell_from_dock = from_dock
				cell_origin = rider.head.global_position + Vector3(2.90, 0.75, 1.02)
				flying_cell.position = rider.dock_cell.global_position if from_dock else cell_origin
				flying_cell.show()
				if from_dock:
					rider.dock_cell.hide()


func pop(message: String, anchor: Node3D) -> void:
	emote.text = message
	emote.size = Vector2.ZERO
	emote_anchor = anchor
	emote_until = time + 1.20


func play(action: String) -> void:
	audio.stream = sounds[action]
	audio.play()


# Build short mono samples from oscillators and envelopes to distinguish each action.
func synthesize(action: String) -> AudioStreamWAV:
	const RATE := 22050
	var duration := 0.49 if action == "horn" else 0.42
	var frames := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var oscillator := 0.0
	for frame in frames:
		var t := float(frame) / RATE
		var envelope := minf(t * 125.0, 1.0) * pow(1.0 - t / duration, 1.7)
		var sample := 0.0
		match action:
			"horn":
				var a := sin(TAU * t * 293.66)
				var b := sin(TAU * t * 369.99)
				sample = tanh((a + b) * 1.62) * (0.74 + 0.26 * cos(TAU * t * 22.0))
			"scan":
				oscillator += TAU * (330.0 + 1300.0 * t + 80.0 * sin(t * 43.0)) / RATE
				sample = sin(oscillator + 0.9 * sin(oscillator * 2.0)) * (0.61 + 0.39 * sin(TAU * t * 23.0))
			"charge":
				oscillator += TAU * (440.0 * pow(2.0, floor(t * 11.0) / 4.0)) / RATE
				sample = sin(oscillator) * 0.65 + sin(oscillator * 2.0) * 0.22
		data.encode_s16(frame * 2, int(sample * envelope * 8500.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
