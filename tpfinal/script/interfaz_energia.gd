
extends HBoxContainer

@export var value: int = 5:
	set(nuevo_valor):
		value = clampi(nuevo_valor, 0, max_value)
		_actualizar_colas()

@export var max_value: int = 5:
	set(nuevo_maximo):
		var maximo_anterior: int = max_value
		max_value = maxi(0, nuevo_maximo)

		_cambiando_maximo = true
		value = mini(value, max_value)
		_cambiando_maximo = false

		if _listo:
			_crear_colas()

			if max_value > maximo_anterior:
				_iniciar_brillo_nuevas_colas(maximo_anterior)

@export var textura_cola: Texture2D
@export var tamano_cola: Vector2 = Vector2(32, 32)
@export var separacion: int = 4

const COLOR_NORMAL := Color.WHITE
const COLOR_PERDIDA := Color(0.35, 0.35, 0.35, 1.0)

const DURACION_BRILLO := 1.3

var colas: Array[TextureRect] = []
var brillos: Array[TextureRect] = []
var tiempos_brillo: Array[float] = []

var _cambiando_maximo := false
var _listo := false

var _material_brillo: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", separacion)

	_crear_material_brillo()

	_listo = true
	_crear_colas()


func _process(delta: float) -> void:
	for i in range(brillos.size()):
		if brillos[i] == null:
			continue

		tiempos_brillo[i] = maxf(
			0.0,
			tiempos_brillo[i] - delta
		)

		var intensidad: float = tiempos_brillo[i] / DURACION_BRILLO

		brillos[i].modulate.a = intensidad

		if tiempos_brillo[i] <= 0.0:
			brillos[i].queue_free()
			brillos[i] = null


# =========================================================
# MATERIAL DEL BRILLO BLANCO
# =========================================================

func _crear_material_brillo() -> void:
	var shader := Shader.new()

	shader.code = """
shader_type canvas_item;

void fragment() {
	COLOR = vec4(1.0, 1.0, 1.0, COLOR.a);
}
"""

	_material_brillo = ShaderMaterial.new()
	_material_brillo.shader = shader


# =========================================================
# CREAR Y AJUSTAR COLAS
# =========================================================

func _crear_colas() -> void:
	if not is_inside_tree():
		return

	# Eliminar solamente las colas sobrantes.
	while colas.size() > max_value:
		var ultima: TextureRect = colas.pop_back()
		ultima.queue_free()

		var brillo: TextureRect = brillos.pop_back()

		if brillo != null:
			brillo.queue_free()

		tiempos_brillo.pop_back()

	# Crear solamente las colas que faltan.
	while colas.size() < max_value:
		var cola := TextureRect.new()

		cola.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cola.texture = textura_cola
		cola.custom_minimum_size = tamano_cola
		cola.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cola.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

		add_child(cola)
		colas.append(cola)

		brillos.append(null)
		tiempos_brillo.append(0.0)

	_actualizar_colas()


# =========================================================
# BRILLO DE LAS NUEVAS COLAS
# =========================================================

func _iniciar_brillo_nuevas_colas(desde_indice: int) -> void:
	for i in range(desde_indice, colas.size()):
		var cola: TextureRect = colas[i]

		var brillo := TextureRect.new()

		brillo.texture = textura_cola
		brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brillo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		brillo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

		brillo.set_anchors_and_offsets_preset(
			Control.PRESET_FULL_RECT
		)

		brillo.material = _material_brillo
		brillo.modulate = Color(1, 1, 1, 1)

		cola.add_child(brillo)

		brillos[i] = brillo
		tiempos_brillo[i] = DURACION_BRILLO


# =========================================================
# ACTUALIZAR COLORES
# =========================================================

func _actualizar_colas() -> void:
	for i in range(colas.size()):
		if i < value:
			colas[i].modulate = COLOR_NORMAL
		else:
			colas[i].modulate = COLOR_PERDIDA
