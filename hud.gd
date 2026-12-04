extends CanvasLayer
# Barra de vida de Velam. Al recibir daño: la barra roja baja al instante,
# queda un "rastro" claro que se vacía un momento después (como en Expedition 33),
# la barra destella, el HUD tiembla y el número salta. Con poca vida late en rojo.

@export var color_vida := Color(0.72, 0.11, 0.14)
@export var color_rastro := Color(1.0, 0.86, 0.55)
@export var color_cura := Color(0.58, 0.85, 0.42)
@export var espera_rastro := 0.45     # segundos que el rastro se queda quieto
@export var vida_baja := 0.3          # fracción de vida a partir de la que late

@export_group("Tarjeta de Velam (igual que en combate)")
@export var usar_tarjeta := true      # false = vuelve a la barra vieja
@export var tex_tarjeta: Texture2D = preload("res://ui_combate/tarjeta_3.png")
@export var ancho_tarjeta := 300.0
@export var pos_tarjeta := Vector2(18, 10)
@export var color_vida_tarjeta := Color("#C8304A")
@export var color_tinta := Color("#6CC6FF")
@export var tinta_mostrada := 1       # la Tinta con la que empieza cada combate
# Huecos de la imagen (en fracción de la tarjeta), los mismos que usa hud_combate.gd.
@export var hueco_vida := Rect2(0.13, 0.722, 0.69, 0.058)
@export var hueco_numeros := Rect2(0.46, 0.585, 0.45, 0.137)
@export var hueco_tinta := Rect2(0.19, 0.792, 0.65, 0.068)
@export var hueco_rombo := Rect2(0.13, 0.835, 0.095, 0.1)
@export var tapas: Array[Rect2] = []   # lo pintado ya se borró en la imagen

@onready var texto = $Texto
@onready var barra_vida: ProgressBar = get_node_or_null("BarraVida")

var salud: Node = null
var vida_max := 1
var vida_antes := -1
var rastro: ProgressBar = null
var estilo_fill: StyleBoxFlat = null
var tw_rastro: Tween = null
var tw_latido: Tween = null
var pos_original := {}
var tarjeta: TextureRect = null


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pj = get_tree().get_first_node_in_group("jugador")
	if pj == null:
		return
	salud = pj.get_node_or_null("Salud")
	if salud == null:
		return
	vida_max = maxi(salud.vida, 1)
	if usar_tarjeta and tex_tarjeta != null and barra_vida != null:
		_armar_tarjeta()
	if barra_vida != null:
		_preparar_barra()
	if tarjeta != null:
		pos_original[tarjeta] = tarjeta.position
	salud.cambio.connect(mostrar)
	mostrar(salud.vida)


func _preparar_barra():
	barra_vida.max_value = vida_max
	barra_vida.value = salud.vida
	# Rastro: otra barra igual, detrás de la roja.
	rastro = barra_vida.duplicate() as ProgressBar
	rastro.name = "RastroVida"
	var fill_r := StyleBoxFlat.new()
	fill_r.bg_color = color_rastro
	if tarjeta != null:
		fill_r.skew = Vector2(0.2, 0)
	rastro.add_theme_stylebox_override("fill", fill_r)
	add_child(rastro)
	move_child(rastro, barra_vida.get_index())
	# La roja va encima con fondo transparente para que se vea el rastro.
	barra_vida.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var f = barra_vida.get_theme_stylebox("fill")
	estilo_fill = (f.duplicate() as StyleBoxFlat) if f is StyleBoxFlat else StyleBoxFlat.new()
	estilo_fill.bg_color = color_vida
	barra_vida.add_theme_stylebox_override("fill", estilo_fill)
	for n in [barra_vida, rastro, texto]:
		pos_original[n] = n.position
	texto.pivot_offset = texto.size / 2.0


