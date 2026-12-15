
extends Node2D


@onready var game_container: Node2D = $GameContainer
@onready var hud: CanvasLayer = $HUD

# =========================================================
# NOTIFICACIONES DE CRIATURAS
# =========================================================

const RUTA_SONIDO_DESBLOQUEO := "res://sonidos/botonPresionado.ogg"

var capa_notificaciones: CanvasLayer
var cartel_desbloqueo: PanelContainer
var texto_desbloqueo: Label

var sonido_desbloqueo: AudioStreamPlayer
var tween_notificacion: Tween
var audio_desbloqueo: AudioStream

# =========================================================
# CRÉDITOS
# =========================================================

@export var escena_creditos: PackedScene

var instancia_creditos: Control = null
var canvas_creditos: CanvasLayer = null

# =========================================================
# NIVEL INICIAL
# =========================================================

@export var level1: PackedScene


# =========================================================
# TRANSICIÓN DE NIVEL
# =========================================================

# Asignar TransicionNivel.tscn desde el Inspector.
@export var escena_transicion: PackedScene


# =========================================================
# NIVEL ACTUAL
# =========================================================

var game: Node2D = null
var ruta_nivel_actual: String = ""


# =========================================================
# POSICIÓN SEGURA DE APARICIÓN
# =========================================================

const POSICION_SEGURA_PLAYER := Vector2(0.0, 0.0)


# =========================================================
# DIAGNÓSTICO DE PROCESS / PHYSICS
# =========================================================

var ultimo_process_diagnostic: int = 0
var ultimo_physics_diagnostic: int = 0

const UMBRAL_FRAME_LENTO: int = 100


# =========================================================
# IDIOMA
# =========================================================

