
extends CharacterBody2D

@export var velocidad_bajada: float = 40.0

var jugador_encima: bool = false


func _ready():
	$Area2D.body_entered.connect(_al_entrar)
	$Area2D.body_exited.connect(_al_salir)


func _al_entrar(body):
	if body.is_in_group("jugador"):
		jugador_encima = true


func _al_salir(body):
	if body.is_in_group("jugador"):
		jugador_encima = false


func _physics_process(delta):
	if jugador_encima:
		velocity.y = velocidad_bajada
	else:
		velocity.y = 0.0

	velocity.x = 0.0

	move_and_slide()
