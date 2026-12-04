class_name HudCombate
extends CanvasLayer

signal accion_elegida(id: String)
signal dilema_elegido(op: String)

@export_group("Tipografía y Texturas Personalizadas")
@export var tex_barra_enemigo_fondo: Texture2D
@export var tex_barra_enemigo_relleno: Texture2D
@export var alto_barra_enemigo := 20.0
@export var fuente_combate: Font
@export var tex_boton_normal: Texture2D
@export var tex_boton_hover: Texture2D
@export var ocultar_barra_velam_abajo := true

@export_group("Posición de la Tinta")
@export var tinta_arriba := true                 # true = arriba a la izquierda, false = abajo como antes
@export var tinta_pos := Vector2(62, 122.5)       # desde la esquina superior izquierda (justo debajo de las barras de Velam)

@export_group("Menú de acciones (abanico estilo E33)")
@export var tam_pincelada := Vector2(270, 34)      # cada trazo del menú
@export var tam_letra_pincelada := 15
@export var paso_abanico := Vector2(16, 44)        # cuánto baja y se corre cada trazo
@export var giro_abanico := Vector2(4.0, 5.0)      # giro del primero y cuánto suma cada uno (grados)
@export var usar_trazo_e33 := true                  # trazo de pincel de E33: azul normal, negro al pasar el mouse
## Menú con la imagen oficial de los cuatro trazos (ui_combate/menu_abanico.png).
## Con más de 4 opciones vuelve a los trazos sueltos.
@export var usar_menu_abanico := true
@export var tex_menu_abanico: Texture2D = preload("res://ui_combate/menu_abanico.png")
@export var ancho_menu_abanico := 380.0
@export var desplazamiento_menu_abanico := Vector2(0, -70)
## Por trazo (en fracción de la imagen): x,y = inicio del eje del texto,
## z = ángulo en grados, w = x del círculo del ícono.
@export var ejes_abanico: Array[Vector4] = [
	Vector4(0.0733, 0.1468, -1.4, 0.092),
	Vector4(0.1275, 0.3065, 6.5, 0.158),
	Vector4(0.0948, 0.4811, 16.0, 0.133),
	Vector4(0.1525, 0.6732, 21.2, 0.183),
]
@export var tex_trazo_normal: Texture2D = preload("res://ui_combate/trazo_azul.png")
@export var tex_trazo_hover: Texture2D = preload("res://ui_combate/trazo_negro.png")
@export var usar_textura_pincel := true             # si no se usa el de E33: true = tex_boton_normal del equipo; false = trazo por código
@export var tinte_trazo := Color(0.32, 0.22, 0.45)  # solo para el trazo por código
@export var tinte_trazo_hover := Color(0.62, 0.45, 0.85)

@export_group("Tarjetas de personaje (E33)")
@export var usar_tarjetas := true                 # Velam y los enemigos normales usan tarjeta; el jefe, su barra con retrato
@export var ocultar_hud_vida_en_combate := true   # esconde el HUD de vida de arriba durante la pelea (no hay dos barras)
@export var tex_tarjeta_velam: Texture2D = preload("res://ui_combate/tarjeta_3.png")
@export var tex_tarjeta_enemigo_1: Texture2D = preload("res://ui_combate/tarjeta_1.png")
@export var tex_tarjeta_enemigo_2: Texture2D = preload("res://ui_combate/tarjeta_2.png")
## Tarjeta del jefe (El Último Bibliotecario). Sin ella el jefe usa la barra con la rosa.
@export var tex_tarjeta_jefe: Texture2D = preload("res://ui_combate/tarjeta_jefe.png")
@export var ancho_tarjeta_velam := 300.0
@export var ancho_tarjeta_enemigo := 250.0
@export var c_vida_e33 := Color("#C8304A")
# Zonas dentro de cada tarjeta, en fracciones (x, y, ancho, alto). Las "tapas"
# son parches de tinta que cubren lo que viene pintado en la imagen.
@export var velam_vida := Rect2(0.13, 0.722, 0.69, 0.058)
@export var velam_numeros := Rect2(0.46, 0.585, 0.45, 0.137)
@export var velam_tinta := Rect2(0.19, 0.792, 0.65, 0.068)
@export var velam_rombo := Rect2(0.13, 0.835, 0.095, 0.1)
@export var velam_tapas: Array[Rect2] = []   # lo pintado ya se borró en la imagen
@export var enemigo1_vida := Rect2(0.1, 0.685, 0.63, 0.058)
@export var enemigo1_numeros := Rect2(0.62, 0.612, 0.22, 0.115)
@export var enemigo1_tapas: Array[Rect2] = []   # lo pintado ya se borró en la imagen
@export var enemigo2_vida := Rect2(0.15, 0.713, 0.6, 0.062)
@export var enemigo2_numeros := Rect2(0.64, 0.598, 0.27, 0.132)
@export var enemigo2_tapas: Array[Rect2] = []   # lo pintado ya se borró en la imagen

@export_group("Diseño Dilema (Leer / Quemar)")
@export var usar_tex_panel_dilema := false
@export var tex_panel_dilema: Texture2D
@export var quitar_fondo_negro_dilema := false
@export var tex_boton_leer: Texture2D
@export var tex_boton_quemar: Texture2D
@export var tam_panel_dilema := Vector2(720, 230)
@export var tam_boton_dilema := Vector2(310, 56)

