func precalentar_escena(escena: PackedScene, nombre: String) -> void:
	var particulas = escena.instantiate()

	get_tree().root.add_child(particulas)

	if particulas is GPUParticles2D:
		particulas.global_position = Vector2(-10000, -10000)
		particulas.emitting = false
		particulas.restart()
		particulas.emitting = true

	elif particulas is CPUParticles2D:
		particulas.global_position = Vector2(-10000, -10000)
		particulas.emitting = false
		particulas.restart()
		particulas.emitting = true

	else:
		push_warning("[PRECALENTADOR] Raíz incorrecta: " + nombre)
		particulas.queue_free()
		return

	print("[PRECALENTADOR] Preparando partículas: ", nombre)

	var tiempo_espera = particulas.lifetime + 0.5
	await get_tree().create_timer(tiempo_espera).timeout

	particulas.emitting = false
	particulas.queue_free()
