extends CharacterBody3D

# ==================================
# إعدادات العدو
# ==================================

var health: int = 100
var max_health: int = 100

var speed: float = 3.0
var gravity: float = 9.8

var chase_distance: float = 30.0
var stop_distance: float = 2.0

var is_dead: bool = false
var is_hurt: bool = false

var player: CharacterBody3D = null

var current_animation: String = ""

var attack_cooldown: float = 2.0
var attack_timer: float = 0.0


# ==================================
# العقد
# ==================================

@onready var body = $Body

@onready var health_label = $HealthLabel

@onready var animation_player: AnimationPlayer = \
	$Body/Zombie_Basic/AnimationPlayer


# ==================================
# بداية اللعبة
# ==================================

func _ready():

	add_to_group("enemies")

	find_player()

	update_health()

	play_animation("Idle")


# ==================================
# البحث عن اللاعب
# ==================================

func find_player():

	var found_player = get_tree().get_first_node_in_group("player")

	if found_player is CharacterBody3D:
		player = found_player
		return

	var world = get_tree().current_scene

	if world:

		var possible_player = world.find_child(
			"Player",
			true,
			false
		)

		if possible_player is CharacterBody3D:
			player = possible_player


# ==================================
# حركة العدو
# ==================================

func _physics_process(delta):

	if is_dead:
		return

	if player == null:
		find_player()

	if not is_on_floor():
		velocity.y -= gravity * delta

	if player == null:
		move_and_slide()
		return

	attack_timer -= delta

	var direction = player.global_position - global_position

	direction.y = 0

	var distance = direction.length()

	# جعل العدو ينظر نحو اللاعب
	if distance > 0.1:

		var look_direction = direction.normalized()

		body.rotation.y = atan2(
			-look_direction.x,
			-look_direction.z
		)

	# ملاحقة اللاعب
	if distance < chase_distance and distance > stop_distance:

		direction = direction.normalized()

		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

		if not is_hurt:
			play_animation("Run")

	else:

		velocity.x = move_toward(
			velocity.x,
			0,
			speed
		)

		velocity.z = move_toward(
			velocity.z,
			0,
			speed
		)

		if not is_hurt:
			play_animation("Idle")

	# أنيميشن الهجوم عند الاقتراب
	if distance <= stop_distance:

		if attack_timer <= 0 and not is_hurt:

			attack_timer = attack_cooldown

			play_attack()

	move_and_slide()


# ==================================
# تشغيل الأنيميشن
# ==================================

func play_animation(animation_name: String):

	if is_dead and animation_name != "Death":
		return

	if current_animation == animation_name:
		return

	if animation_player.has_animation(animation_name):

		current_animation = animation_name

		animation_player.play(animation_name)


# ==================================
# أنيميشن الهجوم
# ==================================

func play_attack():

	is_hurt = true

	play_animation("Idle_Attack")

	await get_tree().create_timer(1.0).timeout

	if is_dead:
		return

	is_hurt = false

	current_animation = ""

	play_animation("Idle")


# ==================================
# استقبال الضرر
# ==================================

func take_damage(amount: int):

	if is_dead:
		return

	health -= amount

	health = max(health, 0)

	update_health()

	if health <= 0:

		die()

	else:

		play_hit_animation()


# ==================================
# تحديث الحياة
# ==================================

func update_health():

	health_label.text = str(health) + " HP"

	if health > 50:

		health_label.modulate = Color.GREEN

	elif health > 20:

		health_label.modulate = Color.YELLOW

	else:

		health_label.modulate = Color.RED


# ==================================
# أنيميشن الإصابة
# ==================================

func play_hit_animation():

	if is_dead:
		return

	is_hurt = true

	play_animation("HitReact")

	await get_tree().create_timer(0.5).timeout

	if is_dead:
		return

	is_hurt = false

	current_animation = ""

	play_animation("Idle")


# ==================================
# موت العدو
# ==================================

func die():

	if is_dead:
		return

	is_dead = true

	velocity = Vector3.ZERO

	health_label.visible = false

	current_animation = ""

	play_animation("Death")

	await get_tree().create_timer(2.0).timeout

	queue_free()