func mostrar(vida):
	vida_max = maxi(vida_max, vida)
	if salud != null and "vida_inicial" in salud and salud.vida_inicial > 0:
		vida_max = maxi(salud.vida_inicial, vida)
	texto.text = ("%d/%d" if tarjeta != null else "Vida: %d / %d") % [vida, vida_max]
	print("HUD -> ", texto.text)
	if barra_vida == null:
		vida_antes = vida
		return
	barra_vida.max_value = vida_max
	rastro.max_value = vida_max
	var primera := vida_antes < 0
	var bajo: bool = not primera and vida < vida_antes
	var subio: bool = not primera and vida > vida_antes
	vida_antes = vida

	if tw_rastro != null:
		tw_rastro.kill()
	if primera:
		barra_vida.value = vida
		rastro.value = vida
	elif bajo:
		# La roja cae ya; el rastro espera y luego la alcanza.
		var tw := _tween()
		tw.tween_property(barra_vida, "value", float(vida), 0.08)
		tw_rastro = _tween()
		tw_rastro.tween_interval(espera_rastro)
		tw_rastro.tween_property(rastro, "value", float(vida), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_golpe_visual()
	elif subio:
		# Curación: el rastro (verde) sube primero y la roja lo sigue.
		(rastro.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color_cura
		rastro.value = vida
		tw_rastro = _tween()
		tw_rastro.tween_property(barra_vida, "value", float(vida), 0.5).set_trans(Tween.TRANS_SINE)
		tw_rastro.tween_callback(func(): (rastro.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color_rastro)
	_latido(float(vida) / vida_max <= vida_baja and vida > 0)


func _golpe_visual():
	# Destello blanco de la barra
	estilo_fill.bg_color = Color.WHITE
	var tw := _tween()
	tw.tween_property(estilo_fill, "bg_color", color_vida, 0.25)
	# Temblor
	var sacudir := _tween()
	for i in 7:
		var d := Vector2(randf_range(-6, 6), randf_range(-4, 4)) * (1.0 - i / 6.0)
		var primero := true
		for n in pos_original:
			if primero:
				sacudir.tween_property(n, "position", pos_original[n] + d, 0.03)
			else:
				sacudir.parallel().tween_property(n, "position", pos_original[n] + d, 0.03)
			primero = false
	# El número salta
	texto.scale = Vector2.ONE * 1.35
	_tween().tween_property(texto, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _latido(activo: bool):
	if activo and tw_latido == null:
		tw_latido = _tween().set_loops()
		tw_latido.tween_property(barra_vida, "modulate", Color(1.6, 0.7, 0.7), 0.4)
		tw_latido.tween_property(barra_vida, "modulate", Color.WHITE, 0.4)
	elif not activo and tw_latido != null:
		tw_latido.kill()
		tw_latido = null
		barra_vida.modulate = Color.WHITE


func _tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale()


# Tarjeta de Velam arriba a la izquierda, igual a la del combate. La barra y el
# texto de siempre se acomodan en sus huecos, así el rastro, el destello y el
# temblor siguen funcionando igual. La imagen vieja solo se esconde.
func _armar_tarjeta():
	var vieja := get_node_or_null("TextureRect")
	if vieja != null:
		vieja.visible = false
	tarjeta = TextureRect.new()
	tarjeta.name = "TarjetaVelam"
	tarjeta.texture = tex_tarjeta
	tarjeta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tarjeta.stretch_mode = TextureRect.STRETCH_SCALE
	tarjeta.size = Vector2(ancho_tarjeta, ancho_tarjeta * tex_tarjeta.get_height() / float(tex_tarjeta.get_width()))
	tarjeta.position = pos_tarjeta
	tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tarjeta)
	move_child(tarjeta, 0)
	var t := tarjeta.size
	for r in tapas:
		tarjeta.add_child(_tapa(Rect2(t * r.position, t * r.size)))
	var zona_num := Rect2(t * hueco_numeros.position, t * hueco_numeros.size)
	# Tinta: segmentos y rombo como en el combate.
	var zona := Rect2(t * hueco_tinta.position, t * hueco_tinta.size)
	tarjeta.add_child(_tapa(zona.grow(2.0)))
	var paso := zona.size.x / 6.0
	for k in 6:
		var seg := Panel.new()
		var sb := StyleBoxFlat.new()
		var lleno := k < tinta_mostrada
		sb.bg_color = color_tinta if lleno else Color(0.06, 0.1, 0.22, 0.9)
		sb.border_color = color_tinta.lightened(0.6) if lleno else Color(color_tinta, 0.45)
		sb.set_border_width_all(1)
		sb.skew = Vector2(0.25, 0)
		seg.add_theme_stylebox_override("panel", sb)
		seg.position = zona.position + Vector2(k * paso + 2, 1)
		seg.size = Vector2(paso - 5, zona.size.y - 2)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tarjeta.add_child(seg)
	var zona_rombo := Rect2(t * hueco_rombo.position, t * hueco_rombo.size)
	tarjeta.add_child(_tapa(zona_rombo, Color("#1C4FB8")))
	var num := Label.new()
	num.text = str(tinta_mostrada)
	var ls := LabelSettings.new()
	ls.font = texto.label_settings.font if texto.label_settings else null
	ls.font_size = int(zona_rombo.size.y * 0.85)
	ls.outline_size = 4
	ls.outline_color = Color("#120920")
	num.label_settings = ls
	num.position = zona_rombo.position
	num.size = zona_rombo.size
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tarjeta.add_child(num)
	# La barra de siempre, en el hueco de la vida y con el estilo del combate.
	barra_vida.custom_minimum_size = Vector2.ZERO
	barra_vida.position = pos_tarjeta + t * hueco_vida.position
	barra_vida.size = t * hueco_vida.size
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.55)
	fondo.skew = Vector2(0.2, 0)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = color_vida_tarjeta
	relleno.border_width_top = 2
	relleno.border_color = color_vida_tarjeta.lightened(0.35)
	relleno.skew = Vector2(0.2, 0)
	barra_vida.add_theme_stylebox_override("background", fondo)
	barra_vida.add_theme_stylebox_override("fill", relleno)
	color_vida = color_vida_tarjeta
	# El número grande "100/100" en el hueco de los números.
	texto.modulate = Color.WHITE
	var lt := (texto.label_settings.duplicate() as LabelSettings) if texto.label_settings else LabelSettings.new()
	lt.font_size = int(zona_num.size.y * 0.9)
	lt.font_color = Color("#F2E8D5")
	lt.outline_size = 6
	lt.outline_color = Color("#7A1023")
	texto.label_settings = lt
	texto.position = pos_tarjeta + zona_num.position
	texto.size = zona_num.size
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _tapa(r: Rect2, color := Color(0.04, 0.03, 0.05, 1.0)) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
