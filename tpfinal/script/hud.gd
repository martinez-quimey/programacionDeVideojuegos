extends CanvasLayer


signal start_game
signal retry_game
signal main_menu
signal continue_game
signal mostrar_creditos

var pantallas_visibles_antes_de_advertencia: Array[Control] = []


enum PasoConfiguracionInicial {
	NINGUNO,
	IDIOMA,
	CONTROLES
}

var origen_controles: String = "opciones"
var pantalla_controles: Control
# Indica desde dónde se abrió la pantalla de sonido.
var origen_sonido: String = "opciones"

var configuracion_inicial_activa: bool = false
var paso_configuracion_inicial: PasoConfiguracionInicial = PasoConfiguracionInicial.NINGUNO
# =========================================================
# SONIDO DE BOTONES
# =========================================================

# Cambiá esta ruta por la ubicación definitiva del sonido.
const RUTA_SONIDO_BOTON_PRESIONADO := "res://sonidos/botonPresionado.ogg"

# AudioStreamPlayer creado como hijo directo del HUD.
@onready var reproductor_sonido_boton: AudioStreamPlayer = (
	get_node_or_null("AudioStreamPlayer") as AudioStreamPlayer
)

var sonido_boton_presionado: AudioStream



# =========================================================
# READY
# =========================================================

