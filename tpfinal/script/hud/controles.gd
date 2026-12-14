extends Control

signal solicitar_volver
signal solicitar_continuar

var es_asistente: bool = false
var panel_explicacion_controles: PanelContainer
var etiqueta_explicacion_modo_a: Label
var etiqueta_explicacion_modo_b: Label


func _ready() -> void:
	hide()
	_inicializar_pantalla_controles()
	_configurar_selectores_controles()
	_crear_panel_explicacion_controles()


func abrir(es_configuracion_inicial: bool = false) -> void:
	es_asistente = es_configuracion_inicial
	_actualizar_selectores_controles()
	_guardar_visibilidad_botones_asistente(es_asistente)
	show()
	var selector = _obtener_selector_control()
	if selector is Control:
		selector.grab_focus()


func actualizar_idioma() -> void:
	_actualizar_textos_controles()


func actualizar_selectores_controles() -> void:
	_actualizar_selectores_controles()


func _guardar_visibilidad_botones_asistente(asistente: bool) -> void:
	var volver = _buscar_nodo_por_nombre(self, "BackButton")
	if volver == null:
		volver = _buscar_nodo_por_nombre(self, "BotonVolver")
	if volver is Control:
		volver.visible = not asistente
		volver.focus_mode = Control.FOCUS_ALL if not asistente else Control.FOCUS_NONE
	var continuar = _obtener_boton_continuar_controles()
	if continuar is Control:
		continuar.visible = asistente


func _on_controles_back_button_pressed() -> void:
	if es_asistente:
		return
	hide()
	solicitar_volver.emit()


func _on_continuar_controles_pressed() -> void:
	if not es_asistente:
		return
	hide()
	solicitar_continuar.emit()

func _inicializar_pantalla_controles() -> void:
	var raiz = self
	if raiz == null:
		push_warning("No existe la pantalla raíz 'Controles' en el HUD.")
		return

	var volver = _buscar_nodo_por_nombre(raiz, "BackButton")
	if volver == null:
		volver = _buscar_nodo_por_nombre(raiz, "BotonVolver")
	if volver is Button and not volver.pressed.is_connected(_on_controles_back_button_pressed):
		volver.pressed.connect(_on_controles_back_button_pressed)

	var continuar = _obtener_boton_continuar_controles()
	if continuar is Button and not continuar.pressed.is_connected(_on_continuar_controles_pressed):
		continuar.pressed.connect(_on_continuar_controles_pressed)


func _obtener_boton_continuar_controles() -> Node:
	var raiz = self
	if raiz == null:
		return null
	for nombre in ["Continuar", "ContinueButton", "BotonContinuar", "ContinuarButton"]:
		var nodo = _buscar_nodo_por_nombre(raiz, nombre)
		if nodo is Button:
			return nodo

	# Si la escena todavía no tiene botón Continuar, crearlo como hermano del
	# botón Volver o dentro del VBoxContainer de la pantalla de controles.
	var contenedor: Node = raiz.get_node_or_null("CenterContainer/VBoxContainer")
	if contenedor == null:
		var boton_volver = _buscar_nodo_por_nombre(raiz, "BackButton")
		if boton_volver == null:
			boton_volver = _buscar_nodo_por_nombre(raiz, "BotonVolver")
		if boton_volver != null:
			contenedor = boton_volver.get_parent()
	if contenedor == null:
		var selector = _obtener_selector_control()
		if selector != null:
			contenedor = selector.get_parent()
	if contenedor == null:
		contenedor = raiz

	var boton_nuevo := Button.new()
	boton_nuevo.name = "Continuar"
	boton_nuevo.text = "Continuar" if Settings.language == "es" else "Continue"
	boton_nuevo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton_nuevo.hide()
	contenedor.add_child(boton_nuevo)
	return boton_nuevo


func _obtener_selector_control() -> Node:
	var raiz = self
	if raiz == null:
		return null
	for nombre in ["BotonControl", "Boton Control", "Control"]:
		var nodo = _buscar_nodo_por_nombre(raiz, nombre)
		if nodo is OptionButton or nodo is Button:
			return nodo
	return null


