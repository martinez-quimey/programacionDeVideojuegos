
extends Control

@export_file("*.tscn") var ruta_menu_principal: String = ""

@onready var boton_volver: Button = $MarginContainer/VBoxContainer/BarraSuperior/Volver
@onready var titulo: Label = $MarginContainer/VBoxContainer/BarraSuperior/Titulo

@onready var titulo_categorias: Label = $MarginContainer/VBoxContainer/Contenido/PanelCategorias/TituloCategorias
@onready var lista_categorias: VBoxContainer = $MarginContainer/VBoxContainer/Contenido/PanelCategorias/ListaCategorias

@onready var titulo_criaturas: Label = $MarginContainer/VBoxContainer/Contenido/PanelCriaturas/TituloCriaturas
@onready var lista_criaturas: VBoxContainer = $MarginContainer/VBoxContainer/Contenido/PanelCriaturas/ListaCriaturas

@onready var sprite: TextureRect = $MarginContainer/VBoxContainer/Contenido/PanelDetalle/Sprite
@onready var nombre: Label = $MarginContainer/VBoxContainer/Contenido/PanelDetalle/Nombre
@onready var descripcion: RichTextLabel = $MarginContainer/VBoxContainer/Contenido/PanelDetalle/Descripcion


var nivel_menu: int = 0
var categoria_seleccionada: String = ""
var indice_seleccionado: int = -1

var indice_categoria_seleccionada: int = 0
var seleccionando_salir: bool = false

var botones_categorias: Array[Button] = []
var claves_categorias: Array[String] = []

var botones_criaturas: Array[Button] = []
var ids_criaturas: Array[int] = []

var detalle_abierto: bool = false


func _ready() -> void:
	var es: bool = Settings.language == "es"

	boton_volver.text = "Salir (Esc)" if es else "Exit (Esc)"
	titulo.text = "Enciclopedia" if es else "Encyclopedia"
	titulo_categorias.text = "Categorías" if es else "Categories"
	titulo_criaturas.text = "Criaturas" if es else "Creatures"

	boton_volver.focus_mode = Control.FOCUS_NONE
	boton_volver.pressed.connect(_volver_al_menu)

	categoria_seleccionada = ""
	nivel_menu = 0
	indice_seleccionado = -1
	indice_categoria_seleccionada = 0
	seleccionando_salir = false
	detalle_abierto = false

	_limpiar_detalle()
	_actualizar_categorias()


# --------------------------------------------------
# ENTRADA Y NAVEGACIÓN
# --------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return

	if event.is_action_pressed("adelante"):
		_adelante()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("izquierda"):
		_izquierda()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("atras"):
		_atras()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("arriba"):
		_mover_seleccion(-1)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("abajo"):
		_mover_seleccion(1)
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_volver_al_menu()
		get_viewport().set_input_as_handled()


func _mover_seleccion(direccion: int) -> void:
	if nivel_menu == 0:
		var cantidad: int = botones_categorias.size()

		if cantidad == 0:
			return

		if seleccionando_salir:
			# Desde Salir, arriba va a la última categoría.
			# Desde Salir, abajo va a la primera categoría.
			seleccionando_salir = false

			if direccion < 0:
				indice_seleccionado = cantidad - 1
			else:
				indice_seleccionado = 0

		else:
			if indice_seleccionado == -1:
				indice_seleccionado = 0
			elif direccion < 0 and indice_seleccionado == 0:
				seleccionando_salir = true
			else:
				indice_seleccionado = posmod(
					indice_seleccionado + direccion,
					cantidad
				)

		_actualizar_resaltado()
		return

	# Navegación por criaturas.
	var cantidad_criaturas: int = botones_criaturas.size()

	if cantidad_criaturas == 0:
		return

	if indice_seleccionado == -1:
		indice_seleccionado = 0
	else:
		indice_seleccionado = posmod(
			indice_seleccionado + direccion,
			cantidad_criaturas
		)

	_actualizar_resaltado()

	var id: int = ids_criaturas[indice_seleccionado]
	_seleccionar_criatura(id, categoria_seleccionada)


func _adelante() -> void:
	# Si Salir está seleccionado, confirmamos la salida.
	if seleccionando_salir:
		_volver_al_menu()
		return

	var cantidad: int = 0

	if nivel_menu == 0:
		cantidad = claves_categorias.size()
	else:
		cantidad = ids_criaturas.size()

	if cantidad == 0:
		return

	if indice_seleccionado == -1:
		indice_seleccionado = 0
		_actualizar_resaltado()

	if nivel_menu == 0:
		var categoria: String = claves_categorias[indice_seleccionado]
		_abrir_categoria(categoria)

	elif nivel_menu == 1:
		var id: int = ids_criaturas[indice_seleccionado]
		_abrir_detalle_criatura(id, categoria_seleccionada)