func _ready() -> void:
	# Conectar la señal de la escena Sonido.
	if not $Sonido.volver.is_connected(_on_sonido_volver):
		$Sonido.volver.connect(_on_sonido_volver)
	# Cargar el sonido genérico de los botones.
	if ResourceLoader.exists(RUTA_SONIDO_BOTON_PRESIONADO):
		sonido_boton_presionado = load(RUTA_SONIDO_BOTON_PRESIONADO) as AudioStream
	else:
		push_warning(
			"No existe el sonido de botones: "
			+ RUTA_SONIDO_BOTON_PRESIONADO
		)

	if reproductor_sonido_boton == null:
		push_warning(
			"No se encontró un AudioStreamPlayer llamado AudioStreamPlayer como hijo directo del HUD."
		)
	elif AudioServer.get_bus_index("Sonido") != -1:
		# Así el volumen del efecto también responde al ajuste de Sonido.
		reproductor_sonido_boton.bus = "Sonido"

	# El español es el idioma predeterminado en la primera ejecución.
	# Si ya hay un idioma guardado, se respeta.
	if Settings.language.is_empty():
		Settings.language = "es"


	$Confirmacion.hide()
	$Sonido.hide()
	$Opciones.hide()


	var pantalla_controles_inicial = get_node_or_null("Controles")
	if pantalla_controles_inicial is Control:
		pantalla_controles_inicial.hide()


	# Recuperar los datos antes de actualizar el estado de los botones.
	# En modo navegador, los datos están en memoria y no existe RUTA_GUARDADO.
	if Save.hay_datos_guardados():
		Save.cargar_partida()

	var start_button = $MainMenu/MarginContainer/CenterContainer/VBoxContainer/StartButton
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)

	var continue_button = $MainMenu/MarginContainer/CenterContainer/VBoxContainer/ContinueButton
	if not continue_button.pressed.is_connected(_on_continuar_partida_pressed):
		continue_button.pressed.connect(_on_continuar_partida_pressed)

	var selector_button = $MainMenu/MarginContainer/CenterContainer/VBoxContainer/SelectorNiveles
	if not selector_button.pressed.is_connected(_on_selector_niveles_pressed):
		selector_button.pressed.connect(_on_selector_niveles_pressed)

	# Botón Opciones del menú principal.
	var opciones_button: Button = null
	var vbox_principal = $MainMenu/MarginContainer/CenterContainer/VBoxContainer

	for nombre in ["Opciones", "OpcionesButton", "OptionsButton", "Options"]:
		var nodo = vbox_principal.get_node_or_null(nombre)
		if nodo is Button:
			opciones_button = nodo
			break

	if opciones_button != null:
		if not opciones_button.pressed.is_connected(_on_opciones_button_pressed):
			opciones_button.pressed.connect(_on_opciones_button_pressed)

	var quit_button = $MainMenu/MarginContainer/CenterContainer/VBoxContainer/QuitGameButton
	if not quit_button.pressed.is_connected(_on_quit_game_button_pressed):
		quit_button.pressed.connect(_on_quit_game_button_pressed)
		
		# Botón de créditos.
	var creditos_button = _buscar_nodo_por_nombre($MainMenu, "Creditos")

	if creditos_button is Button:
		if not creditos_button.pressed.is_connected(_on_creditos_pressed):
			creditos_button.pressed.connect(_on_creditos_pressed)

	var retry_button = $GameOver/CenterContainer/VBoxContainer/RetryButton
	if not retry_button.pressed.is_connected(_on_retry_button_pressed):
		retry_button.pressed.connect(_on_retry_button_pressed)

	var game_over_menu_button = $GameOver/CenterContainer/VBoxContainer/MainMenuButton
	if not game_over_menu_button.pressed.is_connected(_on_main_menu_button_pressed):
		game_over_menu_button.pressed.connect(_on_main_menu_button_pressed)

	# Botones del menú de idioma.
	var spanish_button = $LanguageMenu/CenterContainer/VBoxContainer/SpanishButton
	if not spanish_button.pressed.is_connected(_on_spanish_button_pressed):
		spanish_button.pressed.connect(_on_spanish_button_pressed)

	var english_button = $LanguageMenu/CenterContainer/VBoxContainer/EnglishButton
	if not english_button.pressed.is_connected(_on_english_button_pressed):
		english_button.pressed.connect(_on_english_button_pressed)

	var back_button = $LanguageMenu/CenterContainer/VBoxContainer/BackButton
	if not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)

	# Botones de Opciones.
	var opciones_vbox = $Opciones/MarginContainer/CenterContainer/VBoxContainer

	var opciones_back_button = opciones_vbox.get_node_or_null("BackButton")
	if opciones_back_button is Button and not opciones_back_button.pressed.is_connected(_on_opciones_back_button_pressed):
		opciones_back_button.pressed.connect(_on_opciones_back_button_pressed)

	var opciones_sonido_button = opciones_vbox.get_node_or_null("Sonido")
	if opciones_sonido_button is Button and not opciones_sonido_button.pressed.is_connected(_on_sonido_button_pressed):
		opciones_sonido_button.pressed.connect(_on_sonido_button_pressed)

	var opciones_language_button = opciones_vbox.get_node_or_null("LanguageButton")
	if opciones_language_button is Button and not opciones_language_button.pressed.is_connected(_on_language_button_pressed):
		opciones_language_button.pressed.connect(_on_language_button_pressed)

	var opciones_controles_button = opciones_vbox.get_node_or_null("Controles")
	if opciones_controles_button is Button and not opciones_controles_button.pressed.is_connected(_on_controles_button_pressed):
		opciones_controles_button.pressed.connect(_on_controles_button_pressed)


	# Botones de pausa.
	var continuar_button = $Pause/CenterContainer/VBoxContainer/Continuar
	if not continuar_button.pressed.is_connected(_on_continuar_button_pressed):
		continuar_button.pressed.connect(_on_continuar_button_pressed)

	# Botón Sonido de pausa.
	var pause_sonido_button = $Pause/CenterContainer/VBoxContainer/Sonido
	if not pause_sonido_button.pressed.is_connected(_on_pause_sonido_pressed):
		pause_sonido_button.pressed.connect(_on_pause_sonido_pressed)

	var pause_menu_button = $Pause/CenterContainer/VBoxContainer/MainMenuButton
	if not pause_menu_button.pressed.is_connected(_on_main_menu_button2_pressed):
		pause_menu_button.pressed.connect(_on_main_menu_button2_pressed)

	# Confirmación de nueva partida.
	var yes_button = $Confirmacion/CenterContainer/VBoxContainer/YesButton
	if not yes_button.pressed.is_connected(_on_yes_button_pressed):
		yes_button.pressed.connect(_on_yes_button_pressed)

	var no_button = $Confirmacion/CenterContainer/VBoxContainer/NoButton
	if not no_button.pressed.is_connected(_on_no_button_pressed):
		no_button.pressed.connect(_on_no_button_pressed)

	# Selector de niveles.
	var selector_back_button = $SelectorNiveles/CenterContainer/VBoxContainer/BackButton
	if not selector_back_button.pressed.is_connected(_on_selector_niveles_back_pressed):
		selector_back_button.pressed.connect(_on_selector_niveles_back_pressed)

	# Conectar la pantalla Controles separada.
	pantalla_controles = get_node_or_null("Controles") as Control
	if pantalla_controles == null:
		push_error("No existe el nodo Controles o no es un Control.")
	else:
		if pantalla_controles.has_signal("solicitar_volver"):
			var volver_callable := Callable(self, "_al_volver_de_controles")
			if not pantalla_controles.is_connected("solicitar_volver", volver_callable):
				pantalla_controles.connect("solicitar_volver", volver_callable)
		if pantalla_controles.has_signal("solicitar_continuar"):
			var continuar_callable := Callable(self, "_al_continuar_de_controles")
			if not pantalla_controles.is_connected("solicitar_continuar", continuar_callable):
				pantalla_controles.connect("solicitar_continuar", continuar_callable)

	# Botón Controles del menú de pausa. Es opcional: lo agregás desde el editor.
	var pause_controles_button = $Pause/CenterContainer/VBoxContainer.get_node_or_null("Controles")
	if pause_controles_button is Button and not pause_controles_button.pressed.is_connected(_on_pause_controles_pressed):
		pause_controles_button.pressed.connect(_on_pause_controles_pressed)

	# Conectar el sonido a todos los botones existentes y a los que se
	# agreguen dinámicamente más adelante.
	_conectar_sonido_botones(self)

	# El HUD es hijo de la escena principal. Su _ready se ejecuta antes
	# que el _ready del padre, que es donde se configura Save. Por eso
	# la pantalla inicial se decide de forma diferida.
	call_deferred("_inicializar_interfaz_tras_cargar_preferencias")