func _obtener_selector_interaccion() -> Node:
	var raiz = self
	if raiz == null:
		return null
	for nombre in ["BotonDeInteract", "BotonDeInteraccion", "Boton Interact"]:
		var nodo = _buscar_nodo_por_nombre(raiz, nombre)
		if nodo is OptionButton or nodo is Button:
			return nodo
	return null


func _buscar_nodo_por_nombre(raiz: Node, nombre_buscado: String) -> Node:
	if raiz.name == nombre_buscado:
		return raiz
	for hijo in raiz.get_children():
		var encontrado = _buscar_nodo_por_nombre(hijo, nombre_buscado)
		if encontrado != null:
			return encontrado
	return null

func _configurar_selectores_controles() -> void:
	var selector_control = _obtener_selector_control()

	if selector_control == null:
		push_warning("No se encontró BotonControl en la pantalla Controles.")

	elif selector_control is OptionButton:
		selector_control.clear()
		if Settings.language == "es":
			selector_control.add_item("Modo A")
			selector_control.add_item("Modo B")
		else:
			selector_control.add_item("Mode A")
			selector_control.add_item("Mode B")

		if not selector_control.item_selected.is_connected(_on_selector_modo_controles_elegido):
			selector_control.item_selected.connect(_on_selector_modo_controles_elegido)

	elif selector_control is Button:
		# El selector puede recibir el foco, pero no debe activarse.
		selector_control.focus_mode = Control.FOCUS_ALL
		selector_control.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_desconectar_conexiones_selector(selector_control, "pressed")


	var selector_interaccion = _obtener_selector_interaccion()

	if selector_interaccion == null:
		push_warning("No se encontró BotonDeInteract en la pantalla Controles.")

	elif selector_interaccion is OptionButton:
		if not selector_interaccion.item_selected.is_connected(_on_selector_interaccion_elegido):
			selector_interaccion.item_selected.connect(_on_selector_interaccion_elegido)

	elif selector_interaccion is Button:
		selector_interaccion.focus_mode = Control.FOCUS_ALL
		selector_interaccion.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_desconectar_conexiones_selector(selector_interaccion, "pressed")


	_actualizar_selectores_controles()

	_crear_flechas_selector(
		_obtener_selector_control() as Control,
		"control"
	)

	_crear_flechas_selector(
		_obtener_selector_interaccion() as Control,
		"interaccion"
	)

	_actualizar_selectores_controles()
func _actualizar_selectores_controles() -> void:
	var selector_control = _obtener_selector_control()
	var modo: int = int(Settings.modo_controles)
	var prefijo_modo := "Modo" if Settings.language == "es" else "Mode"
	var texto_modo: String = prefijo_modo + " A" if modo == int(Settings.ModoControles.MODO_A) else prefijo_modo + " B"

	if selector_control is OptionButton:
		selector_control.clear()
		selector_control.add_item(prefijo_modo + " A")
		selector_control.add_item(prefijo_modo + " B")
		selector_control.select(modo)
	elif selector_control is Button:
		selector_control.text = ("Control: " if Settings.language == "es" else "Controls: ") + texto_modo

	var selector_interaccion = _obtener_selector_interaccion()
	var opciones_interaccion: Array = []

	if Settings.modo_controles == Settings.ModoControles.MODO_A:
		if Settings.language == "es":
			opciones_interaccion = ["Arriba", "E"]
		else:
			opciones_interaccion = ["Up", "E"]
	else:
		opciones_interaccion = ["W", "E"]
	if selector_interaccion is OptionButton:
		selector_interaccion.clear()
		for opcion in opciones_interaccion:
			selector_interaccion.add_item(opcion)
		selector_interaccion.select(clampi(Settings.opcion_interaccion, 0, 1))
	elif selector_interaccion is Button:
		var nombre_interaccion := "Interacción: " if Settings.language == "es" else "Interact: "
		selector_interaccion.text = nombre_interaccion + opciones_interaccion[clampi(Settings.opcion_interaccion, 0, 1)]

	_actualizar_textos_controles()
	_actualizar_estado_flechas("control")
	_actualizar_estado_flechas("interaccion")