@export_group("Paleta de Colores")
@export var c_noche := Color("#0D1120")
@export var c_corrupcion := Color("#3B1754")
@export var c_magia := Color("#AF98C7")
@export var c_oro := Color("#D4A359")
@export var c_sabiduria := Color("#93B95A")
@export var c_papel := Color("#80602E")
@export var c_texto := Color("#F2E8D5")
@export var c_error := Color("#C83E6B")
@export var c_tinta := Color("#6CC6FF")      # color de los segmentos de Tinta (azul tipo Expedition 33)
@export var tex_divisor: Texture2D = preload("res://ui_trivia/divisor.png")
@export var tex_sello: Texture2D = preload("res://ui_trivia/sello.png")

var raiz: Control
var lbl_enemigo: Label
var lbl_descripcion_enemigo: Label
var lbl_hp_enemigo: Label
var lbl_estados: Label
var barra_enemigo: ProgressBar
var barra_velam: ProgressBar
var tarjeta_velam := {}           # {raiz, barra, numero}
var tarjetas_enemigo: Array = []  # tarjeta 1 y 2
var tarjeta_jefe := {}
var tarjeta_activa := {}          # la del enemigo de esta pelea (vacía con el jefe)
var lbl_rombo: Label              # Tinta en el rombo de la tarjeta de Velam
var hud_vida_oculto: Node
var lbl_vida: Label
var fila_velam_info: HBoxContainer
var puntos_tinta: Array[Panel] = []
var lbl_tinta_num: Label
var menu: Control
var lbl_mensaje: Label
var anillo: AnilloParry
var dilema: Control
var lbl_dilema_titulo: Label
var lbl_lore: Label
var lbl_quemar: Label
var opciones_menu: Array = []
var esperando_dilema := false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	if fuente_combate == null:
		fuente_combate = _buscar_fuente_assets()
	_construir()
	visible = false


func _buscar_fuente_assets() -> Font:
	var dir := DirAccess.open("res://assets")
	if dir:
		dir.list_dir_begin()
		var f := dir.get_next()
		while f != "":
			if f.get_extension().to_lower() in ["ttf", "otf"]:
				var base := load("res://assets/" + f) as FontFile
				var fv := FontVariation.new()
				fv.base_font = base
				fv.variation_embolden = 0.45
				fv.spacing_glyph = 1
				return fv
			f = dir.get_next()
	return null


func abrir(nombre: String, descripcion: String = "", es_jefe := false, tarjeta := 1) -> void:
	lbl_enemigo.text = nombre.to_upper()
	tarjeta_activa = {}
	if usar_tarjetas and not tarjetas_enemigo.is_empty():
		for t in tarjetas_enemigo:
			t.raiz.visible = false
		if not tarjeta_jefe.is_empty():
			tarjeta_jefe.raiz.visible = false
		if es_jefe and not tarjeta_jefe.is_empty():
			tarjeta_activa = tarjeta_jefe
		elif not es_jefe:
			tarjeta_activa = tarjetas_enemigo[clampi(tarjeta - 1, 0, tarjetas_enemigo.size() - 1)]
		if not tarjeta_activa.is_empty():
			tarjeta_activa.raiz.visible = true
		barra_enemigo.visible = tarjeta_activa.is_empty()   # solo si el jefe no tiene tarjeta
	if ocultar_hud_vida_en_combate and get_tree().current_scene:
		var h := get_tree().current_scene.get_node_or_null("HUD")
		if h != null and h is CanvasLayer and h.visible:
			h.visible = false
			hud_vida_oculto = h
	if lbl_descripcion_enemigo != null:
		lbl_descripcion_enemigo.text = descripcion
		lbl_descripcion_enemigo.visible = descripcion != ""
	lbl_mensaje.text = ""
	dilema.visible = false
	anillo.visible = false
	visible = true
	raiz.modulate.a = 0.0
	create_tween().tween_property(raiz, "modulate:a", 1.0, 0.3)


func cerrar() -> void:
	if hud_vida_oculto != null and is_instance_valid(hud_vida_oculto):
		hud_vida_oculto.visible = true
		hud_vida_oculto = null
	var tw := create_tween()
	tw.tween_property(raiz, "modulate:a", 0.0, 0.3)
	await tw.finished
	visible = false


func actualizar(d: Dictionary) -> void:
	barra_enemigo.max_value = d.vida_e_max
	create_tween().tween_property(barra_enemigo, "value", float(d.vida_e), 0.25)
	if lbl_hp_enemigo != null:
		lbl_hp_enemigo.text = "%d / %d HP" % [d.vida_e, d.vida_e_max]
	barra_velam.max_value = d.vida_v_max
	create_tween().tween_property(barra_velam, "value", float(d.vida_v), 0.25)
	lbl_vida.text = "%d / %d" % [d.vida_v, d.vida_v_max]
	if not tarjeta_velam.is_empty():
		tarjeta_velam.barra.max_value = d.vida_v_max
		create_tween().tween_property(tarjeta_velam.barra, "value", float(d.vida_v), 0.25)
		tarjeta_velam.numero.text = "%d/%d" % [d.vida_v, d.vida_v_max]
	if not tarjeta_activa.is_empty():
		tarjeta_activa.barra.max_value = d.vida_e_max
		create_tween().tween_property(tarjeta_activa.barra, "value", float(d.vida_e), 0.25)
		tarjeta_activa.numero.text = str(d.vida_e)
	if lbl_rombo != null:
		lbl_rombo.text = str(d.tinta)
	lbl_estados.text = d.estados
	for i in puntos_tinta.size():
		puntos_tinta[i].visible = i < d.tinta_max
		var lleno: bool = i < d.tinta
		var sb := puntos_tinta[i].get_theme_stylebox("panel") as StyleBoxFlat
		sb.bg_color = c_tinta if lleno else Color(0.06, 0.1, 0.22, 0.9)
		sb.border_color = c_tinta.lightened(0.6) if lleno else Color(c_tinta, 0.45)
		sb.shadow_color = Color(c_tinta, 0.8) if lleno else Color(0, 0, 0, 0)   # resplandor solo si está lleno
		sb.shadow_size = 9 if lleno else 0
	if lbl_tinta_num != null:
		lbl_tinta_num.text = str(d.tinta)


