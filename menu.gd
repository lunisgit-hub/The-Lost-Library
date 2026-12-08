extends Control

@export var primera_zona := "res://piso_a.tscn"

func _ready():
	get_tree().root.set_meta("sobrevivientes", {})
	$Botones/Jugar.pressed.connect(_jugar)
	$Botones/Salir.pressed.connect(get_tree().quit)
	$Botones/Jugar.grab_focus()

func _jugar():
	Transicion.cambiar(primera_zona)
