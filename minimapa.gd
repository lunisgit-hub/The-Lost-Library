extends Control

var gen
var tam_panel := 150.0
var margen := 24.0
var paso_max := 20.0

const DIRS = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const FONDO = Color(0.02, 0.015, 0.035, 0.72)
const BORDE = Color(0.784, 0.631, 0.353, 0.85)
const VISITADA = Color(0.3, 0.24, 0.38, 0.95)
const VISTA = Color(0.784, 0.631, 0.353, 0.35)
const ACTUAL = Color(0.95, 0.78, 0.45, 0.95)
const SALIDA = Color(0.55, 0.85, 1.0, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(tam_panel, tam_panel)


func _process(_d: float) -> void:
	var vp := get_viewport_rect().size
	position = Vector2(vp.x - tam_panel - margen, margen)
	var combate = get_tree().get_first_node_in_group("combate")
	var peleando: bool = combate != null and combate.get("fase") != 0
	visible = gen != null and gen.en_piso() and not peleando
	if visible:
		queue_redraw()


func _draw() -> void:
	if gen == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, FONDO)
	draw_rect(rect, BORDE, false, 2.0)
	var conocidas: Array = gen.vistas.keys()
	if conocidas.is_empty():
		return
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for c in conocidas:
		mn = Vector2(minf(mn.x, c.x), minf(mn.y, c.y))
		mx = Vector2(maxf(mx.x, c.x), maxf(mx.y, c.y))
	var span := mx - mn + Vector2.ONE
	var paso := minf(paso_max, (tam_panel - 20.0) / maxf(span.x, span.y))
	var centro_mapa := (mn + mx) / 2.0
	var medio := size / 2.0
	var lado := paso * 0.72
	for c in conocidas:
		for i in 4:
			var v: Vector2i = c + DIRS[i]
			if gen.salas.has(v) and gen.conectadas(c, v) and gen.vistas.has(v) and (i == 1 or i == 2):
				var a := medio + (Vector2(c) - centro_mapa) * paso
				var b := medio + (Vector2(v) - centro_mapa) * paso
				var ancho := paso * 0.22
				var r := Rect2(a, Vector2.ZERO).expand(b)
				r = r.grow_individual(ancho / 2.0 if i == 2 else 0.0, ancho / 2.0 if i == 1 else 0.0, ancho / 2.0 if i == 2 else 0.0, ancho / 2.0 if i == 1 else 0.0)
				var col: Color = VISITADA if gen.visitadas.has(c) and gen.visitadas.has(v) else VISTA
				draw_rect(r, col)
	for c in conocidas:
		var p := medio + (Vector2(c) - centro_mapa) * paso
		var r := Rect2(p - Vector2(lado, lado) / 2.0, Vector2(lado, lado))
		if c == gen.celda_actual:
			draw_rect(r, ACTUAL)
		elif gen.visitadas.has(c):
			draw_rect(r, VISITADA)
			draw_rect(r, VISTA, false, 1.0)
		else:
			draw_rect(r, VISTA, false, 1.5)
		if c == gen.final and gen.visitadas.has(c):
			var k := lado * 0.22
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -k), p + Vector2(k, 0), p + Vector2(0, k), p + Vector2(-k, 0)]), SALIDA)
	var pj: Node3D = gen.jugador
	if pj:
		var w: Vector2 = Vector2(pj.global_position.x, pj.global_position.z) / gen.celda
		var pp := medio + (w - centro_mapa) * paso
		var f := -pj.global_basis.z
		var dir := Vector2(f.x, f.z).normalized()
		if dir.length() < 0.1:
			dir = Vector2(0, -1)
		var perp := Vector2(-dir.y, dir.x)
		var s := maxf(paso * 0.18, 5.0)
		draw_colored_polygon(PackedVector2Array([pp + dir * s * 1.4, pp + perp * s * 0.8 - dir * s * 0.7, pp - perp * s * 0.8 - dir * s * 0.7]), Color(1, 1, 1, 0.95))
