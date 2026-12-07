
extends CanvasLayer

const PARTICULA_ROJA = preload("res://entities/recursos/particulas/particulas_rojas.tscn")
const PARTICULA_AMARILLA = preload("res://entities/recursos/particulas/particulas_amarillas.tscn")

@onready var pantalla: Control = $Pantalla
@onready var fondo_negro: ColorRect = $Pantalla/FondoNegro
@onready var nombre_nivel: Label = $Pantalla/NombreNivel


# =========================================================
# INICIAR TRANSICIÓN
# =========================================================

func iniciar(ruta_nivel: String) -> void:

	if pantalla == null or fondo_negro == null or nombre_nivel == null:
		push_error("TRANSICIÓN: faltan nodos de pantalla.")
		return

	var texto := ruta_nivel.get_file().get_basename()
	texto = texto.replace("_", " ").replace("-", " ").capitalize()

	nombre_nivel.text = texto

	fondo_negro.z_index = 0
	nombre_nivel.z_index = 1
	nombre_nivel.visible = true
	nombre_nivel.modulate = Color.WHITE
	nombre_nivel.add_theme_color_override("font_color", Color.WHITE)

	fondo_negro.visible = true
	pantalla.visible = true
	pantalla.position = Vector2.ZERO
	show()


# =========================================================
# PREPARAR NOMBRE DE LA TRANSICIÓN
# =========================================================

func preparar(nivel: Node) -> void:

	if nivel == null:
		push_error("TRANSICIÓN: se intentó preparar con un nivel null")
		return

	if not "nombre_nivel" in nivel:
		push_error("TRANSICIÓN: el nivel no tiene nombre_nivel")
		return

	var texto := str(nivel.get("nombre_nivel"))

	if texto.strip_edges() == "":
		push_warning("TRANSICIÓN: nombre_nivel está vacío")
		texto = "Nivel sin nombre"

	nombre_nivel.text = texto

	nombre_nivel.visible = true
	nombre_nivel.modulate = Color.WHITE
	nombre_nivel.add_theme_color_override("font_color", Color.WHITE)

	fondo_negro.z_index = 0
	nombre_nivel.z_index = 1

	pantalla.position = Vector2.ZERO
	show()


# =========================================================
# PRECALENTAR PARTÍCULAS
# =========================================================

func precalentar_particulas() -> void:

	print("[TRANSICIÓN] Iniciando precalentamiento de partículas...")

	await precalentar_escena(PARTICULA_ROJA, "ROJAS")
	await precalentar_escena(PARTICULA_AMARILLA, "AMARILLAS")

	print("[TRANSICIÓN] Precalentamiento terminado.")


func precalentar_escena(escena: PackedScene, nombre: String) -> void:

	var instancia = escena.instantiate()

	var nivel := get_tree().current_scene

	if nivel == null:
		push_warning("[TRANSICIÓN] No hay nivel activo para precalentar.")
		instancia.free()
		return

	nivel.add_child(instancia)

	# Ubicar el efecto en el centro de la pantalla.
	if instancia is Node2D:
		instancia.global_position = get_viewport().get_visible_rect().size / 2.0

	var nodos_particulas := buscar_particulas(instancia)

	if nodos_particulas.is_empty():
		push_warning(
			"[TRANSICIÓN] No se encontraron partículas en: " + nombre
		)
		instancia.queue_free()
		return

	for particula in nodos_particulas:
		particula.restart()
		particula.emitting = true

	print("[TRANSICIÓN] Preparando: ", nombre)

	# Esperar a que el motor dibuje los efectos.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	# Detener y eliminar la instancia temporal.
	instancia.queue_free()

	print("[TRANSICIÓN] Preparación completada: ", nombre)


# =========================================================
# BUSCAR PARTÍCULAS DENTRO DE LA ESCENA
# =========================================================

func buscar_particulas(nodo: Node) -> Array[Node]:

	var resultado: Array[Node] = []

	if nodo is GPUParticles2D or nodo is CPUParticles2D:
		resultado.append(nodo)

	for hijo in nodo.get_children():
		resultado.append_array(buscar_particulas(hijo))

	return resultado


# =========================================================
# REVELAR NIVEL
# =========================================================

func revelar_nivel() -> void:

	# Primero preparar los shaders mientras la pantalla está negra.
	await precalentar_particulas()

	print("[TRANSICIÓN] Revelando nivel...")

	var ancho_pantalla := get_viewport().get_visible_rect().size.x

	var tween := create_tween()

	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		pantalla,
		"position:x",
		ancho_pantalla,
		0.9
	)

	await tween.finished

	queue_free.call_deferred()