func _inicializar_interfaz_tras_cargar_preferencias() -> void:
	# Esperar a que termine la inicialización de los demás nodos de la escena.
	await get_tree().process_frame

	if Settings.language.is_empty():
		Settings.language = "es"

	# Los selectores se inicializan de nuevo con los valores ya cargados desde Save.
	_actualizar_selectores_controles()
	update_language()
	actualizar_estado_botones()

	# El asistente solo aparece si las preferencias realmente faltan.
	if not Save.configuracion_inicial_completa():
		configuracion_inicial_activa = true
		_continuar_asistente_configuracion()
	else:
		configuracion_inicial_activa = false
		paso_configuracion_inicial = PasoConfiguracionInicial.NINGUNO
		show_main_menu()


# =========================================================
# SONIDO GLOBAL DE BOTONES
# =========================================================

func _conectar_sonido_botones(nodo: Node) -> void:
	# BaseButton incluye Button y los controles derivados de botones.
	if nodo is BaseButton:
		var boton := nodo as BaseButton
		if not boton.pressed.is_connected(_reproducir_sonido_boton):
			boton.pressed.connect(_reproducir_sonido_boton)

	# Escuchar nuevos hijos para cubrir botones creados durante el juego,
	# por ejemplo, los botones del selector de niveles.
	if not nodo.child_entered_tree.is_connected(_on_hud_child_entered_tree):
		nodo.child_entered_tree.connect(_on_hud_child_entered_tree)

	for hijo in nodo.get_children():
		_conectar_sonido_botones(hijo)


func _on_hud_child_entered_tree(hijo: Node) -> void:
	_conectar_sonido_botones(hijo)


func _reproducir_sonido_boton() -> void:
	if not is_instance_valid(reproductor_sonido_boton):
		return

	if sonido_boton_presionado == null:
		return

	reproductor_sonido_boton.stream = sonido_boton_presionado
	reproductor_sonido_boton.play()







# =========================================================
# ASISTENTE DE CONFIGURACIÓN INICIAL
# =========================================================

func _continuar_asistente_configuracion() -> void:
	if not configuracion_inicial_activa:
		return

	if not Save.idioma_configurado:
		paso_configuracion_inicial = PasoConfiguracionInicial.IDIOMA
		show_language_menu()
		var volver_idioma = $LanguageMenu/CenterContainer/VBoxContainer.get_node_or_null("BackButton")
		if volver_idioma is Control:
			volver_idioma.hide()
		return

	
	if not Save.controles_configurados:
		paso_configuracion_inicial = PasoConfiguracionInicial.CONTROLES
		show_controles_menu(true)
		return

	# Las tres preferencias ya están configuradas.
	configuracion_inicial_activa = false
	paso_configuracion_inicial = PasoConfiguracionInicial.NINGUNO
	_guardar_visibilidad_botones_asistente(false)
	Save.guardar_configuracion_preferencias()
	show_main_menu()


