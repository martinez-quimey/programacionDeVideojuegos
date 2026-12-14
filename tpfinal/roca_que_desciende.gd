extends CharacterBody2D

@export var volver_a_posicion_original: bool = true
@export var velocidad_bajada: float = 100.0
@export var velocidad_subida: float = 100.0

var jugador_encima: bool = false
var posicion_original: Vector2


func _ready():
	posicion_original = global_position


func _physics_process(delta):
	if jugador_encima:
		global_position.y += velocidad_bajada * delta

	elif volver_a_posicion_original:
		global_position.y = move_toward(
			global_position.y,
			posicion_original.y,
			velocidad_subida * delta
		)