func _enter_tree() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("========================================")
	print("MAIN: empieza _enter_tree")
	print("========================================")

	var idioma_guardado = Save.obtener_idioma_guardado()

	print(
		"MAIN: obtener_idioma_guardado = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	if idioma_guardado == null:
		Settings.language = "es"
	else:
		Settings.language = idioma_guardado

	print(
		"MAIN: _enter_tree TERMINADO | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)


# =========================================================
# READY
# =========================================================

func _ready() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("========================================")
	print("MAIN: empieza _ready")
	print("========================================")

	Settings.setearMain(self)

	print(
		"MAIN: Settings.setearMain | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	hud.start_game.connect(new_game)
	hud.retry_game.connect(retry_game)
	hud.main_menu.connect(_on_main_menu)
	hud.mostrar_creditos.connect(mostrar_creditos)
	hud.continue_game.connect(continue_game)

	ultimo_process_diagnostic = Time.get_ticks_msec()
	ultimo_physics_diagnostic = Time.get_ticks_msec()

	print(
		"MAIN: señales conectadas | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)
		# Notificaciones de criaturas desbloqueadas.
	if not Enciclopedia.criatura_desbloqueada.is_connected(
		_on_criatura_desbloqueada
	):
		Enciclopedia.criatura_desbloqueada.connect(
			_on_criatura_desbloqueada
		)

	_crear_interfaz_notificaciones()


# =========================================================
# CREAR TRANSICIÓN
# =========================================================

func crear_transicion(ruta_nivel: String) -> Node:

	if escena_transicion == null:
		push_warning(
			"MAIN: no se asignó escena_transicion en el Inspector"
		)
		return null

	var transicion = escena_transicion.instantiate() as CanvasLayer

	if transicion == null:
		push_error("MAIN: no se pudo instanciar la transición")
		return null

	transicion.layer = 100
	transicion.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(transicion)

	if not transicion.has_method("iniciar"):
		push_error(
			"MAIN: la escena de transición no tiene el método iniciar()"
		)
		transicion.queue_free.call_deferred()
		return null

	# El nombre se obtiene de la ruta del archivo del nivel.
	# No hace falta instanciar el nivel para mostrarlo.
	transicion.call("iniciar", ruta_nivel)

	return transicion


# =========================================================
# ESPERAR A QUE LA TRANSICIÓN SE DIBUJE
# =========================================================

func esperar_transicion_dibujada(transicion: Node) -> void:

	if not is_instance_valid(transicion):
		return

	# Espera hasta que el renderizador termine de dibujar el frame.
	# Esto es distinto de process_frame: no continúa simplemente
	# porque haya terminado el procesamiento del árbol.
	await RenderingServer.frame_post_draw


# =========================================================
# CANCELAR TRANSICIÓN
# =========================================================

func cancelar_transicion(transicion: Node) -> void:

	if is_instance_valid(transicion):
		transicion.queue_free.call_deferred()


# =========================================================
# FINALIZAR TRANSICIÓN
# =========================================================

func finalizar_transicion(transicion: Node) -> void:

	if not is_instance_valid(transicion):
		return

	if not transicion.has_method("revelar_nivel"):
		push_error(
			"MAIN: la transición no tiene el método revelar_nivel()"
		)
		transicion.queue_free.call_deferred()
		return

	await transicion.call("revelar_nivel")


# =========================================================
# DIAGNÓSTICO PROCESS
# =========================================================

func _process(_delta: float) -> void:

	var ahora = Time.get_ticks_msec()
	var tiempo_desde_ultimo = ahora - ultimo_process_diagnostic

	ultimo_process_diagnostic = ahora

	if tiempo_desde_ultimo >= UMBRAL_FRAME_LENTO:
		print(
			"⚠️ FRAME MUY LENTO | Main | ",
			tiempo_desde_ultimo,
			" ms desde el último process"
		)


# =========================================================
# DIAGNÓSTICO PHYSICS
# =========================================================

func _physics_process(_delta: float) -> void:

	var ahora = Time.get_ticks_msec()
	var tiempo_desde_ultimo = ahora - ultimo_physics_diagnostic

	ultimo_physics_diagnostic = ahora

	if tiempo_desde_ultimo >= UMBRAL_FRAME_LENTO:
		print(
			"⚠️ PHYSICS MUY LENTO | Main | ",
			tiempo_desde_ultimo,
			" ms desde el último physics"
		)


# =========================================================
# PAUSA
# =========================================================

func _input(event: InputEvent) -> void:

	if not event.is_pressed():
		return

	if event.is_echo():
		return

	if not event.is_action_pressed("pausa"):
		return

	if get_tree().paused:
		return

	if not Settings.sePuedePausar:
		print("PAUSA BLOQUEADA: Settings.sePuedePausar = false")
		return

	print("MAIN: PAUSANDO JUEGO")

	Settings.sePuedePausar = false
	hud.show_pause_menu()
	get_tree().paused = true

	get_viewport().set_input_as_handled()


# =========================================================
# OBTENER RUTA DEL NIVEL ACTUAL
# =========================================================

func obtener_ruta_nivel_actual() -> String:

	if ruta_nivel_actual == "":
		print("ERROR: no hay ninguna ruta de nivel guardada")
		return ""

	return ruta_nivel_actual


# =========================================================
# CONTINUAR PARTIDA
# =========================================================

func continue_game() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("====================================")
	print("CONTINUANDO PARTIDA")
	print("====================================")

	print(
		"MAIN CONTINUE: inicio | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print("Nivel guardado: ", Settings.nivelActual)

	if Settings.nivelActual == "":
		print("ERROR 1: nivelActual está vacío")
		return

	if not ResourceLoader.exists(Settings.nivelActual):
		print("ERROR 2: el recurso NO existe")
		print("Ruta buscada: ", Settings.nivelActual)
		return

	# =====================================================
	# CREAR TRANSICIÓN ANTES DE CARGAR EL NIVEL
	# =====================================================

	var transicion = crear_transicion(Settings.nivelActual)

	# Esperar a que la pantalla negra se haya dibujado realmente.
	await esperar_transicion_dibujada(transicion)

	print(
		"MAIN CONTINUE: transición dibujada | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print(
		"MAIN CONTINUE: antes de load() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var escena_nivel = load(Settings.nivelActual)

	print(
		"MAIN CONTINUE: después de load() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	if escena_nivel == null:
		print("ERROR 3: load() devolvió null")
		cancelar_transicion(transicion)
		return

	if not escena_nivel is PackedScene:
		print("ERROR 4: el recurso NO es una PackedScene")
		cancelar_transicion(transicion)
		return

	print(
		"MAIN CONTINUE: antes de instantiate() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var nuevo_game = escena_nivel.instantiate()

	print(
		"MAIN CONTINUE: después de instantiate() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	if nuevo_game == null:
		print("ERROR 5: instantiate() devolvió null")
		cancelar_transicion(transicion)
		return

	if not nuevo_game is Node2D:
		print("ERROR 6: el nivel no es Node2D")
		nuevo_game.queue_free.call_deferred()
		cancelar_transicion(transicion)
		return

	if game != null:
		print(
			"MAIN CONTINUE: antes de queue_free() nivel anterior | ",
			Time.get_ticks_msec() - tiempo_inicio,
			" ms"
		)

		game.queue_free.call_deferred()
		game = null

		print(
			"MAIN CONTINUE: después de queue_free() | ",
			Time.get_ticks_msec() - tiempo_inicio,
			" ms"
		)

	game = nuevo_game
	ruta_nivel_actual = Settings.nivelActual

	print(
		"MAIN CONTINUE: antes de add_child() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var antes_add_child = Time.get_ticks_msec()
	game_container.add_child(game)
	var despues_add_child = Time.get_ticks_msec()

	print(
		"MAIN CONTINUE: después de add_child() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print(
		"MAIN CONTINUE: SOLO add_child() = ",
		despues_add_child - antes_add_child,
		" ms"
	)

	Settings.sePuedePausar = true

	print(
		"MAIN CONTINUE: antes de await process_frame | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var antes_frame = Time.get_ticks_msec()
	await get_tree().process_frame
	var despues_frame = Time.get_ticks_msec()

	print(
		"MAIN CONTINUE: después de await process_frame | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print(
		"MAIN CONTINUE: SOLO await process_frame = ",
		despues_frame - antes_frame,
		" ms"
	)

	if game.has_signal("player_died"):
		if not game.player_died.is_connected(_on_player_died):
			game.player_died.connect(_on_player_died)

	print(
		"MAIN CONTINUE: antes de colocar checkpoint | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	await colocar_player_en_checkpoint()

	if game != null and game.has_method("cargar_spawners_diferidos"):
		await game.call("cargar_spawners_diferidos")

	print(
		"MAIN CONTINUE: después de colocar checkpoint | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	# La pantalla se retira cuando el nivel ya está preparado.
	await finalizar_transicion(transicion)

	print("NIVEL CARGADO CORRECTAMENTE")

	print(
		"MAIN CONTINUE: FIN | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)


# =========================================================
# NUEVA PARTIDA
# =========================================================

func new_game() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("====================================")
	print("NUEVA PARTIDA")
	print("====================================")

	if level1 == null:
		print("ERROR: level1 no está asignado en Main")
		return

	Settings.checkpoint = 0
	Settings.sePuedePausar = true

	print(
		"MAIN NEW_GAME: antes de load_level | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	await load_level(level1)

	print(
		"MAIN NEW_GAME: después de load_level | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)


# =========================================================
# PROJECTILE CONTAINER
# =========================================================

func obtener_projectile_container() -> Node:

	if game == null:
		return null

	var container = game.get_node_or_null("Projectiles")

	if container == null:
		container = game.find_child("Projectiles", true, false)

	return container


# =========================================================
# REINICIAR PLAYER
# =========================================================

func reiniciar_player() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("MAIN: empieza reiniciar_player")

	if game == null:
		return

	var nuevo_player = game.get_node_or_null("Player")

	if nuevo_player == null:
		print("ERROR: no se encontró Player")
		return

	var projectile_container = obtener_projectile_container()

	if projectile_container == null:
		print("ERROR: no existe Projectiles")
		return

	var estado_manual = nuevo_player.get_node_or_null("estadoManual")
	var estado_automatico = nuevo_player.get_node_or_null("estadoAutomatico")

	if estado_manual == null:
		print("ERROR: Player no tiene estadoManual")
		return

	if estado_automatico != null:
		estado_automatico.activo = false

	nuevo_player.estado_actual = estado_manual

	nuevo_player.vida = nuevo_player.vida_maxima
	nuevo_player.actualizar_barra_vida()

	nuevo_player.energia_fuego = nuevo_player.energia_maxima
	nuevo_player.actualizar_barra_energia()

	nuevo_player.tiempo_recarga_fuego.stop()

	nuevo_player.show()
	nuevo_player.animated_sprite.visible = true
	nuevo_player.velocity = Vector2.ZERO

	estado_manual.activo = true

	if estado_automatico != null:
		estado_automatico.activo = false

	nuevo_player.estado_actual = estado_manual

	estado_manual.direccion = 0.0
	estado_manual.esta_forzado = false
	estado_manual.direccion_forzada = Vector2.ZERO
	estado_manual.velocidad_forzada = 0.0

	estado_manual.retroceso_activo = false
	estado_manual.tiempo_retroceso = 0.0
	estado_manual.estado_anterior_retroceso = null

	estado_manual.tornado_activo = false
	estado_manual.tiempo_tornado = 0.0
	estado_manual.enemigos_golpeados_tornado.clear()

	estado_manual.turbo_activo = false
	estado_manual.tiempo_invulnerabilidad_turbo = 0.0
	estado_manual.enemigos_golpeados_turbo.clear()

	estado_manual.agarrado_pared = false
	estado_manual.pared_normal = Vector2.ZERO
	estado_manual.puede_agarrarse_pared = true

	estado_manual.seSalto = false
	estado_manual.saltoFuego = false

	nuevo_player.esta_en_madriguera = false
	nuevo_player.set_collision_mask_value(2, true)

	estado_manual.collision_shape_player.set_deferred("disabled", false)
	estado_manual.collision_tornado.set_deferred("disabled", true)

	estado_manual.hitbox_tornado.monitoring = false
	estado_manual.hitbox_turbo.monitoring = false

	nuevo_player.get_node("Invulnerabilidad").stop()

	if not estado_manual.died.is_connected(_on_player_died):
		estado_manual.died.connect(_on_player_died)

	nuevo_player.restablecer_visual_suelo()
	nuevo_player.reproducir_animacion("quieta")

	print(
		"PLAYER REINICIADO SIN CAMBIAR POSICIÓN: ",
		nuevo_player.position
	)

	print(
		"MAIN: reiniciar_player FIN | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)


# =========================================================
# COLOCAR PLAYER EN CHECKPOINT
# =========================================================

func colocar_player_en_checkpoint() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("========================================")
	print("CHECKPOINT: empieza colocar_player")
	print("========================================")

	if game == null:
		print(
			"CHECKPOINT: game == null | ",
			Time.get_ticks_msec() - tiempo_inicio,
			" ms"
		)
		return

	print(
		"CHECKPOINT: antes de buscar Player | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var player = game.get_node_or_null("Player")

	print(
		"CHECKPOINT: después de buscar Player | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	if player == null:
		print("ERROR: no se encontró Player para colocar checkpoint")
		return

	print(
		"CHECKPOINT: antes de posicionDeCheckpoint() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var posicion_checkpoint = game.posicionDeCheckpoint(Settings.checkpoint)

	print(
		"CHECKPOINT: después de posicionDeCheckpoint() | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print("CHECKPOINT: posición obtenida = ", posicion_checkpoint)
	print("CHECKPOINT: posición actual Player LOCAL = ", player.position)
	print("CHECKPOINT: posición actual Player GLOBAL = ", player.global_position)

	print(
		"CHECKPOINT: ANTES DE CAMBIAR POSICIÓN | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	# La posición obtenida del checkpoint se interpreta como GLOBAL.
	player.global_position = posicion_checkpoint

	print(
		"CHECKPOINT: DESPUÉS DE CAMBIAR POSICIÓN | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print("PLAYER: teletransportado al checkpoint GLOBAL = ", player.global_position)
	print("PLAYER: posición LOCAL después del teletransporte = ", player.position)

	print(
		"CHECKPOINT: ANTES DE await process_frame | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var antes_frame = Time.get_ticks_msec()
	await get_tree().process_frame
	var despues_frame = Time.get_ticks_msec()

	print(
		"CHECKPOINT: DESPUÉS DE await process_frame | ",
		despues_frame - tiempo_inicio,
		" ms"
	)

	print(
		"CHECKPOINT: SOLO await process_frame = ",
		despues_frame - antes_frame,
		" ms"
	)

	print(
		"CHECKPOINT: posición Player GLOBAL después de process_frame = ",
		player.global_position
	)

	print(
		"CHECKPOINT: posición Player LOCAL después de process_frame = ",
		player.position
	)

	print(
		"CHECKPOINT: FIN | TOTAL = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	print("========================================")
	print("CHECKPOINT: fin colocar_player")
	print("========================================")


# =========================================================
# REINTENTAR
# =========================================================

func retry_game() -> void:

	var tiempo_inicio = Time.get_ticks_msec()

	print("")
	print("####################################")
	print("########## REINTENTAR NIVEL ########")
	print("####################################")

	print("RETRY: inicio | ", Time.get_ticks_msec() - tiempo_inicio, " ms")

	if game == null:
		print("ERROR: no existe nivel cargado")
		return

	var checkpoint_guardado = Settings.checkpoint

	print("CHECKPOINT ANTES DE REINICIAR: ", checkpoint_guardado)

	get_tree().paused = false
	Settings.sePuedePausar = true

	var ruta_nivel = game.scene_file_path

	if ruta_nivel == "":
		ruta_nivel = ruta_nivel_actual

	if ruta_nivel == "":
		print("ERROR: no se pudo obtener la ruta del nivel")
		return

	print("Nivel que se va a recargar: ", ruta_nivel)

	# =====================================================
	# CREAR TRANSICIÓN ANTES DE CARGAR EL NIVEL
	# =====================================================

	var transicion = crear_transicion(ruta_nivel)

	# Esperar a que la pantalla negra se haya dibujado realmente.
	await esperar_transicion_dibujada(transicion)

	var escena_nivel = load(ruta_nivel)

	if escena_nivel == null:
		print("ERROR: no se pudo cargar nuevamente el nivel")
		cancelar_transicion(transicion)
		return

	if not escena_nivel is PackedScene:
		print("ERROR: la escena del nivel no es PackedScene")
		cancelar_transicion(transicion)
		return

	# Instanciar el nivel después de mostrar la transición.
	var nuevo_game = escena_nivel.instantiate()

	if nuevo_game == null:
		print("ERROR: no se pudo instanciar nuevamente el nivel")
		cancelar_transicion(transicion)
		return

	if not nuevo_game is Node2D:
		print("ERROR: el nivel nuevo no es Node2D")
		nuevo_game.queue_free.call_deferred()
		cancelar_transicion(transicion)
		return

	print("BORRANDO NIVEL COMPLETO")

	game.queue_free.call_deferred()
	game = null

	Settings.checkpoint = checkpoint_guardado

	print(
		"RETRY: checkpoint restaurado antes de crear nivel = ",
		Settings.checkpoint
	)

	await get_tree().process_frame

	print("CREANDO NIVEL NUEVO")

	game = nuevo_game

	var antes_add_child = Time.get_ticks_msec()
	game_container.add_child(game)

	print(
		"RETRY: add_child tardó ",
		Time.get_ticks_msec() - antes_add_child,
		" ms"
	)

	ruta_nivel_actual = ruta_nivel
	Settings.sePuedePausar = true

	await get_tree().process_frame

	await colocar_player_en_checkpoint()

	if game != null and game.has_method("cargar_spawners_diferidos"):
		await game.call("cargar_spawners_diferidos")

	if game.has_signal("player_died"):
		if not game.player_died.is_connected(_on_player_died):
			game.player_died.connect(_on_player_died)

	print("CHECKPOINT FINAL: ", Settings.checkpoint)
	print("POSICIÓN FINAL PLAYER LOCAL: ", game.get_node("Player").position)
	print("POSICIÓN FINAL PLAYER GLOBAL: ", game.get_node("Player").global_position)

	await finalizar_transicion(transicion)

	print("REINTENTAR FINALIZADO | ", Time.get_ticks_msec() - tiempo_inicio, " ms")

	print("####################################")
	print("######## FIN REINTENTAR NIVEL #######")
	print("####################################")


# =========================================================
# CARGAR NIVEL
# =========================================================

func load_level(level_scene: PackedScene) -> void:

	var tiempo_inicio := Time.get_ticks_msec()

	print("")
	print("========================================")
	print("CARGANDO NIVEL")
	print("========================================")

	if level_scene == null:
		push_error("LOAD_LEVEL: level_scene es null")
		return

	ruta_nivel_actual = level_scene.resource_path

	# =====================================================
	# CREAR TRANSICIÓN ANTES DE INSTANTIAR EL NIVEL
	# =====================================================

	var transicion = crear_transicion(level_scene.resource_path)

	# Esperar a que Godot dibuje realmente la pantalla negra.
	await esperar_transicion_dibujada(transicion)

	print(
		"LOAD_LEVEL: transición dibujada | ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	# =====================================================
	# INSTANTIAR EL NIVEL
	# =====================================================

	var antes_instantiate := Time.get_ticks_msec()

	print(
		"LOAD_LEVEL: antes de instantiate | ",
		antes_instantiate - tiempo_inicio,
		" ms"
	)

	var nuevo_game = level_scene.instantiate()

	print(
		"LOAD_LEVEL: instantiate tardó ",
		Time.get_ticks_msec() - antes_instantiate,
		" ms"
	)

	if nuevo_game == null:
		push_error("LOAD_LEVEL: no se pudo instanciar el nivel")
		cancelar_transicion(transicion)
		return

	if not nuevo_game is Node2D:
		push_error("LOAD_LEVEL: el nivel no es Node2D")
		nuevo_game.queue_free.call_deferred()
		cancelar_transicion(transicion)
		return

	# =====================================================
	# ELIMINAR NIVEL ANTERIOR
	# =====================================================

	if game != null:
		print(
			"LOAD_LEVEL: antes de queue_free | ",
			Time.get_ticks_msec() - tiempo_inicio,
			" ms"
		)

		game.queue_free.call_deferred()
		game = null

		var antes_frame_borrado := Time.get_ticks_msec()

		print("LOAD_LEVEL: esperando eliminación del nivel anterior")

		await get_tree().process_frame

		print(
			"LOAD_LEVEL: espera de eliminación = ",
			Time.get_ticks_msec() - antes_frame_borrado,
			" ms"
		)

	# =====================================================
	# AGREGAR EL NIVEL DEBAJO DE LA TRANSICIÓN
	# =====================================================

	game = nuevo_game

	print("LOAD_LEVEL: antes de add_child")
	print("LOAD_LEVEL: hijos directos de la escena = ", game.get_child_count())

	Settings.sePuedePausar = true
	Settings.checkpoint = 0

	var antes_add_child := Time.get_ticks_msec()

	game_container.add_child(game)

	print(
		"LOAD_LEVEL: add_child tardó ",
		Time.get_ticks_msec() - antes_add_child,
		" ms"
	)

	print(
		"LOAD_LEVEL: tiempo acumulado tras add_child = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	var antes_frame := Time.get_ticks_msec()

	print("LOAD_LEVEL: antes de esperar process_frame")

	await get_tree().process_frame

	print(
		"LOAD_LEVEL: process_frame tardó ",
		Time.get_ticks_msec() - antes_frame,
		" ms"
	)

	print(
		"LOAD_LEVEL: tiempo acumulado tras process_frame = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	if game.has_signal("player_died"):
		if not game.player_died.is_connected(_on_player_died):
			game.player_died.connect(_on_player_died)

	var antes_checkpoint := Time.get_ticks_msec()

	print("LOAD_LEVEL: antes de colocar_player_en_checkpoint")

	await colocar_player_en_checkpoint()

	if game != null and game.has_method("cargar_spawners_diferidos"):
		await game.call("cargar_spawners_diferidos")

	print(
		"LOAD_LEVEL: colocar_player_en_checkpoint tardó ",
		Time.get_ticks_msec() - antes_checkpoint,
		" ms"
	)

	print(
		"LOAD_LEVEL: tiempo acumulado tras checkpoint = ",
		Time.get_ticks_msec() - tiempo_inicio,
		" ms"
	)

	# Retirar la transición después de preparar el nivel.
	await finalizar_transicion(transicion)

	print("LOAD_LEVEL: FIN | TOTAL = ", Time.get_ticks_msec() - tiempo_inicio, " ms")

	print("========================================")
	print("FIN CARGANDO NIVEL")
	print("========================================")


# =========================================================
# PLAYER MUERE
# =========================================================

func _on_player_died() -> void:

	print("MAIN: PLAYER MURIÓ")

	Settings.sePuedePausar = false
	hud.show_game_over()


# =========================================================
# COMPATIBILIDAD GAME_PAUSED
# =========================================================

func _on_game_paused() -> void:

	print("MAIN: game_paused recibido")

	if get_tree().paused:
		return

	if not Settings.sePuedePausar:
		return

	Settings.sePuedePausar = false

	hud.show_pause_menu()
	get_tree().paused = true


# =========================================================
# VOLVER AL MENÚ
# =========================================================

func _on_main_menu() -> void:

	print("MAIN: VOLVIENDO AL MENÚ")

	get_tree().paused = false
	Settings.sePuedePausar = false

	print("MAIN: game antes de eliminar = ", game)

	if game != null:
		game.queue_free.call_deferred()
		game = null

	ruta_nivel_actual = ""

	print("MAIN: mostrando menú principal")
	print("MAIN: HUD = ", hud)

	hud.show_main_menu()

	print("MAIN: show_main_menu ejecutado")


# =========================================================
# MOSTRAR CRÉDITOS
# =========================================================


# =========================================================
# MOSTRAR CRÉDITOS
# =========================================================

func mostrar_creditos() -> void:

	print("MAIN: MOSTRANDO CRÉDITOS")

	get_tree().paused = false
	Settings.sePuedePausar = false

	hud.hide()

	if game != null:
		game.queue_free.call_deferred()
		game = null

	ruta_nivel_actual = ""

	if escena_creditos == null:
		push_error("MAIN: no se asignó escena_creditos")
		hud.show()
		hud.show_main_menu()
		return

	# Crear una capa independiente para los créditos.
	canvas_creditos = CanvasLayer.new()
	canvas_creditos.name = "CanvasCreditos"
	canvas_creditos.layer = 50
	canvas_creditos.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(canvas_creditos)

	# Instanciar los créditos sin modificar su estructura interna.
	instancia_creditos = escena_creditos.instantiate() as Control

	if instancia_creditos == null:
		push_error("MAIN: no se pudieron instanciar los créditos")
		canvas_creditos.queue_free()
		canvas_creditos = null
		hud.show()
		hud.show_main_menu()
		return

	instancia_creditos.process_mode = Node.PROCESS_MODE_ALWAYS

	canvas_creditos.add_child(instancia_creditos)

	# Conectar señal.
	if instancia_creditos.has_signal("creditos_terminados"):
		instancia_creditos.creditos_terminados.connect(
			_on_creditos_terminados
		)
	else:
		push_error("MAIN: Creditos no tiene la señal creditos_terminados")
# =========================================================
# CRÉDITOS TERMINADOS
# =========================================================
func _on_creditos_terminados() -> void:

	print("MAIN: LOS CRÉDITOS TERMINARON")

	if is_instance_valid(canvas_creditos):
		canvas_creditos.queue_free()

	canvas_creditos = null
	instancia_creditos = null

	hud.show()
	hud.show_main_menu()

	print("MAIN: menú principal mostrado")

# =========================================================
# CREAR INTERFAZ DE NOTIFICACIONES
# =========================================================

func _crear_interfaz_notificaciones() -> void:

	# Capa independiente del nivel y del HUD.
	capa_notificaciones = CanvasLayer.new()
	capa_notificaciones.name = "Notificaciones"
	capa_notificaciones.layer = 90
	capa_notificaciones.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(capa_notificaciones)

	# Cartel.
	cartel_desbloqueo = PanelContainer.new()
	cartel_desbloqueo.name = "CartelDesbloqueo"

	cartel_desbloqueo.set_anchors_preset(Control.PRESET_TOP_RIGHT)

	cartel_desbloqueo.offset_left = -370
	cartel_desbloqueo.offset_top = 20
	cartel_desbloqueo.offset_right = -20
	cartel_desbloqueo.offset_bottom = 95

	cartel_desbloqueo.process_mode = Node.PROCESS_MODE_ALWAYS
	cartel_desbloqueo.modulate.a = 0.0
	cartel_desbloqueo.hide()

	capa_notificaciones.add_child(cartel_desbloqueo)

	# Estilo del cartel.
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#303746")
	estilo.border_color = Color("#D6A43B")
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(10)

	estilo.content_margin_left = 15
	estilo.content_margin_right = 15
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10

	cartel_desbloqueo.add_theme_stylebox_override(
		"panel",
		estilo
	)

	# Texto.
	texto_desbloqueo = Label.new()
	texto_desbloqueo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_desbloqueo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto_desbloqueo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	cartel_desbloqueo.add_child(texto_desbloqueo)

	# Reproductor de sonido.
	sonido_desbloqueo = AudioStreamPlayer.new()
	sonido_desbloqueo.name = "SonidoDesbloqueo"
	sonido_desbloqueo.process_mode = Node.PROCESS_MODE_ALWAYS

	if AudioServer.get_bus_index("Sonido") != -1:
		sonido_desbloqueo.bus = "Sonido"

	capa_notificaciones.add_child(sonido_desbloqueo)

	if ResourceLoader.exists(RUTA_SONIDO_DESBLOQUEO):
		audio_desbloqueo = load(RUTA_SONIDO_DESBLOQUEO)
	else:
		push_warning("No existe el sonido de desbloqueo.")
		
# =========================================================
# CRIATURA DESBLOQUEADA
# =========================================================



func _on_criatura_desbloqueada(categoria: String, id: int) -> void:

	var criatura: Dictionary = Enciclopedia.obtener_criatura(
		id,
		categoria
	)

	if criatura.is_empty():
		return

	var es: bool = Settings.language == "es"

	var nombre_criatura: String = (
		criatura["nombre_es"]
		if es
		else
		criatura["nombre_en"]
	)

	if es:
		texto_desbloqueo.text = "¡NUEVA CRIATURA DESCUBIERTA!\n" + nombre_criatura
	else:
		texto_desbloqueo.text = "NEW CREATURE DISCOVERED!\n" + nombre_criatura

	# Reproducir sonido.
	if audio_desbloqueo != null:
		sonido_desbloqueo.stream = audio_desbloqueo
		sonido_desbloqueo.play()

	# Cancelar cualquier animación anterior.
	if tween_notificacion != null and tween_notificacion.is_running():
		tween_notificacion.kill()

	# Mostrar inmediatamente.
	cartel_desbloqueo.modulate.a = 1.0
	cartel_desbloqueo.show()

	# Esperar 3 segundos y ocultar.
	tween_notificacion = create_tween()
	tween_notificacion.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	tween_notificacion.tween_interval(3.0)

	tween_notificacion.tween_callback(
		cartel_desbloqueo.hide
	)
