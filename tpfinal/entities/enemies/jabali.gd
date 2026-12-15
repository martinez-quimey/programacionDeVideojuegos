# jabali
extends AbstractEnemy


@export var SPEEDCAMINANDO: float = 200.0
@export var SPEEDCORRIENDO: float = 400.0
@export var CAMINATA: float = 900.0

var en_retroceso: bool = false
var temporizador_retroceso: Timer

# Cambiá estas rutas por las ubicaciones reales de los audios.
@export_file("*.ogg", "*.wav", "*.mp3") var rutaIdle: String = "res://sonidos/enemigos/jabali/jabaliidle.ogg"
@export_file("*.ogg", "*.wav", "*.mp3") var rutaChillido: String = "res://sonidos/enemigos/jabali/jabalichillido.ogg"

@onready var reproductor_sonido: AudioStreamPlayer2D = $AudioStreamPlayer2D

var sonido_idle: AudioStream
var sonido_chillido: AudioStream
var temporizador_sonido_idle: Timer

# =========================================================
# DETECCIÓN DEL BORDE
# =========================================================

# Distancia horizontal desde el centro del jabalí
# hasta donde se comprobará si hay suelo.
@export var DISTANCIA_BORDE: float = 20.0

# Distancia vertical desde el centro del jabalí
# hasta aproximadamente la altura de sus pies.
@export var DISTANCIA_PIES: float = 100.0


@onready var orientacion_jabali: Node2D = $OrientacionEnemy
@onready var area_ataque: Area2D = $OrientacionEnemy/CollisionAtaque


# ==========================================
# ESTADO DE MOVIMIENTO
# ==========================================

var pausado_caminata: bool = false

var distancia_caminada: float = 0.0

var jugador_detectado: Node2D = null

var atacando: bool = false
var muerto: bool = false

var jugador_dentro_ataque: bool = false


func _ready():
	super._ready()

	area_ataque.body_entered.connect(_on_area_ataque_body_entered)
	area_ataque.body_exited.connect(_on_area_ataque_body_exited)

	# Empieza mirando hacia la derecha.
	actualizar_direccion_sprite()

	# Cargar los sonidos desde las rutas configuradas.
	sonido_idle = load(rutaIdle) as AudioStream
	sonido_chillido = load(rutaChillido) as AudioStream

	# Reproducir el sonido idle cada 5 segundos.
	temporizador_sonido_idle = Timer.new()
	temporizador_sonido_idle.wait_time = 5.0
	temporizador_sonido_idle.one_shot = false
	add_child(temporizador_sonido_idle)
	temporizador_sonido_idle.timeout.connect(reproducir_sonido_idle)
	temporizador_sonido_idle.start()


func reproducir_sonido_idle() -> void:
	if muerto or not is_instance_valid(reproductor_sonido):
		return

	if sonido_idle == null:
		return

	reproductor_sonido.stream = sonido_idle
	reproductor_sonido.play()


func reproducir_chillido() -> void:
	if not is_instance_valid(reproductor_sonido):
		return

	if sonido_chillido == null:
		return

	reproductor_sonido.stream = sonido_chillido
	reproductor_sonido.play()