func _texto_instruccion_tornado(tecla: String) -> String:
	# Cada baya de energía aumenta la energía máxima.
	# Sin bayas recogidas, la capacidad máxima sigue siendo 5.
	if Settings.objetosEnergiaObtenidos.is_empty():
		return ""

	return ("Tornado: " if Settings.language == "es" else "Tornado: ") + tecla + "\n"


func _actualizar_textos_controles() -> void:
	var raiz = self
	if raiz == null:
		return

	var boton_control = _obtener_selector_control()
	var boton_interaccion = _obtener_selector_interaccion()

	# Conectar los selectores para actualizar los textos al modificarlos.
	_conectar_actualizacion_selector(boton_control)
	_conectar_actualizacion_selector(boton_interaccion)

	# Determinar cómo mostrar las direcciones según el modo de guardado.
	var izquierda: String
	var derecha: String
	var arriba: String
	var abajo: String

	if Settings.language == "es":
		izquierda = "Izquierda"
		derecha = "Derecha"
		arriba = "Arriba"
		abajo = "Abajo"
	else:
		izquierda = "Left"
		derecha = "Right"
		arriba = "Up"
		abajo = "Down"

	# Obtener las opciones de interacción según el modo de controles.
	var opciones_interaccion: Array = []

	if Settings.modo_controles == Settings.ModoControles.MODO_A:
		if Settings.language == "es":
			opciones_interaccion = ["Arriba", "E"]
		else:
			opciones_interaccion = ["Up", "E"]
	else:
		opciones_interaccion = ["W", "E"]

	var indice_opcion: int = clampi(
		Settings.opcion_interaccion,
		0,
		opciones_interaccion.size() - 1
	)

	var tecla_interaccion: String = str(opciones_interaccion[indice_opcion])

	# Actualizar el botón del modo de controles.
	if boton_control is Button and not (boton_control is OptionButton):
		var prefijo_modo := "Modo" if Settings.language == "es" else "Mode"
		var texto_modo: String = (
			prefijo_modo + " A"
			if Settings.modo_controles == Settings.ModoControles.MODO_A
			else prefijo_modo + " B"
		)

		boton_control.text = (
			"Control: " if Settings.language == "es"
			else "Controls: "
		) + texto_modo

	# Actualizar el botón de interacción.
	if boton_interaccion is Button and not (boton_interaccion is OptionButton):
		var nombre_interaccion: String = (
			"Interacción: "
			if Settings.language == "es"
			else "Interact: "
		)

		boton_interaccion.text = nombre_interaccion + tecla_interaccion

	# Actualizar los textos generales de la pantalla.
	var titulo = _buscar_nodo_por_nombre(raiz, "Title")

	if titulo is Label:
		titulo.text = (
			"Controles"
			if Settings.language == "es"
			else "Controls"
		)

	var volver = _buscar_nodo_por_nombre(raiz, "BackButton")

	if volver is Button:
		volver.text = (
			"Volver"
			if Settings.language == "es"
			else "Back"
		)

	var continuar = _obtener_boton_continuar_controles()

	if continuar is Button:
		continuar.text = (
			"Continuar"
			if Settings.language == "es"
			else "Continue"
		)

	# Actualizar la explicación de ambos modos.
	if (
		is_instance_valid(etiqueta_explicacion_modo_a)
		and is_instance_valid(etiqueta_explicacion_modo_b)
	):
		if Settings.language == "es":
			etiqueta_explicacion_modo_a.text = (
				"MODO A · FLECHAS\n"
				+ "Mover: " + izquierda + " / " + derecha + "\n"
				+ "Saltar: Espacio\n"
				+ "Salto fuego: Z\n"
				+ "Diálogo: Z o Espacio\n"
				+ "Interacción: " + (
					arriba if Settings.opcion_interaccion == 0 else "E"
				) + "\n"
				+ "Madriguera: " + abajo + "\n"
				+ _texto_instruccion_tornado("X")
				+ "TurboFuego: C"
			)

			etiqueta_explicacion_modo_b.text = (
				"MODO B · WASD\n"
				+ "Mover: A / D\n"
				+ "Saltar: N\n"
				+ "Salto fuego: J\n"
				+ "Diálogo: J o N\n"
				+ "Interacción: " + (
					"W" if Settings.opcion_interaccion == 0 else "E"
				) + "\n"
				+ "Madriguera: S\n"
				+ _texto_instruccion_tornado("K")
				+ "TurboFuego: L"
			)
		else:
			etiqueta_explicacion_modo_a.text = (
				"MODE A · ARROW KEYS\n"
				+ "Move: " + izquierda + " / " + derecha + "\n"
				+ "Jump: Space\n"
				+ "Fire jump: Z\n"
				+ "Dialogue: Z or Space\n"
				+ "Interact: " + (
					arriba if Settings.opcion_interaccion == 0 else "E"
				) + "\n"
				+ "Burrow: " + abajo + "\n"
				+ _texto_instruccion_tornado("X")
				+ "TurboFire: C"
			)

			etiqueta_explicacion_modo_b.text = (
				"MODE B · WASD\n"
				+ "Move: A / D\n"
				+ "Jump: N\n"
				+ "Fire jump: Y\n"
				+ "Dialogue: J or N\n"
				+ "Interact: " + (
					"W" if Settings.opcion_interaccion == 0 else "E"
				) + "\n"
				+ "Burrow: S\n"
				+ _texto_instruccion_tornado("K")
				+ "TurboFire: L"
			)
			
