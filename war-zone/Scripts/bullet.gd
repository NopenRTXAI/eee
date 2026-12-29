extends Node3D

# سرعة الرصاصة
var speed: float = 65.0

# اتجاه الرصاصة
var direction: Vector3 = Vector3.FORWARD

# مكان انتهاء الطلقة
var target_position: Vector3 = Vector3.ZERO

# هل أصابت شيئًا؟
var has_target: bool = false

# طول الخط الضوئي
var trail_length: float = 0.7

var trail: MeshInstance3D
var previous_position: Vector3


func _ready():
	previous_position = global_position

	# صناعة الخط الضوئي
	trail = MeshInstance3D.new()
	trail.name = "BulletTrail"

	get_tree().current_scene.add_child(trail)

	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.1)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = Color(1.0, 0.6, 0.0)
	material.emission_energy_multiplier = 4.0

	trail.material_override = material

	# حذف الرصاصة بعد ثلاث ثوان
	get_tree().create_timer(3.0).timeout.connect(
		_remove_bullet
	)


func _process(delta):
	previous_position = global_position

	# تحريك الرصاصة
	var movement = direction.normalized() * speed * delta

	if has_target:
		var distance = global_position.distance_to(
			target_position
		)

		if distance <= movement.length():
			global_position = target_position
			create_impact()
			_remove_bullet()
			return

	global_position += movement

	update_trail()


func update_trail():
	if not is_instance_valid(trail):
		return

	var mesh = CylinderMesh.new()

	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.025
	mesh.height = trail_length

	trail.mesh = mesh

	var end_point = global_position
	var start_point = end_point - direction.normalized() * trail_length

	trail.global_position = (start_point + end_point) / 2.0

	var trail_direction = end_point - start_point

	if trail_direction.length() > 0.001:
		trail.quaternion = Quaternion(
			Vector3.UP,
			trail_direction.normalized()
		)


func create_impact():
	var spark = MeshInstance3D.new()
	spark.name = "ImpactSpark"

	var sphere = SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26

	spark.mesh = sphere

	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.7, 0.1)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = Color(1.0, 0.5, 0.0)
	material.emission_energy_multiplier = 5.0

	spark.material_override = material

	get_tree().current_scene.add_child(spark)

	spark.global_position = target_position

	# تكبير الشرارة ثم إخفاؤها
	spark.scale = Vector3(0.2, 0.2, 0.2)

	var tween = create_tween()

	tween.tween_property(
		spark,
		"scale",
		Vector3(1.5, 1.5, 1.5),
		0.08
	)

	tween.tween_property(
		spark,
		"scale",
		Vector3.ZERO,
		0.15
	)

	tween.tween_callback(spark.queue_free)


func _remove_bullet():
	if is_instance_valid(trail):
		trail.queue_free()

	queue_free()