func _physics_process(delta: float) -> void:
	var inicio = Time.get_ticks_msec()

	if muerto:

		velocity = Vector2.ZERO
		move_and_slide()

		return	
	# =====================================================
	# RETROCESO
	# =====================================================

	if en_retroceso:
		move_and_slide()
		comprobar_colision_con_jugador()
		return

	# =====================================================
	# GRAVEDAD
	# =====================================================

	if not is_on_floor():

		velocity.y += GRAVITY * delta

	else:

		velocity.y = 0


	# =====================================================
	# COMPROBAR ATAQUE
	# =====================================================

	comprobar_ataque()


	# =====================================================
	# MOVIMIENTO
	# =====================================================

	if pausado_caminata:

		# No modificar velocity.x.
		#
		# Esto permite que un retroceso continúe
		# mientras el movimiento automático del jabalí
		# está pausado.

		pass

	elif atacando:

		velocity.x = 0

	elif jugador_detectado != null and is_instance_valid(jugador_detectado):

		# Persigue al jugador.
		perseguir_jugador()

	else:

		# Patrulla.
		patrullar(delta)


	move_and_slide()


	# =====================================================
	# DETECTAR PARED
	# =====================================================

	if not pausado_caminata and not atacando:

		for i in get_slide_collision_count():

			var collision = get_slide_collision(i)
			var normal = collision.get_normal()

			# Comprobar que sea una pared y no el piso/techo.
			if abs(normal.x) > abs(normal.y):

				# =================================================
				# ESTÁ PERSIGUIENDO AL JUGADOR
				# =================================================

				if jugador_detectado != null and is_instance_valid(jugador_detectado):

					# Si está persiguiendo y choca con una pared,
					# NO cambia de dirección.
					#
					# Se queda quieto.
					#
					# La dirección se volverá a calcular en
					# perseguir_jugador() cuando el jugador
					# cambie de lado.

					velocity.x = 0
					animationPlay("idle")

					break


				# =================================================
				# ESTÁ PATRULLANDO
				# =================================================

				# Está caminando hacia la derecha
				# y chocó contra una pared.
				if direccion > 0 and normal.x < 0:

					cambiar_direccion()

					# Aplicar inmediatamente la nueva dirección.
					velocity.x = direccion * SPEEDCAMINANDO

					break


				# Está caminando hacia la izquierda
				# y chocó contra una pared.
				if direccion < 0 and normal.x > 0:

					cambiar_direccion()

					# Aplicar inmediatamente la nueva dirección.
					velocity.x = direccion * SPEEDCAMINANDO

					break


	# =====================================================
	# DAÑO POR CONTACTO FÍSICO
	# =====================================================

	comprobar_colision_con_jugador()

	var duracion = Time.get_ticks_msec() - inicio

	if duracion >= 50:

		print(
			"⚠️ PROCESS LENTO jabali | ",
			get_path(),
			" | ",
			duracion,
			" ms"
		)


# =========================================================
# DETECTAR SUELO DELANTE
# =========================================================
func hay_suelo_delante() -> bool:

	var espacio = get_world_2d().direct_space_state

	# Punto horizontal delante del jabalí.
	var origen = global_position + Vector2(
		direccion * DISTANCIA_BORDE,
		0
	)

	# Buscamos bastante hacia abajo.
	var destino = origen + Vector2(
		0,
		300
	)

	var parametros = PhysicsRayQueryParameters2D.create(
		origen,
		destino
	)

	parametros.exclude = [self]

	# El suelo está en la capa 1.
	parametros.collision_mask = 1

	var resultado = espacio.intersect_ray(parametros)




	return not resultado.is_empty()

# =========================================================
# DAÑO POR CONTACTO FÍSICO
# =========================================================


# =========================================================
# PATRULLA
# =========================================================

func patrullar(delta: float) -> void:

	if pausado_caminata:
		return


	# =====================================================
	# COMPROBAR BORDE
	# =====================================================

	if not hay_suelo_delante():

		# Se detiene antes de llegar al vacío.
		velocity.x = 0

		# Cambia de dirección inmediatamente.
		cambiar_direccion()

		# Sigue mirando hacia la nueva dirección.
		velocity.x = direccion * SPEEDCAMINANDO

		animationPlay("caminar")

		return


	# =====================================================
	# MOVIMIENTO NORMAL
	# =====================================================

	animationPlay("caminar")

	velocity.x = direccion * SPEEDCAMINANDO

	distancia_caminada += abs(velocity.x) * delta


	if distancia_caminada >= CAMINATA:

		# La patrulla es la que detiene su propio movimiento.
		#
		# Esto NO está dentro de frenarCaminatas()
		# porque frenarCaminatas() también es utilizada
		# por el retroceso.

		velocity.x = 0

		cambiar_direccion()

		frenarCaminatas()

		return


# =========================================================
# FRENAR CAMINATAS
# =========================================================

func frenarCaminatas() -> void:
	if pausado_caminata:
		return

	pausado_caminata = true
	animationPlay("idle")

	await get_tree().create_timer(1.0).timeout

	if muerto or not is_instance_valid(self):
		return

	pausado_caminata = false

# =========================================================
# CAMBIAR DIRECCIÓN
# =========================================================