func _guardar_visibilidad_botones_asistente(es_asistente: bool) -> void:
	var volver_idioma = $LanguageMenu/CenterContainer/VBoxContainer.get_node_or_null("BackButton")
	if volver_idioma is Control:
		volver_idioma.visible = not es_asistente
		volver_idioma.focus_mode = Control.FOCUS_ALL if not es_asistente else Control.FOCUS_NONE


func _actualizar_selectores_controles() -> void:
	if is_instance_valid(pantalla_controles) and pantalla_controles.has_method("actualizar_selectores_controles"):
		pantalla_controles.call("actualizar_selectores_controles")


func _buscar_nodo_por_nombre(raiz: Node, nombre_buscado: String) -> Node:
	if raiz.name == nombre_buscado:
		return raiz
	for hijo in raiz.get_children():
		var encontrado = _buscar_nodo_por_nombre(hijo, nombre_buscado)
		if encontrado != null:
			return encontrado
	return null

func show_controles_menu(es_asistente: bool = false, origen: String = "opciones") -> void:
	if es_asistente:
		origen_controles = "asistente"
	else:
		origen_controles = origen

	$MainMenu.hide()
	$GameOver.hide()
	$LanguageMenu.hide()
	$Sonido.hide()
	$Opciones.hide()
	$Pause.hide()
	$SelectorNiveles.hide()
	$Confirmacion.hide()

	if not is_instance_valid(pantalla_controles):
		pantalla_controles = get_node_or_null("Controles") as Control
	if pantalla_controles == null:
		push_error("No existe la pantalla Controles.")
		return

	if pantalla_controles.has_method("abrir"):
		pantalla_controles.call("abrir", es_asistente)
	else:
		pantalla_controles.show()


func _on_controles_button_pressed() -> void:
	configuracion_inicial_activa = false
	paso_configuracion_inicial = PasoConfiguracionInicial.NINGUNO
	show_controles_menu(false, "opciones")


func _on_pause_controles_pressed() -> void:
	show_controles_menu(false, "pausa")


func _al_volver_de_controles() -> void:
	if origen_controles == "pausa":
		show_pause_menu()
		var boton = $Pause/CenterContainer/VBoxContainer.get_node_or_null("Controles")
		if boton is Control:
			boton.grab_focus()
	else:
		show_opciones()


func _al_continuar_de_controles() -> void:
	if configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.CONTROLES:
		Save.confirmar_controles_configurados()
		_continuar_asistente_configuracion()
	else:
		Save.controles_configurados = true
		Save.guardar_configuracion_preferencias()
		_al_volver_de_controles()


# =========================================================
# NAVEGACIÓN CON TECLADO
# =========================================================
#
# La acción "pausa" NO se procesa acá.
#
# Main.gd se encarga de detectar "pausa".
#
# HUD solamente procesa:
#
# arriba
# abajo
# adelante
#

func _unhandled_input(event: InputEvent) -> void:

	if not event.is_pressed():
		return


	# =====================================================
	# SUBIR
	# =====================================================

	if event.is_action_pressed("arriba"):

		mover_seleccion(-1)

		get_viewport().set_input_as_handled()


	# =====================================================
	# BAJAR
	# =====================================================

	elif event.is_action_pressed("abajo"):

		mover_seleccion(1)

		get_viewport().set_input_as_handled()


	# =====================================================
	# SELECCIONAR
	# =====================================================

	elif event.is_action_pressed("adelante"):

		activar_seleccion()

		get_viewport().set_input_as_handled()


# =========================================================
# OBTENER BOTONES VISIBLES
# =========================================================

func obtener_botones_visibles() -> Array[Button]:

	var botones: Array[Button] = []


	var menus = [
		$MainMenu,
		$GameOver,
		$Opciones,
		$LanguageMenu,
		$Pause,
		$Confirmacion,
		$SelectorNiveles,
		$Controles,
		$Sonido
	]


	for menu in menus:

		if not menu.visible:
			continue


		var botones_menu = buscar_botones(
			menu
		)


		for boton in botones_menu:

			if not boton.disabled and boton.visible:

				botones.append(
					boton
				)


	return botones


# =========================================================
# BUSCAR BOTONES
# =========================================================

func buscar_botones(
	nodo: Node
) -> Array[Button]:

	var resultado: Array[Button] = []


	for hijo in nodo.get_children():

		if hijo is Button:

			resultado.append(
				hijo
			)


		resultado.append_array(
			buscar_botones(hijo)
		)


	return resultado


