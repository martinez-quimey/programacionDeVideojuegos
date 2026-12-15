
extends Node


var modo_pruebas: bool = false

signal criatura_desbloqueada(categoria: String, id: int)


func progresar(id: int, categoria: String) -> void:
	if not CriaturasDB.CRIATURAS.has(categoria):
		push_error("Categoría inexistente: " + categoria)
		return

	var criatura := obtener_criatura(id, categoria)

	if criatura.is_empty():
		push_error("No existe la criatura " + str(id) + " en " + categoria)
		return

	var necesarias: int = criatura["derrotas_necesarias"]

	if necesarias <= 0:
		return

	if esta_desbloqueada(id, categoria):
		return

	if not Save.progreso_criaturas.has(categoria):
		Save.progreso_criaturas[categoria] = {}

	var clave_id := str(id)
	var anteriores: int = Save.progreso_criaturas[categoria].get(clave_id, 0)
	var nuevas: int = anteriores + 1

	Save.progreso_criaturas[categoria][clave_id] = nuevas

	var nombre: String = criatura.get("nombre_es", "Desconocida")

	print("========================================")
	print("CRIATURA DERROTADA: ", nombre)
	print("Categoría: ", categoria)
	print("Derrotas acumuladas: ", nuevas, " / ", necesarias)

	if nuevas >= necesarias:
		print("¡CRIATURA DESBLOQUEADA!")

		print("ENCICLOPEDIA: antes de emitir | ", Time.get_ticks_msec())
		criatura_desbloqueada.emit(categoria, id)
		print("ENCICLOPEDIA: después de emitir | ", Time.get_ticks_msec())

		# Dar tiempo a que la notificación empiece a mostrarse.
		await get_tree().create_timer(0.3, true).timeout

	print("========================================")

	var inicio_guardado := Time.get_ticks_msec()

	Save.guardar_partida()

	print(
		"ENCICLOPEDIA: guardado completado en ",
		Time.get_ticks_msec() - inicio_guardado,
		" ms"
	)


func obtener_derrotas(id: int, categoria: String) -> int:
	if not Save.progreso_criaturas.has(categoria):
		return 0

	return Save.progreso_criaturas[categoria].get(str(id), 0)


func esta_desbloqueada(id: int, categoria: String) -> bool:
	# En modo pruebas, todas aparecen desbloqueadas.
	if modo_pruebas:
		return true

	var criatura := obtener_criatura(id, categoria)

	if criatura.is_empty():
		return false

	return obtener_derrotas(id, categoria) >= criatura["derrotas_necesarias"]


func obtener_criatura(id: int, categoria: String) -> Dictionary:
	if not CriaturasDB.CRIATURAS.has(categoria):
		return {}

	for criatura in CriaturasDB.CRIATURAS[categoria]:
		if criatura["id"] == id:
			return criatura

	return {}


func categoria_tiene_desbloqueadas(categoria: String) -> bool:
	if not CriaturasDB.CRIATURAS.has(categoria):
		return false

	# En modo pruebas, todas las categorías tienen criaturas desbloqueadas.
	if modo_pruebas:
		return not CriaturasDB.CRIATURAS[categoria].is_empty()

	for criatura in CriaturasDB.CRIATURAS[categoria]:
		if esta_desbloqueada(criatura["id"], categoria):
			return true

	return false


func obtener_sprite(id: int, categoria: String) -> Texture2D:
	var criatura: Dictionary = obtener_criatura(id, categoria)

	if criatura.is_empty():
		push_error("No se encontró la criatura: " + str(id))
		return null

	var ruta: String = criatura.get("sprite", "")

	if ruta.is_empty():
		push_error("La criatura no tiene una ruta de spritesheet.")
		return null

	var divisiones: Vector2i = criatura.get("divisiones", Vector2i.ZERO)
	var fila: int = criatura.get("fila", -1)
	var columna: int = criatura.get("columna", -1)

	if divisiones.x <= 0 or divisiones.y <= 0:
		push_error("Divisiones inválidas: " + str(divisiones))
		return null

	if fila < 0 or fila >= divisiones.y:
		push_error("Fila inválida: " + str(fila))
		return null

	if columna < 0 or columna >= divisiones.x:
		push_error("Columna inválida: " + str(columna))
		return null

	var hoja: Texture2D = load(ruta)

	if hoja == null:
		push_error("No se pudo cargar: " + ruta)
		return null

	# Convertir el spritesheet en una imagen editable.
	var imagen: Image = hoja.get_image()

	if imagen == null or imagen.is_empty():
		push_error("No se pudo obtener la imagen: " + ruta)
		return null

	var tamano: Vector2i = imagen.get_size()

	# Calcular las dimensiones de cada fotograma.
	if tamano.x % divisiones.x != 0 or tamano.y % divisiones.y != 0:
		push_error("Las dimensiones del spritesheet no coinciden con sus divisiones.")
		return null

	var ancho: int = tamano.x / divisiones.x
	var alto: int = tamano.y / divisiones.y

	# Calcular la región del fotograma seleccionado.
	var region: Rect2i = Rect2i(
		columna * ancho,
		fila * alto,
		ancho,
		alto
	)

	# Extraer únicamente ese fotograma.
	var recorte: Image = imagen.get_region(region)

	# Crear una textura nueva a partir del recorte.
	var textura: ImageTexture = ImageTexture.create_from_image(recorte)

	return textura