func _conectar_actualizacion_selector(selector) -> void:
	if not selector is Control:
		return

	var actualizar_diferido := Callable(
		self,
		"_actualizar_textos_controles_diferido"
	)


	# Conectar también las flechas laterales.
	var contenedor = selector.get_parent()

	if contenedor is HBoxContainer:
		for hijo in contenedor.get_children():
			if hijo is Button and hijo.name.begins_with("Flecha"):
				if not hijo.pressed.is_connected(actualizar_diferido):
					hijo.pressed.connect(actualizar_diferido)


func _actualizar_textos_controles_diferido() -> void:
	call_deferred("_actualizar_textos_controles")


func _crear_panel_explicacion_controles() -> void:
	var raiz = self
	if not raiz is Control:
		return

	var existente = raiz.get_node_or_null("ExplicacionModosPanel")

	if existente is PanelContainer:
		panel_explicacion_controles = existente
		etiqueta_explicacion_modo_a = existente.get_node_or_null("VBox/ModoA") as Label
		etiqueta_explicacion_modo_b = existente.get_node_or_null("VBox/ModoB") as Label
		_actualizar_textos_controles()
		return

	panel_explicacion_controles = PanelContainer.new()
	panel_explicacion_controles.name = "ExplicacionModosPanel"
	panel_explicacion_controles.anchor_left = 0.63
	panel_explicacion_controles.anchor_top = 0.20
	panel_explicacion_controles.anchor_right = 0.98
	panel_explicacion_controles.anchor_bottom = 0.82
	panel_explicacion_controles.offset_left = 0
	panel_explicacion_controles.offset_top = 0
	panel_explicacion_controles.offset_right = 0
	panel_explicacion_controles.offset_bottom = 0
	panel_explicacion_controles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(panel_explicacion_controles)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_explicacion_controles.add_child(vbox)

	etiqueta_explicacion_modo_a = Label.new()
	etiqueta_explicacion_modo_a.name = "ModoA"
	etiqueta_explicacion_modo_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_explicacion_modo_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(etiqueta_explicacion_modo_a)

	var separador := HSeparator.new()
	vbox.add_child(separador)

	etiqueta_explicacion_modo_b = Label.new()
	etiqueta_explicacion_modo_b.name = "ModoB"
	etiqueta_explicacion_modo_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_explicacion_modo_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(etiqueta_explicacion_modo_b)

	_actualizar_textos_controles()