func mostrar_menu(opciones: Array) -> void:
	opciones_menu = opciones
	for h in menu.get_children():
		h.queue_free()
	if usar_menu_abanico and tex_menu_abanico != null and opciones.size() <= ejes_abanico.size():
		_menu_con_imagen(opciones)
		return
	for i in opciones.size():
		var o: Dictionary = opciones[i]
		var btn := _pincelada(i, o)
		# Abanico estilo Expedition 33: cada trazo un poco más abajo, más a la
		# derecha y más girado que el anterior.
		var pos_base := Vector2(i * paso_abanico.x, i * paso_abanico.y)
		btn.rotation = deg_to_rad(giro_abanico.x + i * giro_abanico.y)
		btn.position = pos_base + Vector2(60, 0)
		btn.modulate.a = 0.0
		menu.add_child(btn)
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "position", pos_base, 0.22 + i * 0.04)
		tw.parallel().tween_property(btn, "modulate:a", 1.0, 0.18 + i * 0.04)
	menu.visible = true


func ocultar_menu() -> void:
	menu.visible = false


func mensaje(t: String, color := Color.WHITE) -> void:
	lbl_mensaje.text = t
	lbl_mensaje.modulate = c_texto if color == Color.WHITE else color
	lbl_mensaje.scale = Vector2.ONE * 1.15
	create_tween().tween_property(lbl_mensaje, "scale", Vector2.ONE, 0.25)


func parry(fase: String, f := 0.0) -> void:
	anillo.visible = fase != "fin"
	anillo.fase = fase
	anillo.f = f
	anillo.queue_redraw()


func mostrar_dilema(nombre: String, _lore: String, habilidad: String) -> void:
	lbl_dilema_titulo.text = "EL TOMO DE %s CAE A TUS PIES" % nombre.to_upper()
	lbl_quemar.text = "[Q]  QUEMAR · «%s»" % habilidad.to_upper()
	dilema.visible = true
	esperando_dilema = true
	dilema.modulate.a = 0.0
	create_tween().tween_property(dilema, "modulate:a", 1.0, 0.3)


func _elegir_dilema(op: String) -> void:
	if not esperando_dilema:
		return
	esperando_dilema = false
	dilema.visible = false
	dilema_elegido.emit(op)


func _elegir(i: int) -> void:
	if not menu.visible or i >= opciones_menu.size() or not opciones_menu[i].activo:
		return
	menu.visible = false
	accion_elegida.emit(opciones_menu[i].id)


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode
	if esperando_dilema:
		if k == KEY_E:
			_elegir_dilema("leer")
		elif k == KEY_Q:
			_elegir_dilema("quemar")
		return
	if menu.visible:
		for i in 6:
			if k == KEY_1 + i or k == KEY_KP_1 + i:
				get_viewport().set_input_as_handled()
				_elegir(i)
				return
		if k == KEY_ESCAPE or k == KEY_BACKSPACE:
			for i in opciones_menu.size():
				if opciones_menu[i].id == "volver":
					_elegir(i)


