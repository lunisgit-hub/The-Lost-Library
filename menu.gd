extends Control

@export var primera_zona := "res://zona_a.tscn"   # recorrido: Zona A -> Zona B -> pisos A, B, C -> jefe -> final

func _ready():
	get_tree().root.set_meta("sobrevivientes", {})
	$Botones/Jugar.pressed.connect(_jugar)
	$Botones/Salir.pressed.connect(get_tree().quit)
	$Botones/Jugar.grab_focus()

func _jugar():
	Transicion.cambiar(primera_zona)
