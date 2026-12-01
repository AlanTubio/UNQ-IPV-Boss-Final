## Al proyectil le cambiamos el tipo a Node2D para desacoplar
## funciones tales como gráficos, para que pueda manejarlo de
## manera independiente con su propia implementación
extends Node2D
class_name Projectile

@onready var lifetime_timer: Timer = $LifetimeTimer
@onready var hitbox: Area2D = $HitBox
@onready var projectile_animations: AnimationPlayer = $ProjectileAnimations


@export var damage: int = 1
@export var velocity: float = 800.0
@export var parry_speed_multiplier: float = 1.5

var direction: Vector2
var removed: bool = false
var parried: bool = false

func initialize(spawn_position: Vector2, shoot_direction: Vector2) -> void:
	self.direction = shoot_direction
	global_position = spawn_position
	rotation = direction.angle()
	lifetime_timer.timeout.connect(_on_lifetime_timer_timeout)
	lifetime_timer.start()
	
	## Ahora definimos que la implementación de proyectiles usará un AnimationPlayer
	## que contendrá 3 animaciones claves: fire_start, fire_loop y hit.
	## Acá lo que hacemos es definir que iniciará con "fire_start" para darle
	## un arranque, y encolamos a "fire_loop" para que se reproduzca solo.
	
	## Un factor importante es que cada escena que herede de esta debe implementar
	## su propia variación de la animación, seleccionando el nodo de AnimationPlayer
	## y volviendo únicos a la escena sus sub-recursos, para que no se mezclen con los otros
	## hermanos, ya que las animaciones califican como "Resources" y son únicos, y,
	## por lo tanto, compartidos.
	projectile_animations.play("fire_start")
	projectile_animations.queue("fire_loop")


func _physics_process(delta: float) -> void:
	position += direction * velocity * delta


func _on_lifetime_timer_timeout() -> void:
	remove()


func remove() -> void:
	if removed:
		return
	removed = true
	hitbox.collision_mask = 0
	set_physics_process(false)
	## Acá, como hicimos con Turret y Player, delegamos la "muerte"
	## a una animación de golpe.
	projectile_animations.play("hit")

func parry(new_direction: Vector2) -> void:
	if removed or parried:
		return
	parried = true
	direction = new_direction.normalized()
	rotation = direction.angle()
	velocity *= parry_speed_multiplier
	damage = 20
	hitbox.collision_mask = (hitbox.collision_mask & ~4) | 8
	lifetime_timer.start()

## Esta función se llamaría desde "hit" al terminar la animación
func _remove() -> void:
	queue_free()


func _on_projectile_animation_finished(animation_name: StringName) -> void:
	if animation_name == &"hit":
		_remove()


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("notify_hit"):
		body.notify_hit(-damage)
		if parried and GameState.current_player:
			GameState.current_player.register_parry_hit()
	remove()