func _construir() -> void:
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	var velo := ColorRect.new()
	velo.color = Color(c_noche.darkened(0.6), 0.28)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(velo)

	var arriba := VBoxContainer.new()
	arriba.set_anchors_preset(Control.PRESET_CENTER_TOP)
	arriba.position = Vector2(-260, 14)
	arriba.size = Vector2(520, 125)
	arriba.alignment = BoxContainer.ALIGNMENT_CENTER
	arriba.add_theme_constant_override("separation", 3)
	raiz.add_child(arriba)

	lbl_enemigo = _label("", 28, c_oro)
	lbl_enemigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arriba.add_child(lbl_enemigo)

	lbl_descripcion_enemigo = _label("", 15, c_texto.darkened(0.15))
	lbl_descripcion_enemigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_descripcion_enemigo.visible = false
	arriba.add_child(lbl_descripcion_enemigo)

	barra_enemigo = _barra_jefe(Vector2(480, alto_barra_enemigo))
	arriba.add_child(barra_enemigo)

	lbl_hp_enemigo = _label("", 14, c_texto)
	lbl_hp_enemigo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_hp_enemigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hp_enemigo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barra_enemigo.add_child(lbl_hp_enemigo)

	lbl_estados = _label("", 15, c_magia)
	lbl_estados.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arriba.add_child(lbl_estados)


	var velam := VBoxContainer.new()
	velam.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	velam.position = Vector2(34, -135)
	velam.size = Vector2(340, 115)
	velam.add_theme_constant_override("separation", 10)
	raiz.add_child(velam)
	fila_velam_info = HBoxContainer.new()
	velam.add_child(fila_velam_info)
	var sello := TextureRect.new()
	sello.texture = tex_sello
	sello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sello.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sello.custom_minimum_size = Vector2(46, 46)
	fila_velam_info.add_child(sello)
	var nom := _label("VELAM", 22, c_texto)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_velam_info.add_child(nom)
	lbl_vida = _label("", 18, c_oro)
	fila_velam_info.add_child(lbl_vida)
	barra_velam = _barra(c_sabiduria, Vector2(330, 12))
	velam.add_child(barra_velam)

	if ocultar_barra_velam_abajo:
		fila_velam_info.visible = false
		barra_velam.visible = false

	var fila_tinta := HBoxContainer.new()
	fila_tinta.add_theme_constant_override("separation", 12)
	if tinta_arriba:
		raiz.add_child(fila_tinta)
		fila_tinta.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fila_tinta.position = tinta_pos
	else:
		velam.add_child(fila_tinta)
	fila_tinta.add_theme_constant_override("separation", 6)
	# Rombo con el número de Tinta (como el de los AP de Expedition 33)
	var rombo := Control.new()
	rombo.custom_minimum_size = Vector2(34, 34)
	fila_tinta.add_child(rombo)
	var rb := Panel.new()
	var sbr := StyleBoxFlat.new()
	sbr.bg_color = Color(0.06, 0.12, 0.26, 0.98)
	sbr.border_color = c_tinta.lightened(0.35)
	sbr.set_border_width_all(2)
	sbr.shadow_color = Color(c_tinta, 0.75)      # resplandor
	sbr.shadow_size = 9
	rb.add_theme_stylebox_override("panel", sbr)
	rb.size = Vector2(22, 22)
	rb.position = Vector2(6, 6)
	rb.pivot_offset = Vector2(11, 11)
	rb.rotation = PI / 4.0
	rombo.add_child(rb)
	lbl_tinta_num = _label("0", 16, c_texto)
	lbl_tinta_num.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_tinta_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tinta_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rombo.add_child(lbl_tinta_num)
	# Segmentos inclinados (uno por cada punto de Tinta máxima)
	for i in 6:
		var p := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = c_tinta
		sb.border_color = c_tinta.lightened(0.4)
		sb.set_border_width_all(1)
		sb.skew = Vector2(0.45, 0)
		p.add_theme_stylebox_override("panel", sb)
		p.custom_minimum_size = Vector2(26, 11)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila_tinta.add_child(p)
		puntos_tinta.append(p)

	if usar_tarjetas and tex_tarjeta_velam != null:
		# Tarjeta de Velam abajo a la derecha (como el grupo en E33). Su fila de
		# segmentos es la Tinta y el rombo dice cuánta tiene.
		tarjeta_velam = _crear_tarjeta(tex_tarjeta_velam, ancho_tarjeta_velam, velam_vida, velam_numeros, velam_tapas)
		var tv: Control = tarjeta_velam.raiz
		tv.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		tv.position = Vector2(-tv.size.x - 22, -tv.size.y - 8)
		raiz.add_child(tv)
		velam.visible = false                  # la fila vieja de Tinta pasa a la tarjeta
		fila_tinta.visible = false
		puntos_tinta.clear()
		var zona := Rect2(tv.size * velam_tinta.position, tv.size * velam_tinta.size)
		tv.add_child(_tapa(zona.grow(2.0)))
		var paso := zona.size.x / 6.0
		for k in 6:
			var seg := Panel.new()
			var sbs := StyleBoxFlat.new()
			sbs.bg_color = c_magia
			sbs.border_color = c_oro
			sbs.set_border_width_all(1)
			sbs.skew = Vector2(0.25, 0)
			seg.add_theme_stylebox_override("panel", sbs)
			seg.position = zona.position + Vector2(k * paso + 2, 1)
			seg.size = Vector2(paso - 5, zona.size.y - 2)
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tv.add_child(seg)
			puntos_tinta.append(seg)
		var zona_rombo := Rect2(tv.size * velam_rombo.position, tv.size * velam_rombo.size)
		tv.add_child(_tapa(zona_rombo, Color("#1C4FB8")))
		lbl_rombo = _label("1", int(zona_rombo.size.y * 0.85), c_texto)
		lbl_rombo.position = zona_rombo.position
		lbl_rombo.size = zona_rombo.size
		lbl_rombo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_rombo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tv.add_child(lbl_rombo)
		# Tarjetas de los enemigos normales (arriba a la izquierda).
		for datos in [[tex_tarjeta_enemigo_1, enemigo1_vida, enemigo1_numeros, enemigo1_tapas], [tex_tarjeta_enemigo_2, enemigo2_vida, enemigo2_numeros, enemigo2_tapas]]:
			if datos[0] == null:
				continue
			var te := _crear_tarjeta(datos[0], ancho_tarjeta_enemigo, datos[1], datos[2], datos[3])
			te.raiz.position = Vector2(18, 10)
			te.raiz.visible = false
			raiz.add_child(te.raiz)
			tarjetas_enemigo.append(te)
		if tex_tarjeta_jefe != null:
			tarjeta_jefe = _crear_tarjeta(tex_tarjeta_jefe, ancho_tarjeta_enemigo, enemigo1_vida, enemigo1_numeros, enemigo1_tapas)
			tarjeta_jefe.raiz.position = Vector2(18, 10)
			tarjeta_jefe.raiz.visible = false
			raiz.add_child(tarjeta_jefe.raiz)

	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	menu.position = Vector2(-420, -130)
	menu.size = Vector2(400, 280)
	raiz.add_child(menu)

	lbl_mensaje = _label("", 28, c_texto)
	lbl_mensaje.set_anchors_preset(Control.PRESET_CENTER)
	lbl_mensaje.position = Vector2(-400, -220)
	lbl_mensaje.size = Vector2(800, 50)
	lbl_mensaje.pivot_offset = Vector2(400, 25)
	lbl_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(lbl_mensaje)

	anillo = AnilloParry.new()
	anillo.set_anchors_preset(Control.PRESET_CENTER)
	anillo.position = Vector2(-160, -160)
	anillo.size = Vector2(320, 320)
	anillo.c_magia = c_oro
	anillo.c_corrupcion = c_corrupcion
	anillo.c_texto = c_texto
	anillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(anillo)

	dilema = Control.new()
	dilema.size = tam_panel_dilema
	dilema.set_anchors_preset(Control.PRESET_CENTER)
	dilema.position = -tam_panel_dilema / 2.0
	raiz.add_child(dilema)

	var caja_oscura := Panel.new()
	var sbd := StyleBoxFlat.new()
	sbd.bg_color = Color("#090C16", 0.94)
	sbd.border_color = c_oro
	sbd.set_border_width_all(0)
	sbd.set_corner_radius_all(6)
	sbd.shadow_color = Color(0, 0, 0, 0.75)
	sbd.shadow_size = 18
	caja_oscura.add_theme_stylebox_override("panel", sbd)
	caja_oscura.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja_oscura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dilema.add_child(caja_oscura)

	if usar_tex_panel_dilema and tex_panel_dilema != null:
		var marco_d := TextureRect.new()
		marco_d.texture = tex_panel_dilema
		marco_d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marco_d.stretch_mode = TextureRect.STRETCH_SCALE
		marco_d.size = tam_panel_dilema
		marco_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if quitar_fondo_negro_dilema:
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			marco_d.material = mat
		dilema.add_child(marco_d)

	var vd := VBoxContainer.new()
	vd.position = Vector2(36, 26)
	vd.size = tam_panel_dilema - Vector2(72, 52)
	vd.alignment = BoxContainer.ALIGNMENT_CENTER
	vd.add_theme_constant_override("separation", 18)
	dilema.add_child(vd)

	lbl_dilema_titulo = _label("", 23, c_oro)
	lbl_dilema_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vd.add_child(lbl_dilema_titulo)

	var div := TextureRect.new()
	div.texture = tex_divisor
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	div.custom_minimum_size = Vector2(0, 26)
	div.modulate = c_oro
	vd.add_child(div)

	lbl_lore = _label("", 15, c_texto)
	lbl_lore.visible = false
	vd.add_child(lbl_lore)

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 24)
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	vd.add_child(botones)
	botones.add_child(_boton_dilema("[E]  LEER · +1 S AL RELOJ", c_sabiduria, "leer", null, tex_boton_leer))
	lbl_quemar = _label("", 16, c_texto)
	botones.add_child(_boton_dilema("", c_error, "quemar", lbl_quemar, tex_boton_quemar))
	dilema.visible = false


