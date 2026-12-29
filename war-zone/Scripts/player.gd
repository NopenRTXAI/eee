extends CharacterBody3D

# ==================================
# إعدادات اللاعب
# ==================================

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.002

var gravity = 9.8


# ==================================
# إعدادات السلاح
# ==================================

var ammo = 30
var max_ammo = 30

var damage = 25

var is_reloading = false
var can_shoot = true

var fire_delay = 0.12

var weapon_start_position: Vector3
var weapon_start_rotation: Vector3

var recoil_tween: Tween
var reload_tween: Tween
var flash_tween: Tween


# ==================================
# العقد
# ==================================

@onready var camera = $Camera3D

@onready var weapon = $Camera3D/Weapon

@onready var shoot_ray = $Camera3D/ShootRay

@onready var bullet_spawn = $Camera3D/Weapon/BulletSpawn

@onready var muzzle_flash = $Camera3D/Weapon/MuzzleFlash

@onready var ammo_label = $HUD/AmmoLabel


# ==================================
# مشهد الرصاصة
# ==================================

var bullet_scene = preload("res://Scenes/bullet.tscn")


# ==================================
# بداية اللعبة
# ==================================

func _ready():

	add_to_group("player")

	Input.set_mouse_mode(
		Input.MOUSE_MODE_CAPTURED
	)

	weapon_start_position = weapon.position
	weapon_start_rotation = weapon.rotation

	muzzle_flash.visible = false

	shoot_ray.add_exception(self)

	update_ammo()

	weapon.position = weapon_start_position + Vector3(0, -0.5, 0)

	var intro = create_tween()

	intro.tween_property(
		weapon,
		"position",
		weapon_start_position,
		0.6
	).set_trans(Tween.TRANS_SINE)


# ==================================
# التحكم بالماوس والأزرار
# ==================================

func _unhandled_input(event):

	if event is InputEventMouseMotion:

		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			rotate_y(
				-event.relative.x * MOUSE_SENSITIVITY
			)

			camera.rotate_x(
				-event.relative.y * MOUSE_SENSITIVITY
			)

			camera.rotation.x = clamp(
				camera.rotation.x,
				deg_to_rad(-90),
				deg_to_rad(90)
			)


	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT:

			if event.pressed:

				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					shoot()


	if event is InputEventKey:

		if event.pressed and not event.echo:

			if event.keycode == KEY_ESCAPE:

				Input.set_mouse_mode(
					Input.MOUSE_MODE_VISIBLE
				)

			if event.keycode == KEY_ENTER:

				Input.set_mouse_mode(
					Input.MOUSE_MODE_CAPTURED
				)

			if event.keycode == KEY_R:
				reload()


# ==================================
# حركة اللاعب
# ==================================

func _physics_process(delta):

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
        "ui_down"
	)

	var direction = (
		transform.basis *
		Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED

	else:
		velocity.x = move_toward(
			velocity.x,
			0,
			SPEED
		)

		velocity.z = move_toward(
			velocity.z,
			0,
			SPEED
		)

	move_and_slide()


# ==================================
# إطلاق النار
# ==================================

func shoot():

	if is_reloading:
		return

	if not can_shoot:
		return

	if ammo <= 0:
		reload()
		return

	can_shoot = false

	ammo -= 1

	update_ammo()

	# فحص الإصابة
	shoot_ray.force_raycast_update()

	# إنشاء الرصاصة المرئية
	var bullet = bullet_scene.instantiate()

	get_tree().current_scene.add_child(bullet)

	bullet.global_position = bullet_spawn.global_position

	bullet.direction = -camera.global_transform.basis.z

	# ==============================
	# إصابة العدو
	# ==============================

	if shoot_ray.is_colliding():

		bullet.has_target = true

		bullet.target_position = shoot_ray.get_collision_point()

		var target = shoot_ray.get_collider()

		print("أصبت: ", target.name)

		# التأكد أن الجسم يستطيع استقبال الضرر
		if target.has_method("take_damage"):

			target.take_damage(damage)

			print("ضرر الطلقة: ", damage)

	else:
		bullet.has_target = false

	# أنيميشن إطلاق النار
	play_recoil()

	# وميض السلاح
	play_muzzle_flash()

	await get_tree().create_timer(fire_delay).timeout

	can_shoot = true


# ==================================
# أنيميشن ارتداد السلاح
# ==================================

func play_recoil():

	if recoil_tween and recoil_tween.is_running():
		recoil_tween.kill()

	weapon.position = weapon_start_position

	recoil_tween = create_tween()

	recoil_tween.tween_property(
		weapon,
		"position",
		weapon_start_position + Vector3(0, 0.025, -0.07),
		0.045
	)

	recoil_tween.tween_property(
		weapon,
		"position",
		weapon_start_position,
		0.12
	).set_trans(Tween.TRANS_SINE)


# ==================================
# وميض إطلاق النار
# ==================================

func play_muzzle_flash():

	if flash_tween and flash_tween.is_running():
		flash_tween.kill()

	muzzle_flash.visible = true

	muzzle_flash.light_energy = 5.0

	flash_tween = create_tween()

	flash_tween.tween_property(
		muzzle_flash,
		"light_energy",
		0.0,
		0.09
	)

	flash_tween.tween_callback(
		func(): muzzle_flash.visible = false
	)


# ==================================
# إعادة تعبئة السلاح
# ==================================

func reload():

	if is_reloading:
		return

	if ammo == max_ammo:
		return

	is_reloading = true
	can_shoot = false

	print("جاري تعبئة السلاح!")

	if recoil_tween and recoil_tween.is_running():
		recoil_tween.kill()

	if reload_tween and reload_tween.is_running():
		reload_tween.kill()

	weapon.position = weapon_start_position
	weapon.rotation = weapon_start_rotation

	reload_tween = create_tween()

	reload_tween.tween_property(
		weapon,
		"position",
		weapon_start_position + Vector3(0, -0.12, 0),
		0.2
	)

	reload_tween.tween_property(
		weapon,
		"rotation:z",
		weapon_start_rotation.z + TAU,
		0.8
	).set_trans(Tween.TRANS_SINE)

	reload_tween.tween_property(
		weapon,
		"position",
		weapon_start_position,
		0.4
	)

	await reload_tween.finished

	weapon.rotation = weapon_start_rotation
	weapon.position = weapon_start_position

	ammo = max_ammo

	update_ammo()

	is_reloading = false
	can_shoot = true

	print("اكتملت التعبئة!")


# ==================================
# تحديث الذخيرة
# ==================================

func update_ammo():

	ammo_label.text = (
		str(ammo) +
		" / " +
		str(max_ammo)
	)
