
extends Area2D

@export var dialogue_script: Script

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func esperar_hasta_suelo(body: CharacterBody2D) -> void:

	while not body.is_on_floor():
		await get_tree().physics_frame

func _on_body_entered(body):
	
	if body.is_in_group("jugador"):
		print("entro al body entered")
		body.estado_actual.cambiar_a_automatico()
		
		body.estado_actual.animacionCaida()
		body.estado_actual.finalizarAnimacionCaida()
		var dialogue := dialogue_script.new() as DialogueAbstract
		

		if dialogue == null:
			return

		dialogue.create_dialogue()

		DialogueManager.start_dialogue(dialogue)
		body.estado_actual.cambiar_a_manual()
		queue_free.call_deferred()
		
	
		