# Menú E33 con la imagen de los trazos: la imagen va de fondo y encima de cada
# trazo un botón invisible girado igual, con nuestro texto y número.
func _menu_con_imagen(opciones: Array) -> void:
	var tam := Vector2(ancho_menu_abanico, ancho_menu_abanico * tex_menu_abanico.get_height() / float(tex_menu_abanico.get_width()))
	var cont := Control.new()
	cont.size = tam
	cont.position = Vector2(menu.size.x - tam.x, (menu.size.y - tam.y) / 2.0) + desplazamiento_menu_abanico
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(cont)
	var fondo := TextureRect.new()
	fondo.texture = tex_menu_abanico
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	fondo.size = tam
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont.add_child(fondo)
	# Si hay menos de 4 opciones se usan los trazos de abajo (en E33 "Atacar"
	# es el último trazo).
	var primero := ejes_abanico.size() - opciones.size()
	for i in opciones.size():
		cont.add_child(_boton_trazo(i, opciones[i], tam, ejes_abanico[primero + i]))
	var x_final := cont.position.x
	cont.position.x += 60
	cont.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cont, "position:x", x_final, 0.24)
	tw.parallel().tween_property(cont, "modulate:a", 1.0, 0.18)
	menu.visible = true


func _boton_trazo(i: int, o: Dictionary, tam: Vector2, eje: Vector4) -> Button:
	var activo: bool = o.activo
	var alto := tam.y * 0.1
	var largo := tam.x * 0.66
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(largo, alto)
	b.pivot_offset = Vector2(0, alto / 2.0)
	b.position = Vector2(eje.x * tam.x, eje.y * tam.y - alto / 2.0)
	b.rotation = deg_to_rad(eje.z)
	var vacio := StyleBoxEmpty.new()
	for est in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(est, vacio)
	# Al pasar el mouse el trazo se ilumina (velo claro + filo dorado abajo).
	var sbh := StyleBoxFlat.new()
	sbh.bg_color = Color(1, 0.95, 0.85, 0.14)
	sbh.border_color = c_oro
	sbh.border_width_bottom = 2
	sbh.skew = Vector2(0.35, 0)
	sbh.set_corner_radius_all(int(alto / 2.0))
	var estilo_hover: StyleBox = (sbh as StyleBox) if activo else (vacio as StyleBox)
	b.add_theme_stylebox_override("hover", estilo_hover)
	var estilo_pressed: StyleBox = (sbh as StyleBox) if activo else (vacio as StyleBox)
	b.add_theme_stylebox_override("pressed", estilo_pressed)
	b.disabled = not activo
	b.pressed.connect(_elegir.bind(i))
	var c_txt := c_texto if activo else Color(0.48, 0.46, 0.52)

	# Número en un rombo fino dorado (mismo lenguaje que el rombo de Tinta de
	# Velam), derecho aunque el trazo esté girado. Tapa el círculo de la imagen.
	var x_icono := (eje.w - eje.x) * tam.x / cos(deg_to_rad(eje.z))
	var lado := alto * 0.92
	var rombo := RomboNumero.new()
	rombo.size = Vector2(lado, lado)
	rombo.pivot_offset = rombo.size / 2.0
	rombo.position = Vector2(x_icono - lado / 2.0, (alto - lado) / 2.0)
	rombo.rotation = -b.rotation
	rombo.oro = c_oro if activo else Color(0.42, 0.4, 0.46)
	rombo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := _label(str(i + 1), int(lado * 0.56), c_txt)
	num.label_settings.outline_size = 0
	num.label_settings.shadow_color = Color(0, 0, 0, 0)
	num.position.y = -lado * 0.03
	num.size = rombo.size
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rombo.add_child(num)
	b.add_child(rombo)

	var t := _label(String(o.texto).to_upper(), tam_letra_pincelada + 3, c_txt)
	t.position = Vector2(x_icono + lado * 0.8, 0)
	t.size = Vector2(largo - t.position.x, alto)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(t)
	if o.has("detalle") and o.detalle != "":
		var d := _label(o.detalle, 11, c_magia if activo else c_txt)
		d.position = Vector2(largo * 0.45, 0)
		d.size = Vector2(largo * 0.52, alto)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(d)

	var x0 := b.position.x
	b.mouse_entered.connect(func():
		if activo:
			t.label_settings.font_color = c_oro
			rombo.encendido = true
			num.label_settings.font_color = Color("#0D0717")
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "position:x", x0 - 12.0, 0.16)
	)
	b.mouse_exited.connect(func():
		t.label_settings.font_color = c_txt
		rombo.encendido = false
		num.label_settings.font_color = c_txt
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(b, "position:x", x0, 0.14)
	)
	return b