func cambiar_direccion() -> void:

	direccion *= -1

	distancia_caminada = 0.0

	actualizar_direccion_sprite()


# =========================================================
# DIRECCIÓN DEL SPRITE
# =========================================================

func actualizar_direccion_sprite() -> void:

	if direccion > 0:

		# Mira hacia la derecha.
		orientacion_jabali.scale.x = 1

	else:

		# Mira hacia la izquierda.
		orientacion_jabali.scale.x = -1


# =========================================================
# DETECCIÓN DEL JUGADOR
# =========================================================

func actuarContraPlayer():

	if muerto:
		return


	var cuerpos = detection_area.get_overlapping_bodies()


	for cuerpo in cuerpos:

		if cuerpo.is_in_group("jugador"):

			jugador_detectado = cuerpo

			return


func dejarDeActuarContraPlayer():

	if muerto:
		return


	jugador_detectado = null

	# Cuando el jugador sale del rango,
	# vuelve a patrullar cambiando de dirección.
	cambiar_direccion()


# =========================================================
# PERSEGUIR AL JUGADOR
# =========================================================

func perseguir_jugador():

	if pausado_caminata:
		return


	if jugador_detectado == null:
		return


	if not is_instance_valid(jugador_detectado):

		jugador_detectado = null

		return


	# =====================================================
	# CALCULAR DIRECCIÓN DEL JUGADOR
	# =====================================================

	var diferencia_x = jugador_detectado.global_position.x - global_position.x


	if diferencia_x > 0:

		direccion = 1.0

	elif diferencia_x < 0:

		direccion = -1.0


	# Actualizar el sprite incluso cuando está detenido.
	actualizar_direccion_sprite()


	# =====================================================
	# COMPROBAR BORDE
	# =====================================================

	if not hay_suelo_delante():



		# Llegó al borde mientras perseguía al jugador.
		#
		# NO cambia de dirección.
		# Se queda quieto mirando hacia el jugador.

		velocity.x = 0

		animationPlay("idle")

		return


	print("PERSIGUIENDO: hay_suelo_delante() = TRUE")


	# =====================================================
	# PERSECUCIÓN NORMAL
	# =====================================================

	animationPlay("correr")

	velocity.x = direccion * SPEEDCORRIENDO


# =========================================================
# ATAQUE
# =========================================================

func comenzar_ataque():

	if atacando:
		return


	if muerto:
		return


	atacando = true

	velocity.x = 0

	animationPlay("atacar")


	# ==========================================
	# DAÑO Y RETROCESO DEL ATAQUE
	# ==========================================

	var cuerpos = area_ataque.get_overlapping_bodies()

	for cuerpo in cuerpos:

		if cuerpo.is_in_group("jugador"):

			

			# El ataque SIEMPRE empuja en la dirección
			# en la que está mirando el jabalí.
			#
			# direccion = 1  -> derecha
			# direccion = -1 -> izquierda
			cuerpo.retroceso(Vector2(direccion, 0), 400)
			# Ataque = 2 de daño.
			cuerpo.herir(2)
			break


	# ==========================================
	# DURACIÓN DEL ATAQUE
	# ==========================================

	await get_tree().create_timer(2.0).timeout


	if muerto:
		return


	# ==========================================
	# TERMINÓ EL ATAQUE
	# ==========================================

	atacando = false

	# Volver explícitamente a patrullar.
	animationPlay("caminar")

	velocity.x = direccion * SPEEDCAMINANDO


# =========================================================
# COLLISION ATAQUE
# =========================================================

func _on_area_ataque_body_entered(body):

	if not body.is_in_group("jugador"):
		return


	jugador_dentro_ataque = true


func _on_area_ataque_body_exited(body):

	if body.is_in_group("jugador"):

		jugador_dentro_ataque = false


# =========================================================
# COMPROBAR ATAQUE
# =========================================================

func comprobar_ataque():

	if muerto:
		return


	if atacando:
		return


	var cuerpos = area_ataque.get_overlapping_bodies()


	for cuerpo in cuerpos:

		if cuerpo.is_in_group("jugador"):

			comenzar_ataque()

			return


# =========================================================
# ANIMACIONES
# =========================================================

