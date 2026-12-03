extends Area3D

var gen
var sala
var usado := false
var dentro: Node3D = null
var avisando := false


func _ready() -> void:
	body_entered.connect(_entra)
	body_exited.connect(_sale)


func _entra(b: Node3D) -> void:
	if b.is_in_group("jugador"):
		dentro = b
		_intentar()


func _sale(b: Node3D) -> void:
	if b == dentro:
		dentro = null


func _intentar() -> void:
	if usado or dentro == null:
		return
	usado = true
	var vivos: int = gen.enemigos_vivos()
	var D = load("res://disparador.gd")
	D.anotar_sobrevivientes(get_tree(), vivos)
	await sala.entrar(dentro)


func _avisar(vivos: int) -> void:
	avisando = true
	var capa := CanvasLayer.new()
	capa.layer = 50
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)
	var l := Label.new()
	l.text = "La escalera no responde… aún queda 1 enemigo en este piso" if vivos == 1 else "La escalera no responde… aún quedan %d enemigos en este piso" % vivos
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.position.y -= 110
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color(0.91, 0.863, 0.753))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 3)
	var fuente := load("res://assets/CormorantGaramond-MediumItalic.woff2") as Font
	if fuente:
		l.add_theme_font_override("font", fuente)
	l.modulate.a = 0.0
	capa.add_child(l)
	var tw := capa.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.3)
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): avisando = false)
	tw.tween_callback(capa.queue_free)