# =========================================================
# MOVER SELECCIÓN
# =========================================================

func mover_seleccion(
	direccion: int
) -> void:

	var botones = (
		obtener_botones_visibles()
	)


	if botones.is_empty():
		return


	var boton_actual = (
		get_viewport().gui_get_focus_owner()
	)


	var indice_actual = (
		botones.find(
			boton_actual
		)
	)


	if indice_actual == -1:

		botones[0].grab_focus()

		return


	var nuevo_indice = (
		indice_actual + direccion
	)


	if nuevo_indice < 0:

		nuevo_indice = 0


	if nuevo_indice >= botones.size():

		nuevo_indice = (
			botones.size() - 1
		)


	botones[
		nuevo_indice
	].grab_focus()


# =========================================================
# ACTIVAR SELECCIÓN
# =========================================================
func activar_seleccion() -> void:
	var boton_actual = get_viewport().gui_get_focus_owner()

	# Los selectores de controles no se pueden activar.
	# Solamente se modifican usando las flechas izquierda y derecha.
	if is_instance_valid(pantalla_controles):
		if pantalla_controles.has_method("es_selector"):
			if pantalla_controles.call("es_selector", boton_actual):
				return

	# El resto de los botones funciona normalmente.
	if boton_actual is Button and not boton_actual.disabled:
		boton_actual.pressed.emit()

func show_main_menu() -> void:

	$Sonido.hide()
	$Opciones.hide()
	$Controles.hide()
	$MainMenu.show()

	$GameOver.hide()

	$LanguageMenu.hide()

	$Pause.hide()

	$SelectorNiveles.hide()

	$Confirmacion.hide()


	actualizar_estado_botones()


	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/StartButton.grab_focus()


# =========================================================
# GAME OVER
# =========================================================

func show_game_over() -> void:

	$Sonido.hide()
	$Opciones.hide()
	$Controles.hide()
	$MainMenu.hide()

	$GameOver.show()

	$LanguageMenu.hide()

	$Pause.hide()

	$SelectorNiveles.hide()

	$Confirmacion.hide()


	$GameOver/CenterContainer/VBoxContainer/RetryButton.grab_focus()


# =========================================================
# MENÚ OPCIONES
# =========================================================

func show_opciones() -> void:
	$MainMenu.hide()
	$GameOver.hide()
	$LanguageMenu.hide()
	$Sonido.hide()
	$Controles.hide()
	$Pause.hide()
	$SelectorNiveles.hide()
	$Confirmacion.hide()
	$Opciones.show()
	var vbox = $Opciones/MarginContainer/CenterContainer/VBoxContainer
	var primer_boton = vbox.get_node_or_null("LanguageButton")
	if primer_boton == null:
		primer_boton = vbox.get_node_or_null("Sonido")

	if primer_boton == null:
		primer_boton = vbox.get_node_or_null("Controles")
	if primer_boton is Control:
		primer_boton.grab_focus()

# =========================================================
# MENÚ IDIOMA
# =========================================================

func show_language_menu() -> void:

	$Sonido.hide()
	$Opciones.hide()

	$Controles.hide()
	$MainMenu.hide()

	$GameOver.hide()

	$LanguageMenu.show()

	$Pause.hide()

	$SelectorNiveles.hide()

	$Confirmacion.hide()


	var boton_volver_idioma = $LanguageMenu/CenterContainer/VBoxContainer.get_node_or_null("BackButton")
	if boton_volver_idioma is Control:
		var durante_asistente := configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.IDIOMA
		boton_volver_idioma.visible = not durante_asistente
		boton_volver_idioma.focus_mode = Control.FOCUS_NONE if durante_asistente else Control.FOCUS_ALL

	$LanguageMenu/CenterContainer/VBoxContainer/SpanishButton.grab_focus()


# =========================================================
# MENÚ PAUSA
# =========================================================

func show_pause_menu() -> void:

	$Sonido.hide()
	$Opciones.hide()

	$Controles.hide()
	$MainMenu.hide()

	$Pause.show()

	$LanguageMenu.hide()

	$GameOver.hide()

	$SelectorNiveles.hide()

	$Confirmacion.hide()


	$Pause/CenterContainer/VBoxContainer/Continuar.grab_focus()


# =========================================================
# SELECTOR DE NIVELES
# =========================================================