func _on_boton_control_pressed() -> void:
	# Se declara el tipo explícitamente y se asigna el siguiente perfil.
	var nuevo_modo: int = int(Settings.ModoControles.MODO_A)
	if int(Settings.modo_controles) == int(Settings.ModoControles.MODO_A):
		nuevo_modo = int(Settings.ModoControles.MODO_B)
	_aplicar_modo_controles_elegido(nuevo_modo)


func _on_selector_modo_controles_elegido(indice: int) -> void:
	var nuevo_modo: int = int(Settings.ModoControles.MODO_A)
	if indice == 1:
		nuevo_modo = int(Settings.ModoControles.MODO_B)
	_aplicar_modo_controles_elegido(nuevo_modo)


func _aplicar_modo_controles_elegido(nuevo_modo: int) -> void:
	Settings.cambiar_modo_controles(nuevo_modo)
	_actualizar_selectores_controles()
	_guardar_cambio_controles_si_corresponde()


func _on_boton_interaccion_pressed() -> void:
	var nueva_opcion: int = 0 if int(Settings.opcion_interaccion) == 1 else 1
	_aplicar_opcion_interaccion_elegida(nueva_opcion)


func _on_selector_interaccion_elegido(indice: int) -> void:
	_aplicar_opcion_interaccion_elegida(indice)


func _aplicar_opcion_interaccion_elegida(nueva_opcion: int) -> void:
	Settings.cambiar_opcion_interaccion(nueva_opcion)
	_actualizar_selectores_controles()
	_guardar_cambio_controles_si_corresponde()


func _guardar_cambio_controles_si_corresponde() -> void:
	if es_asistente:
		# Se guardan los valores provisionales, pero el indicador de controles
		# solo pasa a true al pulsar Continuar.
		Save.guardar_configuracion_preferencias()
	else:
		Save.controles_configurados = true
		Save.guardar_configuracion_preferencias()


func _cambiar_selector_con_flechas(nodo: Node, direccion: int) -> void:
	if nodo == _obtener_selector_control():
		var nuevo_modo: int = int(Settings.ModoControles.MODO_A)
		if direccion > 0:
			nuevo_modo = int(Settings.ModoControles.MODO_B)
		_aplicar_modo_controles_elegido(nuevo_modo)
	elif nodo == _obtener_selector_interaccion():
		var nueva_opcion: int = 0
		if direccion > 0:
			nueva_opcion = 1
		_aplicar_opcion_interaccion_elegida(nueva_opcion)




func _input(event: InputEvent) -> void:

	if not event is InputEventKey:
		return

	var tecla := event as InputEventKey

	if not tecla.pressed:
		return

	var codigo_fisico := tecla.physical_keycode
	var codigo_logico := tecla.keycode

	var izquierda := (
		codigo_fisico == KEY_LEFT
		or codigo_logico == KEY_LEFT
	)

	var derecha := (
		codigo_fisico == KEY_RIGHT
		or codigo_logico == KEY_RIGHT
	)

	if not izquierda and not derecha:
		return

	# =====================================================
	# SELECTORES DE CONTROLES
	# =====================================================

	var raiz = self

	if raiz == null or not raiz.visible:
		return

	if tecla.echo:
		return

	var enfocado := get_viewport().gui_get_focus_owner()

	if enfocado != _obtener_selector_control() and enfocado != _obtener_selector_interaccion():
		return

	if izquierda or codigo_fisico == KEY_A or codigo_logico == KEY_A:
		_cambiar_selector_con_flechas(enfocado, -1)
		get_viewport().set_input_as_handled()

	elif derecha or codigo_fisico == KEY_D or codigo_logico == KEY_D:
		_cambiar_selector_con_flechas(enfocado, 1)
		get_viewport().set_input_as_handled()


