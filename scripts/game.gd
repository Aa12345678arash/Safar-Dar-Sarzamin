extends Node3D


var camera: Camera3D
var status_label: Label
var info_label: Label
var quiz_button: Button
var current_stop := 0
var stops: Array = []
var marker_nodes: Array[MeshInstance3D] = []

func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/route_data.json"))
	stops = parsed.get("stops", []) if parsed is Dictionary else []
	_build_world()
	_build_ui()
	_show_stop(0)

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 0.95)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 70)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.22, 0.42, 0.24)
	ground.material_override = grass
	ground.position.y = -0.12
	add_child(ground)

	camera = Camera3D.new()
	camera.position = Vector3(0, 8, 15)
	camera.rotation_degrees = Vector3(-24, 0, 0)
	camera.current = true
	add_child(camera)

	for i in range(stops.size()):
		var marker := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.65
		sphere.height = 1.3
		marker.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.68, 0.25) if i == 0 else Color(0.35, 0.65, 0.82)
		marker.material_override = mat
		marker.position = Vector3((i - 2) * 5.0, 0.75, 0)
		add_child(marker)
		marker_nodes.append(marker)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 20)
	panel.size = Vector2(480, 210)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 23)
	layout.add_child(status_label)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(440, 95)
	layout.add_child(info_label)
	var buttons := HBoxContainer.new()
	layout.add_child(buttons)
	var previous := Button.new()
	previous.text = "ایستگاه قبلی"
	previous.pressed.connect(func(): _show_stop(maxi(0, current_stop - 1)))
	buttons.add_child(previous)
	var next := Button.new()
	next.text = "ایستگاه بعدی"
	next.pressed.connect(func(): _show_stop(mini(stops.size() - 1, current_stop + 1)))
	buttons.add_child(next)
	quiz_button = Button.new()
	quiz_button.text = "پرسش دانستنی"
	quiz_button.pressed.connect(_show_quiz)
	buttons.add_child(quiz_button)

func _show_stop(index: int) -> void:
	if stops.is_empty():
		status_label.text = "اطلاعات مسیر بارگذاری نشد"
		return
	current_stop = clampi(index, 0, stops.size() - 1)
	var stop: Dictionary = stops[current_stop]
	status_label.text = "ایستگاه %d از %d: %s" % [current_stop + 1, stops.size(), stop.get("name", "")]
	info_label.text = "%s\n\n%s" % [stop.get("province", ""), stop.get("description", "")]
	for i in range(marker_nodes.size()):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.95, 0.72, 0.22) if i == current_stop else Color(0.35, 0.65, 0.82)
		marker_nodes[i].material_override = material
		camera.position.x = marker_nodes[current_stop].position.x * 0.35

func _show_quiz() -> void:
	var stop: Dictionary = stops[current_stop]
	var questions: Array = stop.get("questions", [])
	if questions.is_empty():
		info_label.text = "برای این ایستگاه هنوز پرسشی ثبت نشده است."
		return
	var q: Dictionary = questions[0]
	var options: Array = q.get("options", [])
	var prompt := "%s\n\n%s" % [q.get("question", ""), "\n".join(options)]
	info_label.text = prompt + "\n\nپاسخ درست: " + str(q.get("answer", ""))