func show_selector_niveles() -> void:

	$Sonido.hide()
	$Opciones.hide()
	$Controles.hide()
	$MainMenu.hide()

	$GameOver.hide()

	$LanguageMenu.hide()

	$Pause.hide()

	$SelectorNiveles.show()

	$Confirmacion.hide()


	actualizar_selector_niveles()


func _actualizar_texto_boton_opciones_menu(texto: String) -> void:
	var vbox = $MainMenu/MarginContainer/CenterContainer/VBoxContainer
	for nombre in ["Opciones", "OpcionesButton", "OptionsButton", "Options"]:
		var boton = vbox.get_node_or_null(nombre)
		if boton is Button:
			boton.text = texto
			return


# =========================================================
# IDIOMA
# =========================================================


func update_language() -> void:
	# Evitar que un idioma vacío o inválido deje los textos originales
	# de la escena, como "Start".
	if Settings.language != "es" and Settings.language != "en":
		Settings.language = "es"

	var es: bool = Settings.language == "es"

	# Menú principal.
	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/Title.text = "Eva\nTwo Tales\nKitsune"
	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/StartButton.text = "Nueva partida" if es else "New Game"
	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/ContinueButton.text = "Continuar" if es else "Continue"
	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/SelectorNiveles.text = "Selector de niveles" if es else "Level Select"
	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/QuitGameButton.text = "Cerrar juego" if es else "Quit Game"
	_actualizar_texto_boton_opciones_menu("Opciones" if es else "Options")
		# Botón de créditos.
	var boton_creditos = _buscar_nodo_por_nombre($MainMenu, "Creditos")

	if boton_creditos is Button:
		boton_creditos.text = "Créditos" if es else "Credits"
	# Menú de opciones.
	var opciones = $Opciones/MarginContainer/CenterContainer/VBoxContainer
	opciones.get_node("LanguageButton").text = "Idioma" if es else "Language"
	opciones.get_node("Sonido").text = "Sonido" if es else "Sound"

	var controles_opciones = opciones.get_node_or_null("Controles")
	if controles_opciones is Button:
		controles_opciones.text = "Controles" if es else "Controls"

	var volver_opciones = opciones.get_node_or_null("BackButton")
	if volver_opciones is Button:
		volver_opciones.text = "Volver" if es else "Back"

	# Menú de sonido.
	$Sonido.actualizar_idioma()
	
	# Menú de idioma.
	var idioma = $LanguageMenu/CenterContainer/VBoxContainer
	idioma.get_node("Title").text = "Idioma" if es else "Language"
	idioma.get_node("SpanishButton").text = "Español"
	idioma.get_node("EnglishButton").text = "English"
	idioma.get_node("BackButton").text = "Volver" if es else "Back"

	# Pantalla de Game Over.
	var game_over = $GameOver/CenterContainer/VBoxContainer
	game_over.get_node("Message").text = "Fin de la partida" if es else "Game Over"
	game_over.get_node("RetryButton").text = "Reintentar" if es else "Retry"
	game_over.get_node("MainMenuButton").text = "Menú principal" if es else "Main Menu"

	# Menú de pausa.
	var pausa = $Pause/CenterContainer/VBoxContainer
	pausa.get_node("Message").text = "Pausa" if es else "Pause"
	pausa.get_node("Continuar").text = "Continuar" if es else "Resume"
	pausa.get_node("MainMenuButton").text = "Volver al menú principal" if es else "Back to Main Menu"
	pausa.get_node("Sonido").text = "Sonido" if es else "Sound"
	var controles_pausa = pausa.get_node_or_null("Controles")
	if controles_pausa is Button:
		controles_pausa.text = "Controles" if es else "Controls"
	# Selector de niveles.
	var selector = $SelectorNiveles/CenterContainer/VBoxContainer
	selector.get_node("Title").text = "Selector de niveles" if es else "Level Select"
	selector.get_node("BackButton").text = "Volver" if es else "Back"

	# Confirmación de nueva partida.
	var confirmacion = $Confirmacion/CenterContainer/VBoxContainer
	confirmacion.get_node("Message").text = (
		"¿Está seguro de que desea iniciar una nueva partida? Los datos actuales se borrarán."
		if es
		else
		"Are you sure you want to start a new game? Current data will be deleted."
	)
	confirmacion.get_node("YesButton").text = "Sí" if es else "Yes"
	confirmacion.get_node("NoButton").text = "No"

	# Actualizar también los controles
	if is_instance_valid(pantalla_controles) and pantalla_controles.has_method("actualizar_idioma"):
		pantalla_controles.call("actualizar_idioma")