# --------------------------------------------------
# IZQUIERDA
# --------------------------------------------------

func _izquierda() -> void:
	if nivel_menu == 1:
		# Dentro de una criatura, vuelve a categorías.
		_volver_a_categorias(false)

	else:
		# En categorías, selecciona Salir.
		seleccionando_salir = true
		indice_seleccionado = -1
		_actualizar_resaltado()


# --------------------------------------------------
# ATRÁS
# --------------------------------------------------

func _atras() -> void:
	# Si Salir ya está seleccionado, atras confirma la salida.
	if seleccionando_salir:
		_volver_al_menu()
		return

	# Si estamos dentro de una criatura, primero volvemos
	# a categorías y seleccionamos Salir directamente.
	if nivel_menu == 1:
		_volver_a_categorias(true)
		return

	# Si estamos en categorías, seleccionamos Salir
	# sin importar qué categoría estaba seleccionada.
	seleccionando_salir = true
	indice_seleccionado = -1
	_actualizar_resaltado()


# --------------------------------------------------
# VOLVER A CATEGORÍAS
# --------------------------------------------------

func _volver_a_categorias(seleccionar_salir: bool) -> void:
	nivel_menu = 0
	categoria_seleccionada = ""
	detalle_abierto = false

	_limpiar_contenedor(lista_criaturas)

	botones_criaturas.clear()
	ids_criaturas.clear()

	_limpiar_detalle()

	seleccionando_salir = seleccionar_salir

	if seleccionar_salir:
		indice_seleccionado = -1
	else:
		indice_seleccionado = indice_categoria_seleccionada

	_actualizar_resaltado()


# --------------------------------------------------
# CATEGORÍAS
# --------------------------------------------------

func _actualizar_categorias() -> void:
	_limpiar_contenedor(lista_categorias)

	botones_categorias.clear()
	claves_categorias.clear()

	var es: bool = Settings.language == "es"

	for categoria_key in CriaturasDB.CRIATURAS.keys():
		var categoria: String = str(categoria_key)

		if not Enciclopedia.categoria_tiene_desbloqueadas(categoria):
			continue

		var boton: Button = Button.new()

		boton.text = _nombre_categoria(categoria)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.focus_mode = Control.FOCUS_NONE

		boton.pressed.connect(_abrir_categoria.bind(categoria))

		var indice: int = botones_categorias.size()
		boton.mouse_entered.connect(_seleccionar_categoria_mouse.bind(indice))

		lista_categorias.add_child(boton)

		botones_categorias.append(boton)
		claves_categorias.append(categoria)

	if botones_categorias.is_empty():
		var mensaje: Label = Label.new()
		mensaje.text = "Todavía no descubriste criaturas." if es else "You haven't discovered any creatures."
		lista_categorias.add_child(mensaje)

	indice_seleccionado = 0 if not botones_categorias.is_empty() else -1
	seleccionando_salir = false

	_actualizar_resaltado()


func _seleccionar_categoria_mouse(indice: int) -> void:
	if nivel_menu != 0:
		return

	if indice < 0 or indice >= botones_categorias.size():
		return

	seleccionando_salir = false
	indice_seleccionado = indice

	_actualizar_resaltado()


func _abrir_categoria(categoria: String) -> void:
	if not CriaturasDB.CRIATURAS.has(categoria):
		return

	indice_categoria_seleccionada = claves_categorias.find(categoria)

	categoria_seleccionada = categoria
	nivel_menu = 1
	detalle_abierto = false
	seleccionando_salir = false

	_limpiar_detalle()
	_limpiar_contenedor(lista_criaturas)

	botones_criaturas.clear()
	ids_criaturas.clear()

	var es: bool = Settings.language == "es"
	var criaturas: Array = CriaturasDB.CRIATURAS[categoria]

	for criatura in criaturas:
		var id: int = criatura["id"]
		var desbloqueada: bool = Enciclopedia.esta_desbloqueada(id, categoria)

		var boton: Button = Button.new()

		if desbloqueada:
			boton.text = criatura["nombre_es"] if es else criatura["nombre_en"]
		else:
			boton.text = "???"

		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.focus_mode = Control.FOCUS_NONE

		boton.pressed.connect(
			_abrir_detalle_criatura.bind(id, categoria)
		)

		var indice: int = botones_criaturas.size()
		boton.mouse_entered.connect(_seleccionar_criatura_mouse.bind(indice))

		lista_criaturas.add_child(boton)

		botones_criaturas.append(boton)
		ids_criaturas.append(id)

	titulo_criaturas.text = _nombre_categoria(categoria)

	indice_seleccionado = 0 if not botones_criaturas.is_empty() else -1

	_actualizar_resaltado()

	if indice_seleccionado != -1:
		var primer_id: int = ids_criaturas[0]
		_seleccionar_criatura(primer_id, categoria)