func _crear_flechas_selector(selector: Control, tipo: String) -> void:
	var padre = selector.get_parent()
	if padre == null:
		return

	var indice_original = selector.get_index()

	var contenedor := HBoxContainer.new()
	contenedor.name = "ContenedorFlechas"
	contenedor.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	contenedor.add_theme_constant_override("separation", 8)

	var flecha_izquierda := Button.new()
	flecha_izquierda.name = "FlechaIzquierda"

	var flecha_derecha := Button.new()
	flecha_derecha.name = "FlechaDerecha"


	flecha_izquierda.text = "<"
	flecha_derecha.text = ">"

	for flecha in [flecha_izquierda, flecha_derecha]:
		flecha.custom_minimum_size = Vector2(40, 0)
		flecha.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		flecha.focus_mode = Control.FOCUS_NONE
		flecha.add_theme_font_size_override("font_size", 24)

	flecha_izquierda.pressed.connect(
		_on_flecha_selector_pressed.bind(tipo, -1)
	)

	flecha_derecha.pressed.connect(
		_on_flecha_selector_pressed.bind(tipo, 1)
	)

	# Sacar el selector de su posición original.
	padre.remove_child(selector)

	# Orden horizontal: izquierda, selector, derecha.
	contenedor.add_child(flecha_izquierda)
	contenedor.add_child(selector)
	contenedor.add_child(flecha_derecha)

	padre.add_child(contenedor)
	padre.move_child(contenedor, indice_original)
func _desconectar_conexiones_selector(nodo: Object, nombre_senal: String) -> void:
	if not nodo.has_signal(nombre_senal):
		return

	# get_signal_connection_list devuelve las conexiones existentes, incluidas
	# las creadas desde el editor de escenas.
	var conexiones: Array = nodo.get_signal_connection_list(nombre_senal)
	for conexion in conexiones:
		var callable_conectado: Callable = conexion.get("callable", Callable())
		if callable_conectado.is_valid() and nodo.is_connected(nombre_senal, callable_conectado):
			nodo.disconnect(nombre_senal, callable_conectado)


func _on_flecha_selector_pressed(tipo: String, direccion: int) -> void:
	if tipo == "control":
		var modo_actual := int(Settings.modo_controles)

		if direccion < 0 and modo_actual == int(Settings.ModoControles.MODO_A):
			return

		if direccion > 0 and modo_actual == int(Settings.ModoControles.MODO_B):
			return

		var nuevo_modo := (
			int(Settings.ModoControles.MODO_A)
			if direccion < 0
			else int(Settings.ModoControles.MODO_B)
		)

		_aplicar_modo_controles_elegido(nuevo_modo)

	elif tipo == "interaccion":
		var opcion_actual := int(Settings.opcion_interaccion)

		if direccion < 0 and opcion_actual <= 0:
			return

		if direccion > 0 and opcion_actual >= 1:
			return

		_aplicar_opcion_interaccion_elegida(
			clampi(opcion_actual + direccion, 0, 1)
		)


func _actualizar_estado_flechas(tipo: String) -> void:
	var raiz = self
	if raiz == null:
		return

	var selector: Control
	var posicion: int

	if tipo == "control":
		selector = _obtener_selector_control()
		posicion = int(Settings.modo_controles)
	else:
		selector = _obtener_selector_interaccion()
		posicion = int(Settings.opcion_interaccion)

	if selector == null:
		return

	var contenedor := selector.get_parent()
	if contenedor == null:
		return

	var izquierda := contenedor.get_node_or_null("FlechaIzquierda")
	var derecha := contenedor.get_node_or_null("FlechaDerecha")

	if izquierda is Button:
		izquierda.disabled = posicion <= 0
		izquierda.modulate = (
			Color(0.4, 0.4, 0.4, 1.0)
			if izquierda.disabled
			else Color.WHITE
		)

	if derecha is Button:
		derecha.disabled = posicion >= 1
		derecha.modulate = (
			Color(0.4, 0.4, 0.4, 1.0)
			if derecha.disabled
			else Color.WHITE
		)
		

func es_selector(nodo: Node) -> bool:
	return nodo == _obtener_selector_control() or nodo == _obtener_selector_interaccion()