func _pincelada(i: int, o: Dictionary) -> Button:
	var b := Button.new()
	b.text = o.texto.to_upper()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = tam_pincelada
	b.size = tam_pincelada
	b.focus_mode = Control.FOCUS_NONE
	if fuente_combate != null:
		b.add_theme_font_override("font", fuente_combate)
	b.add_theme_font_size_override("font_size", tam_letra_pincelada)
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_outline_color", Color("#0D0717"))
	var activo: bool = o.activo
	var tinte := c_oro if activo else Color(0.35, 0.33, 0.4)
	for est in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(est, _estilo_boton(false, activo))
	b.add_theme_stylebox_override("hover", _estilo_boton(true, activo))
	b.add_theme_stylebox_override("pressed", _estilo_boton(true, activo))
	for c in ["font_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, c_texto if activo else Color(0.45, 0.43, 0.5))
	b.add_theme_color_override("font_hover_color", c_oro)
	b.disabled = not activo
	b.pivot_offset = Vector2(0, tam_pincelada.y / 2.0)
	b.pressed.connect(_elegir.bind(i))

	# Insignia redonda con el número (como los botones del mando en E33).
	var ins := Panel.new()
	var sbi := StyleBoxFlat.new()
	sbi.bg_color = Color("#0D0717", 0.95)
	sbi.border_color = c_oro if activo else Color(0.35, 0.33, 0.4)
	sbi.set_border_width_all(2)
	sbi.set_corner_radius_all(int(tam_pincelada.y * 0.38))
	ins.add_theme_stylebox_override("panel", sbi)
	var lado := tam_pincelada.y * 0.76
	ins.size = Vector2(lado, lado)
	ins.position = Vector2(-lado * 0.45, (tam_pincelada.y - lado) / 2.0)
	ins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := _label(str(i + 1), int(tam_letra_pincelada * 0.85), c_texto if activo else Color(0.45, 0.43, 0.5))
	num.size = ins.size
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ins.add_child(num)
	b.add_child(ins)

	var x_base := i * paso_abanico.x
	b.mouse_entered.connect(func():
		if activo:
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "position:x", x_base - 18.0, 0.16)
	)
	b.mouse_exited.connect(func():
		if activo:
			create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(b, "position:x", x_base, 0.14)
	)

	if o.has("detalle") and o.detalle != "":
		# El detalle va chico dentro del trazo, a la derecha, para no chocar con el siguiente.
		var d := _label(o.detalle, 11, c_magia if activo else tinte)
		d.position = Vector2(tam_pincelada.x * 0.4, (tam_pincelada.y - 14) / 2.0)
		d.size = Vector2(tam_pincelada.x * 0.55, 14)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(d)
	return b


func _estilo_boton(es_hover: bool, activo: bool) -> StyleBox:
	if usar_trazo_e33 and tex_trazo_normal != null:
		var st := StyleBoxTexture.new()
		st.texture = tex_trazo_hover if (es_hover and activo and tex_trazo_hover != null) else tex_trazo_normal
		st.content_margin_left = tam_pincelada.y * 0.7
		st.content_margin_right = 14
		st.modulate_color = Color.WHITE if activo else Color(0.5, 0.5, 0.55, 0.65)
		return st
	var tex := tex_boton_hover if (es_hover and tex_boton_hover != null) else tex_boton_normal
	if not usar_textura_pincel:
		return _trazo_tinta(es_hover, activo)
	if tex != null:
		# Colores originales del equipo: textura tal cual; hover con su textura propia.
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.content_margin_left = tam_pincelada.y * 0.55
		sbt.content_margin_right = 12
		if not activo:
			sbt.modulate_color = Color(0.45, 0.45, 0.45, 0.7)
		elif es_hover and tex_boton_hover == null:
			sbt.modulate_color = Color(1.25, 1.15, 0.95, 1.0)
		else:
			sbt.modulate_color = Color.WHITE
		return sbt
	var fondo := Color("#2B194D", 0.95) if es_hover else Color("#0B0E1A", 0.88)
	var borde := c_oro if (es_hover and activo) else (c_magia if activo else Color(0.35, 0.33, 0.4))
	return _trazo(fondo, borde)


