extends Control

## Escena que presenta la información que figura en pantalla durante
## el juego. Maneja tanto lo que es barras de salud como información
## general.

@onready var hearts: HBoxContainer = %Hp
@onready var HEART_TEXTURE: TextureProgressBar = $HpProgress
@onready var timer: Timer = $Timer
@onready var time_label: Label = $Time
@onready var parry_progress_label: Label = $ParryProgress

var seconds_elapsed: int = 0
var _current_player: Player
var _parry_progress_tween: Tween

func _ready() -> void:
	HEART_TEXTURE.hide()
	parry_progress_label.hide()
	GameState.current_player_changed.connect(_on_current_player_changed)
	GameState.level_won.connect(_on_level_won)
	if GameState.current_player:
		_on_current_player_changed(GameState.current_player)


func _on_current_player_changed(player: Player) -> void:
	if _current_player and _current_player.parry_progress_changed.is_connected(_on_parry_progress_changed):
		_current_player.parry_progress_changed.disconnect(_on_parry_progress_changed)
	_current_player = player
	player.hp_changed.connect(_on_hp_changed)
	player.parry_progress_changed.connect(_on_parry_progress_changed)
	_on_hp_changed(player.hp, player.max_hp)


func _on_parry_progress_changed(count: int, required: int) -> void:
	parry_progress_label.text = "HIT %d/%d" % [count, required]
	parry_progress_label.modulate.a = 1.0
	parry_progress_label.show()

	var screen_position: Vector2 = _current_player.get_global_transform_with_canvas().origin
	var viewport_size: Vector2 = get_viewport_rect().size
	var label_size: Vector2 = parry_progress_label.size
	var message_on_left: bool = screen_position.x < viewport_size.x * 0.5
	parry_progress_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if message_on_left else HORIZONTAL_ALIGNMENT_RIGHT
	)
	var message_x: float = 8.0 if message_on_left else viewport_size.x - label_size.x - 8.0
	var message_y: float = clampf(
		viewport_size.y * 0.4 - label_size.y * 0.5,
		26.0,
		viewport_size.y - label_size.y - 6.0
	)
	parry_progress_label.position = Vector2(
		message_x,
		message_y
	)

	if _parry_progress_tween and _parry_progress_tween.is_valid():
		_parry_progress_tween.kill()
	_parry_progress_tween = create_tween()
	_parry_progress_tween.tween_interval(1.0)
	_parry_progress_tween.tween_property(parry_progress_label, "modulate:a", 0.0, 0.3)
	_parry_progress_tween.tween_callback(parry_progress_label.hide)


func _on_hp_changed(hp: int, hp_max: int) -> void:
	for heart in hearts.get_children():
		heart.queue_free()

	for i in hp_max:
		var heart := HEART_TEXTURE.duplicate() as TextureProgressBar
		heart.value = 1 if i < hp else 0
		heart.show()
		hearts.add_child(heart)


func _on_timer_timeout() -> void:
	seconds_elapsed += 1
	var minutes: int = seconds_elapsed / 60
	var seconds: int = seconds_elapsed % 60
	time_label.text = "%02d:%02d" % [minutes, seconds]

func _on_level_won() -> void:
	timer.stop()
	GameState.final_time = time_label.text