# =========================================================
# ESTADO DE LOS BOTONES
# =========================================================

func actualizar_estado_botones() -> void:
	var hay_partida = Save.existe_partida()

	var boton_continuar = (
		$MainMenu/MarginContainer/CenterContainer/VBoxContainer/ContinueButton
	)

	var boton_selector = (
		$MainMenu/MarginContainer/CenterContainer/VBoxContainer/SelectorNiveles
	)

	# Continuar solo funciona si hay una partida activa.
	boton_continuar.disabled = not hay_partida

	# El selector se habilita si hay al menos un nivel completado.
	boton_selector.disabled = Settings.obtener_ids_niveles_completados().is_empty()

# =========================================================
# NUEVA PARTIDA
# =========================================================

func _on_start_button_pressed() -> void:

	if Save.existe_partida():

		$Confirmacion.show()

		$MainMenu.hide()

		$Confirmacion/CenterContainer/VBoxContainer/YesButton.grab_focus()

	else:

		Save.iniciar_nueva_partida()

		$MainMenu.hide()

		start_game.emit()


# =========================================================
# CONFIRMAR NUEVA PARTIDA
# =========================================================

func _on_yes_button_pressed() -> void:

	Save.iniciar_nueva_partida()

	$Confirmacion.hide()

	$MainMenu.hide()

	start_game.emit()


# =========================================================
# CANCELAR NUEVA PARTIDA
# =========================================================

func _on_no_button_pressed() -> void:

	$Confirmacion.hide()

	$MainMenu.show()

	$MainMenu/MarginContainer/CenterContainer/VBoxContainer/StartButton.grab_focus()


# =========================================================
# IDIOMA
# =========================================================

func _on_opciones_button_pressed() -> void:
	show_opciones()


func _on_opciones_back_button_pressed() -> void:
	show_main_menu()


func _on_language_button_pressed() -> void:
	show_language_menu()








# =========================================================
# CERRAR JUEGO
# =========================================================

func _on_quit_game_button_pressed() -> void:

	get_tree().quit()


# =========================================================
# CONTINUAR PARTIDA
# =========================================================

func _on_continuar_partida_pressed() -> void:

	if not Save.existe_partida():
		actualizar_estado_botones()
		return

	if not Save.cargar_partida():
		return

	if Save.partidaFinalizada:
		actualizar_estado_botones()
		return

	if Settings.nivelActual == "":
		actualizar_estado_botones()
		return

	$MainMenu.hide()

	continue_game.emit()


# =========================================================
# SELECTOR DE NIVELES
# =========================================================

func _on_selector_niveles_pressed() -> void:
	# Cargar los datos guardados aunque la partida haya terminado.
	if not Save.cargar_partida():
		actualizar_estado_botones()
		return

	# No hay niveles disponibles si nunca se completó ninguno.
	if Settings.obtener_ids_niveles_completados().is_empty():
		actualizar_estado_botones()
		return

	show_selector_niveles()

# =========================================================
# ACTUALIZAR SELECTOR DE NIVELES
# =========================================================


func actualizar_selector_niveles() -> void:
	var vbox = $SelectorNiveles/CenterContainer/VBoxContainer
	var titulo: Control = vbox.get_node("Title")
	var boton_volver: Button = vbox.get_node("BackButton")

	# Eliminar los botones dinámicos anteriores.
	for hijo in vbox.get_children():
		if hijo is Button and hijo != boton_volver and hijo != titulo:
			vbox.remove_child(hijo)
			hijo.queue_free.call_deferred()

	vbox.move_child(titulo, 0)

	# Crear un botón por cada nivel completado.
	for nivel in Settings.registro_niveles:
		if not bool(nivel.get("completado", false)):
			continue

		var id_nivel: int = int(nivel.get("id", 0))
		var ruta_nivel: String = str(nivel.get("ruta", ""))

		if id_nivel <= 0:
			push_warning("Hay un nivel con un ID inválido en Settings.")
			continue

		if ruta_nivel.is_empty():
			push_warning(
				"El nivel " + str(id_nivel)
				+ " no tiene una ruta configurada en Settings."
			)
			continue

		var boton := Button.new()
		boton.name = "Nivel_" + str(id_nivel)
		boton.text = Settings.obtener_nombre_nivel(id_nivel)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		boton.pressed.connect(
			_on_nivel_seleccionado.bind(ruta_nivel)
		)

		vbox.add_child(boton)
		vbox.move_child(boton, boton_volver.get_index())

	vbox.move_child(boton_volver, vbox.get_child_count() - 1)

	await get_tree().process_frame

	for hijo in vbox.get_children():
		if hijo is Button and hijo != boton_volver and not hijo.disabled:
			hijo.grab_focus()
			return

	boton_volver.grab_focus()



