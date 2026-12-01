extends AbstractWeapon

signal wall_hit()

@onready var attacks_anim: AnimationPlayer = $AttacksAnim
@onready var sword_pivot: Node2D = $SwordPivot
@onready var cut_area: Area2D = $SwordPivot/CutArea

@onready var attack_sound: AudioStreamPlayer2D = $AttackSound
@onready var wall_hit_sound: AudioStreamPlayer2D = $WallHitSound
@onready var enemy_hit_sound: AudioStreamPlayer2D = $EnemyHitSound
@onready var parry_sound: AudioStreamPlayer2D = $ParrySound
@onready var attack_cooldown_timer: Timer = $AttackCooldown

@export var sword_damage: int = 20


func _ready() -> void:
	attacks_anim.animation_finished.connect(_on_attacks_anim_animation_finished)
	cut_area.body_entered.connect(_on_cut_area_body_entered)


func enter() -> void:
	super.enter()
	attacks_anim.play(&"RESET")


func exit() -> void:
	attacks_anim.play(&"RESET")
	super.exit()


func update_weapon(_delta: float, _character: Node, can_attack: bool = true) -> void:
	if not can_attack:
		return

	if attacks_anim.is_playing() && attacks_anim.current_animation != &"RESET":
		return

	if not attack_cooldown_timer.is_stopped():
		return

	if Input.is_action_just_pressed(&"attack_weapon1"):
		if get_global_mouse_position().x < global_position.x:
			sword_pivot.scale.x = -1.0
		else:
			sword_pivot.scale.x = 1.0
		attack_cooldown_timer.start()
		attack_sound.play()
		attacks_anim.play(&"cut")


func _on_attacks_anim_animation_finished(_animation_name: StringName) -> void:
	attacks_anim.play(&"RESET")


func _on_cut_area_body_entered(body: Node) -> void:
	if body.has_method("notify_hit"):
		enemy_hit_sound.play()
		body.notify_hit(-sword_damage)
	elif body is TileMapLayer and body.tile_set.get_physics_layer_collision_layer(0):
		wall_hit_sound.play()
		wall_hit.emit()
	elif body is CollisionObject2D and body.collision_layer & 2:
		wall_hit_sound.play()
		wall_hit.emit()


func _on_cut_area_area_entered(area: Area2D) -> void:
	var projectile := area.get_parent() as Projectile
	if projectile:
		var dir := (get_global_mouse_position() - projectile.global_position).normalized()
		projectile.parry(dir)
		parry_sound.play()
		attack_cooldown_timer.stop()