func animationPlay(nombre: String) -> void:
	if muerto and nombre != "muerte" and nombre != "morir":
		return

	if not is_instance_valid(animated_sprite):
		return

	match nombre:
		"idle":
			animated_sprite.play("idle")

		"caminar":
			animated_sprite.play("caminar")

		"correr":
			animated_sprite.play("correr")

		"atacar":
			animated_sprite.play("atacar")

		"muerte", "morir":
			morir()


func morir() -> void:
	if muerto:
		return

	muerto = true
	DANIO_CONTACTO = 0
	atacando = false
	pausado_caminata = true
	velocity = Vector2.ZERO

	print("JABALÍ ELIMINADO: ", get_path())

	# Detener el sonido idle y reproducir el chillido de muerte.
	if is_instance_valid(temporizador_sonido_idle):
		temporizador_sonido_idle.stop()

	reproducir_chillido()
	Enciclopedia.progresar(0, "animales")

	# Separar la nube antes de eliminar al jabalí.
	soltar_explosion_nube()

	# Desactivar completamente las colisiones físicas.
	set_collision_layer(0)
	set_collision_mask(0)

	# Desactivar todas las colisiones de sus áreas.
	for nodo in find_children("*", "CollisionShape2D", true, false):
		nodo.set_deferred("disabled", true)

	for nodo in find_children("*", "CollisionPolygon2D", true, false):
		nodo.set_deferred("disabled", true)

	# Desactivar las áreas de detección.
	if is_instance_valid(detection_area):
		detection_area.set_deferred("monitoring", false)
		detection_area.set_deferred("monitorable", false)

	if is_instance_valid(area_ataque):
		area_ataque.set_deferred("monitoring", false)
		area_ataque.set_deferred("monitorable", false)

	# Detener el procesamiento físico.
	set_physics_process(false)

	if is_instance_valid(Invulnerabilidad):
		Invulnerabilidad.stop()

	# Reproducir la animación de muerte.
	if is_instance_valid(animated_sprite):
		var frames: SpriteFrames = animated_sprite.sprite_frames

		if frames != null and frames.has_animation("morir"):
			var cantidad_frames: int = frames.get_frame_count("morir")
			var velocidad: float = frames.get_animation_speed("morir")

			if cantidad_frames > 0 and velocidad > 0.0:
				frames.set_animation_loop("morir", false)
				animated_sprite.play("morir")

				var duracion: float = (
					float(cantidad_frames) / velocidad
				) + 0.1

				await get_tree().create_timer(duracion).timeout

				if is_instance_valid(self):
					queue_free.call_deferred()

				return

	queue_free.call_deferred()

# =========================================================
# CONTROL DEL RETROCESO
# =========================================================

func iniciar_retroceso() -> void:
	en_retroceso = true

	# Crear el temporizador una sola vez.
	if not is_instance_valid(temporizador_retroceso):
		temporizador_retroceso = Timer.new()
		temporizador_retroceso.one_shot = true
		add_child(temporizador_retroceso)
		temporizador_retroceso.timeout.connect(
			_finalizar_retroceso
		)

	temporizador_retroceso.start(0.25)

	print(
		"JABALÍ: retroceso iniciado | velocidad X = ",
		velocity.x
	)


func _finalizar_retroceso() -> void:
	en_retroceso = false

	print("JABALÍ: retroceso finalizado")



# RECIBIR DAÑO
func herir(num: int) -> void:
	if num <= 0 or is_queued_for_deletion():
		return

	if not is_instance_valid(Invulnerabilidad):
		return

	if not Invulnerabilidad.is_stopped():
		return

	print("Enemigo herido")
	print("Vida anterior: ", vida)

	vida -= num

	print("Vida nueva: ", vida)

	if vida <= 0:
		morir()
		return

	# Reiniciar el intervalo: pasarán otros 5 segundos
	# antes del próximo sonido idle.
	if is_instance_valid(temporizador_sonido_idle):
		temporizador_sonido_idle.start()

	# El chillido interrumpe el sonido idle si estaba sonando.
	reproducir_chillido()

	if isBoss:
		pass

	Invulnerabilidad.start()
	animacionHerida()