func obtener_nombre_nivel(ruta_nivel: String) -> String:
	var nivel: Dictionary = Settings.obtener_nivel_por_ruta(ruta_nivel)

	if nivel.is_empty():
		return ruta_nivel.get_file().get_basename()

	return Settings.obtener_nombre_nivel(int(nivel["id"]))
# =========================================================
# NIVEL SELECCIONADO
# =========================================================


func _on_nivel_seleccionado(ruta_nivel: String) -> void:
	var escena := load(ruta_nivel) as PackedScene

	if escena == null:
		push_error("No se pudo cargar el nivel: " + ruta_nivel)
		return

	Settings.nivelActual = ruta_nivel
	Save.partidaFinalizada = false
	Save.guardar_partida()

	$SelectorNiveles.hide()

	var main = Settings.getMain()
	if main == null:
		push_error("No se encontró Main para cargar el nivel")
		return

	main.load_level(escena)

# =========================================================
# VOLVER DESDE SELECTOR
# =========================================================

func _on_selector_niveles_back_pressed() -> void:

	show_main_menu()


# =========================================================
# PANTALLA DE SONIDO
# =========================================================

# =========================================================
# PANTALLA DE SONIDO
# =========================================================

func _abrir_sonido(origen: String) -> void:
	origen_sonido = origen

	$MainMenu.hide()
	$GameOver.hide()
	$LanguageMenu.hide()
	$Opciones.hide()
	$Pause.hide()
	$SelectorNiveles.hide()
	$Confirmacion.hide()
	$Controles.hide()

	$Sonido.show()
	$Sonido/CenterContainer/VBoxContainer/SonidoSlider.grab_focus()


func _on_sonido_button_pressed() -> void:
	_abrir_sonido("opciones")


func _on_pause_sonido_pressed() -> void:
	_abrir_sonido("pausa")


func _on_sonido_volver() -> void:
	$Sonido.hide()

	if origen_sonido == "pausa":
		$Pause.show()
		$Pause/CenterContainer/VBoxContainer/Sonido.grab_focus()
	else:
		show_opciones()
func _on_spanish_button_pressed() -> void:
	Settings.language = "es"

	if configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.IDIOMA:
		Save.idioma_configurado = true
	else:
		Save.guardar_idioma()
	update_language()
	if configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.IDIOMA:
		_continuar_asistente_configuracion()
	else:
		show_opciones()

func _on_english_button_pressed() -> void:
	Settings.language = "en"

	if configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.IDIOMA:
		Save.idioma_configurado = true
	else:
		Save.guardar_idioma()

	update_language()

	if configuracion_inicial_activa and paso_configuracion_inicial == PasoConfiguracionInicial.IDIOMA:
		_continuar_asistente_configuracion()
	else:
		show_opciones()

# =========================================================
# VOLVER DESDE IDIOMA
# =========================================================

func _on_back_button_pressed() -> void:
	if configuracion_inicial_activa:
		return
	show_opciones()


# =========================================================
# GAME OVER: REINTENTAR
# =========================================================

func _on_retry_button_pressed() -> void:

	$GameOver.hide()

	retry_game.emit()


# =========================================================
# GAME OVER: MENÚ PRINCIPAL
# =========================================================

func _on_main_menu_button_pressed() -> void:

	main_menu.emit()

	Settings.checkpoint = 0


# =========================================================
# PAUSA: CONTINUAR
# =========================================================

func _on_continuar_button_pressed() -> void:

	get_tree().paused = false

	Settings.sePuedePausar = true

	$Pause.hide()


# =========================================================
# PAUSA: MENÚ PRINCIPAL
# =========================================================

func _on_main_menu_button2_pressed() -> void:

	get_tree().paused = false

	$Pause.hide()

	main_menu.emit()

	Settings.checkpoint = 0


func _on_creditos_pressed() -> void:

	print("HUD: mostrando créditos")

	$MainMenu.hide()

	mostrar_creditos.emit()