# Trazo de tinta del menú (estilo E33): casi negro con un velo violeta, punta
# afilada a la derecha y una línea dorada abajo cuando está elegido.
func _trazo_tinta(es_hover: bool, activo: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#2A1640", 0.96) if es_hover else Color("#0D0717", 0.86)
	if not activo:
		s.bg_color = Color("#0D0717", 0.55)
	s.border_color = c_oro if (es_hover and activo) else Color(c_magia, 0.55 if activo else 0.2)
	s.border_width_bottom = 2
	s.border_width_left = 0
	s.corner_radius_top_left = 2
	s.corner_radius_bottom_left = int(tam_pincelada.y * 0.5)
	s.corner_radius_top_right = int(tam_pincelada.y * 0.9)
	s.corner_radius_bottom_right = 2
	s.skew = Vector2(0.35, 0)
	s.content_margin_left = tam_pincelada.y * 0.6
	s.content_margin_right = 12
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 6
	s.shadow_offset = Vector2(3, 3)
	s.anti_aliasing = true
	return s


func _trazo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = 6
	s.border_width_bottom = 2
	s.corner_radius_top_right = 18
	s.corner_radius_bottom_right = 4
	s.skew = Vector2(0.26, 0)
	s.content_margin_left = 24
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 8
	s.shadow_offset = Vector2(4, 4)
	return s


func _boton_dilema(t: String, color: Color, op: String, etiqueta: Label, tex_propia: Texture2D) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam_boton_dilema
	b.focus_mode = Control.FOCUS_NONE
	if fuente_combate != null:
		b.add_theme_font_override("font", fuente_combate)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color("#0D0717"))
	if tex_propia != null:
		var sbt_n := StyleBoxTexture.new()
		sbt_n.texture = tex_propia
		sbt_n.content_margin_left = 18
		sbt_n.content_margin_right = 18
		var sbt_h := sbt_n.duplicate() as StyleBoxTexture
		sbt_h.modulate_color = Color(1.25, 1.15, 0.95, 1.0)
		for est in ["normal", "focus"]:
			b.add_theme_stylebox_override(est, sbt_n)
		b.add_theme_stylebox_override("hover", sbt_h)
		b.add_theme_stylebox_override("pressed", sbt_h)
	else:
		for est in ["normal", "focus"]:
			var s := _trazo(Color(color.darkened(0.72), 0.95), color)
			s.content_margin_left = 16
			b.add_theme_stylebox_override(est, s)
		var h := _trazo(Color(color.darkened(0.52), 0.98), c_oro)
		h.content_margin_left = 16
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
	b.add_theme_color_override("font_color", c_texto)
	b.add_theme_color_override("font_hover_color", c_oro)
	if etiqueta == null:
		b.text = t
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		etiqueta.set_anchors_preset(Control.PRESET_FULL_RECT)
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(etiqueta)
	b.pressed.connect(_elegir_dilema.bind(op))
	return b


func _barra(color: Color, tam: Vector2) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = tam
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.03, 0.03, 0.06, 0.92)
	fondo.border_color = c_oro
	fondo.set_border_width_all(1)
	fondo.skew = Vector2(0.3, 0)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = color
	lleno.skew = Vector2(0.3, 0)
	p.add_theme_stylebox_override("background", fondo)
	p.add_theme_stylebox_override("fill", lleno)
	return p


# Barra roja estilo E33 (inclinada, con brillo arriba) para dentro de los marcos.
func _estilo_barra_e33(p: ProgressBar) -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.55)
	fondo.skew = Vector2(0.2, 0)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = c_vida_e33
	lleno.border_width_top = 2
	lleno.border_color = c_vida_e33.lightened(0.35)
	lleno.skew = Vector2(0.2, 0)
	p.add_theme_stylebox_override("background", fondo)
	p.add_theme_stylebox_override("fill", lleno)


# Tarjeta de personaje: la imagen tal cual, con parches de tinta encima de lo
# que viene pintado (números, íconos) y nuestra barra y números reales.
func _crear_tarjeta(tex: Texture2D, ancho: float, vida: Rect2, numeros: Rect2, tapas: Array) -> Dictionary:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = Vector2(ancho, ancho * tex.get_height() / float(tex.get_width()))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in tapas:
		t.add_child(_tapa(Rect2(t.size * r.position, t.size * r.size)))
	var zona_num := Rect2(t.size * numeros.position, t.size * numeros.size)
	var barra := ProgressBar.new()
	barra.show_percentage = false
	_estilo_barra_e33(barra)
	_colocar_en_hueco(barra, t.size, vida)
	t.add_child(barra)
	var num := _label("", int(zona_num.size.y * 0.9), c_texto)
	num.label_settings.outline_color = Color("#7A1023")
	num.position = zona_num.position
	num.size = zona_num.size
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_child(num)
	return {"raiz": t, "barra": barra, "numero": num}