# --------------------------------------------------
# SELECCIÓN DE CRIATURAS CON EL MOUSE
# --------------------------------------------------

func _seleccionar_criatura_mouse(indice: int) -> void:
	if nivel_menu != 1:
		return

	if indice < 0 or indice >= botones_criaturas.size():
		return

	indice_seleccionado = indice
	_actualizar_resaltado()

	var id: int = ids_criaturas[indice]
	_seleccionar_criatura(id, categoria_seleccionada)


# --------------------------------------------------
# DETALLE DE CRIATURAS
# --------------------------------------------------

func _abrir_detalle_criatura(id: int, categoria: String) -> void:
	if not CriaturasDB.CRIATURAS.has(categoria):
		return

	indice_seleccionado = ids_criaturas.find(id)
	detalle_abierto = true

	_actualizar_resaltado()
	_seleccionar_criatura(id, categoria)


func _seleccionar_criatura(id: int, categoria: String) -> void:
	var criatura: Dictionary = Enciclopedia.obtener_criatura(id, categoria)

	if criatura.is_empty():
		return

	var es: bool = Settings.language == "es"
	var desbloqueada: bool = Enciclopedia.esta_desbloqueada(id, categoria)

	sprite.texture = null

	if desbloqueada:
		nombre.text = criatura["nombre_es"] if es else criatura["nombre_en"]
		descripcion.text = criatura["descripcion_es"] if es else criatura["descripcion_en"]

		sprite.texture = Enciclopedia.obtener_sprite(id, categoria)

	else:
		nombre.text = "???"
		descripcion.text = "Todavía no descubriste esta criatura." if es else "You haven't discovered this creature yet."


# --------------------------------------------------
# RESALTADO DE BOTONES
# --------------------------------------------------

func _actualizar_resaltado() -> void:
	if nivel_menu == 0:
		for i in range(botones_categorias.size()):
			_aplicar_estilo_boton(
				botones_categorias[i],
				not seleccionando_salir and i == indice_seleccionado
			)

		_aplicar_estilo_boton(boton_volver, seleccionando_salir)

	else:
		_aplicar_estilo_boton(boton_volver, false)

		for i in range(botones_criaturas.size()):
			_aplicar_estilo_boton(
				botones_criaturas[i],
				i == indice_seleccionado
			)


func _aplicar_estilo_boton(boton: Button, seleccionado: bool) -> void:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()

	if seleccionado:
		estilo.bg_color = Color("#D6A43B")
		estilo.border_color = Color("#FFE09A")
	else:
		estilo.bg_color = Color("#303746")
		estilo.border_color = Color("#596273")

	estilo.set_corner_radius_all(8)
	estilo.set_border_width_all(2)

	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8

	boton.add_theme_stylebox_override("normal", estilo)
	boton.add_theme_stylebox_override("hover", estilo)
	boton.add_theme_stylebox_override("pressed", estilo)
	boton.add_theme_stylebox_override("focus", estilo)

	if seleccionado:
		boton.add_theme_color_override("font_color", Color("#252525"))
		boton.add_theme_color_override("font_hover_color", Color("#252525"))
		boton.add_theme_color_override("font_pressed_color", Color("#252525"))
	else:
		boton.add_theme_color_override("font_color", Color.WHITE)
		boton.add_theme_color_override("font_hover_color", Color.WHITE)
		boton.add_theme_color_override("font_pressed_color", Color.WHITE)


# --------------------------------------------------
# UTILIDADES
# --------------------------------------------------

func _nombre_categoria(categoria: String) -> String:
	return categoria.replace("_", " ").capitalize()


func _limpiar_detalle() -> void:
	nombre.text = ""
	descripcion.text = ""
	sprite.texture = null


func _limpiar_contenedor(contenedor: Node) -> void:
	for hijo in contenedor.get_children():
		contenedor.remove_child(hijo)
		hijo.queue_free()


func _volver_al_menu() -> void:
	var hud: Node = get_parent()

	if hud == null:
		push_error("No se encontró el HUD.")
		return

	queue_free()
	hud.show_main_menu()
