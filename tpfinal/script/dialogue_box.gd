
class_name DialogueBox
extends CanvasLayer


@onready var panel: Panel = $MarginContainer/Panel
@onready var portrait_container: Control = $MarginContainer/Panel/Portrait
@onready var portrait: TextureRect = $MarginContainer/Panel/Portrait/marcointerior/marcointerior/Portrait
@onready var name_label: Label = $MarginContainer/Panel/TextContainer/Name
@onready var text_label: RichTextLabel = $MarginContainer/Panel/TextContainer/Text
@onready var audio_dialogo: AudioStreamPlayer = $AudioStreamPlayer

@onready var flecha: Label = $MarginContainer/Panel/TextContainer/Flecha


var tiempo_parpadeo: float = 0.0


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	panel.visible = false
	portrait_container.visible = false
	flecha.visible = false


func _process(delta: float) -> void:

	if flecha.visible:

		tiempo_parpadeo += delta

		flecha.modulate.a = 0.3 + 0.7 * abs(sin(tiempo_parpadeo * 3.0))


func show_line(line: DialogueLine, es_automatico: bool = false) -> void:

	Settings.sePuedePausar = false
	panel.visible = true

	name_label.text = line.speaker
	text_label.text = line.text

	portrait.texture = line.portrait
	portrait_container.visible = line.portrait != null

	# Mostrar la flecha solamente si el diálogo no es automático.
	flecha.visible = not es_automatico

	tiempo_parpadeo = 0.0
	flecha.modulate.a = 1.0

	# Detener el audio de la línea anterior.
	audio_dialogo.stop()
	audio_dialogo.stream = line.audio

	if line.audio != null:
		audio_dialogo.play()


func hide_dialogue() -> void:

	Settings.sePuedePausar = true
	panel.visible = false
	flecha.visible = false

	audio_dialogo.stop()