func _tapa(r: Rect2, color := Color(0.04, 0.03, 0.05, 1.0)) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _colocar_en_hueco(c: Control, tam_marco: Vector2, hueco: Rect2) -> void:
	c.custom_minimum_size = Vector2.ZERO
	c.position = tam_marco * hueco.position
	c.size = tam_marco * hueco.size


func _barra_jefe(tam: Vector2) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = tam
	
	var sb_fondo: StyleBox
	if tex_barra_enemigo_fondo != null:
		var sbt_f := StyleBoxTexture.new()
		sbt_f.texture = tex_barra_enemigo_fondo
		sbt_f.modulate_color = Color(0.25, 0.2, 0.28, 0.9)
		sb_fondo = sbt_f
	else:
		var sbf := StyleBoxFlat.new()
		sbf.bg_color = Color(0.04, 0.03, 0.07, 0.92)
		sbf.border_color = c_oro
		sbf.set_border_width_all(2)
		sbf.corner_radius_top_left = 8
		sbf.corner_radius_bottom_right = 8
		sbf.skew = Vector2(0.25, 0)
		sb_fondo = sbf

	var tex_fill := tex_barra_enemigo_relleno if tex_barra_enemigo_relleno != null else tex_barra_enemigo_fondo
	var sb_lleno: StyleBox
	if tex_fill != null:
		var sbt_r := StyleBoxTexture.new()
		sbt_r.texture = tex_fill
		sbt_r.texture_margin_left = 18
		sbt_r.texture_margin_right = 16
		sb_lleno = sbt_r
	else:
		var sbr := StyleBoxFlat.new()
		sbr.bg_color = Color("#9E1F40")
		sbr.border_width_top = 2
		sbr.border_color = Color("#E86A82")
		sbr.skew = Vector2(0.25, 0)
		sb_lleno = sbr

	p.add_theme_stylebox_override("background", sb_fondo)
	p.add_theme_stylebox_override("fill", sb_lleno)
	return p


func _label(t: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	var ls := LabelSettings.new()
	if fuente_combate != null:
		ls.font = fuente_combate
	ls.font_size = tam
	ls.font_color = color
	ls.outline_size = 6
	ls.outline_color = Color("#120920")
	ls.shadow_size = 5
	ls.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	ls.shadow_offset = Vector2(2, 3)
	l.label_settings = ls
	return l


class AnilloParry extends Control:
	var fase := "aviso"
	var f := 0.0
	var c_magia := Color.WHITE
	var c_corrupcion := Color.WHITE
	var c_texto := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r_meta := 52.0
		draw_arc(c, r_meta, 0, TAU, 64, Color(c_texto, 0.8), 3.0, true)
		if fase == "aviso":
			var r := lerpf(155.0, r_meta, f)
			var cerca := clampf((f - 0.8) / 0.2, 0.0, 1.0)
			if cerca > 0.0:
				draw_circle(c, r_meta - 3.0, Color(c_magia, 0.22 * cerca))
				draw_arc(c, r_meta, 0, TAU, 64, Color(c_magia, cerca), 3.0 + 4.0 * cerca, true)
			draw_arc(c, r, 0, TAU, 64, Color(c_magia, 0.3 + 0.65 * f), 3.0 + 3.0 * f, true)
			var fuente_v := get_theme_default_font()
			draw_string(fuente_v, c + Vector2(-140, r_meta + 34), "PARRY: ESPACIO / CLIC DER.  ·  ESQUIVAR: CTRL", HORIZONTAL_ALIGNMENT_CENTER, 280, 14, Color(c_texto, 0.7))
		elif fase == "atento":
			# Sin cuenta regresiva: solo avisa que viene un golpe. El momento
			# exacto hay que leerlo en el enemigo (como en Expedition 33).
			var pulso := 0.5 + 0.5 * sin(f * 9.0)
			draw_arc(c, r_meta + 6.0 + 8.0 * pulso, 0, TAU, 64, Color(c_magia, 0.25 + 0.35 * pulso), 3.0, true)
			var fuente_a := get_theme_default_font()
			draw_string(fuente_a, c + Vector2(-140, r_meta + 34), "PARRY: ESPACIO / CLIC DER.  ·  ESQUIVAR: CTRL", HORIZONTAL_ALIGNMENT_CENTER, 280, 14, Color(c_texto, 0.7))
		elif fase == "ventana":
			draw_circle(c, r_meta - 4.0, Color(c_magia, 0.35))
			draw_arc(c, r_meta, 0, TAU, 64, c_magia, 8.0, true)
			var fuente := get_theme_default_font()
			draw_string(fuente, c + Vector2(-60, r_meta + 34), "¡ESPACIO!", HORIZONTAL_ALIGNMENT_CENTER, 120, 20, c_texto)


# Rombo del número del menú: tinta oscura que tapa el ícono de la imagen,
# filo dorado fino y una segunda línea interior tenue. Al pasar el mouse se
# llena de oro.
class RomboNumero extends Control:
	var oro := Color(0.85, 0.7, 0.4)
	var encendido := false:
		set(v):
			encendido = v
			queue_redraw()

	func _rombo(c: Vector2, r: float) -> PackedVector2Array:
		return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r * 0.78, Color("#0D0717", 0.92))   # tapa el círculo de la imagen
		var afuera := _rombo(c, r * 0.98)
		draw_colored_polygon(afuera, oro if encendido else Color("#120A1E", 0.97))
		afuera.append(afuera[0])
		draw_polyline(afuera, oro, 1.6, true)
		if not encendido:
			var adentro := _rombo(c, r * 0.74)
			adentro.append(adentro[0])
			draw_polyline(adentro, Color(oro, 0.38), 1.0, true)
