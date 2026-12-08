extends Node3D

@export_enum("A", "B", "C") var tema := "A"
@export var salas_min := 3
@export var salas_max := 10
@export var celda := 18.0
@export var hueco_puerta := 5.0
@export var alto_muro := 6.0
@export var grosor_muro := 0.8
@export_range(0.0, 1.0) var prob_enemigo := 0.7
@export var semilla := 0
@export_file("*.tscn") var escena_siguiente := ""
@export_range(0.5, 6.0) var brillo := 2.9
@export var probar_jefe := false

const DIRS = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var rng := RandomNumberGenerator.new()
var salas := {}
var orden: Array[Vector2i] = []
var conexiones := {}
var inicio := Vector2i.ZERO
var final := Vector2i.ZERO
var estilo
var raiz: Node3D
var mundo: WorldEnvironment
var entorno_piso: Environment
var jugador: Node3D
var camara: Camera3D
var limites_piso := Rect2()
var cache := {}
var destino_nodo: Node3D
var muros: Array = []
var enemigos: Array = []
var visitadas := {}
var vistas := {}
var activas := {}
var mat_borde: ShaderMaterial
var celda_actual := Vector2i(99999, 99999)
var reloj_vis := 0.0
var mapa: Control
var marcas: Array = []
var t := 0.0

const ROJO = Color(1.0, 0.22, 0.28)


func _ready() -> void:
	if semilla == 0:
		rng.randomize()
	else:
		rng.seed = semilla
	raiz = Node3D.new()
	raiz.name = "Salas"
	add_child(raiz)
	jugador = get_tree().get_first_node_in_group("jugador")
	if jugador:
		camara = jugador.get_node_or_null("Camera3D") as Camera3D
		var pluma := jugador.get_node_or_null("Luz_Pluma") as OmniLight3D
		if pluma:
			pluma.light_energy = 1.2 * brillo
			pluma.omni_range = 10.0
			pluma.omni_attenuation = 1.0
	if camara:
		camara.set("distancia", 8.5)
		camara.set("distancia_min", 5.0)
		camara.set("distancia_max", 10.0)
		camara.set("inclinacion", 50.0)
		camara.set("inclinacion_min", 38.0)
		camara.set("inclinacion_max", 62.0)
	mundo = _buscar_mundo()
	estilo = load("res://tema_piso_%s.gd" % tema.to_lower()).new()
	estilo.gen = self
	generar_mapa()
	entorno_piso = estilo.entorno()
	_niebla(entorno_piso)
	if mundo and entorno_piso:
		mundo.environment = entorno_piso
	for c in orden:
		construir_sala(c)
	construir_muros()
	_crear_arena()
	colocar_enemigos()
	colocar_salida()
	estilo.terminar()
	destino_nodo = null
	_crear_mapa()
	colocar_jugador()
	if not get_tree().process_frame.is_connected(_cuadro):
		get_tree().process_frame.connect(_cuadro)
	_precalentar()
	if probar_jefe:
		_ir_al_jefe()
	print("piso ", tema, ": ", orden.size(), " salas, semilla ", rng.seed)


func _exit_tree() -> void:
	var tree := get_tree()
	if tree and tree.process_frame.is_connected(_cuadro):
		tree.process_frame.disconnect(_cuadro)
	for m in marcas:
		if typeof(m) == TYPE_DICTIONARY and is_instance_valid(m.get("nodo")):
			m["nodo"].queue_free()
	marcas.clear()


func _buscar_mundo() -> WorldEnvironment:
	var lista := find_children("*", "WorldEnvironment", true, false)
	if not lista.is_empty():
		return lista[0] as WorldEnvironment
	var w := WorldEnvironment.new()
	add_child(w)
	return w


func clave(a: Vector2i, b: Vector2i) -> String:
	if a.x < b.x or (a.x == b.x and a.y < b.y):
		return "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]
	return "%d,%d|%d,%d" % [b.x, b.y, a.x, a.y]


func conectadas(a: Vector2i, b: Vector2i) -> bool:
	return conexiones.has(clave(a, b))


func centro(c: Vector2i) -> Vector3:
	return Vector3(c.x * celda, 0.0, c.y * celda)


func generar_mapa() -> void:
	var n := rng.randi_range(salas_min, salas_max)
	_agregar(Vector2i.ZERO)
	var intentos := 0
	while orden.size() < n and intentos < 2000:
		intentos += 1
		var base: Vector2i = orden[rng.randi() % orden.size()]
		var d: Vector2i = DIRS[rng.randi() % 4]
		var nueva := base + d
		if salas.has(nueva):
			continue
		_agregar(nueva)
		conexiones[clave(base, nueva)] = true
	for c in orden:
		for d in DIRS:
			var v: Vector2i = c + d
			if salas.has(v) and not conectadas(c, v) and rng.randf() < 0.2:
				conexiones[clave(c, v)] = true
	var sx := 1 if rng.randf() < 0.5 else -1
	var sy := 1 if rng.randf() < 0.5 else -1
	var mejor := -INF
	for c in orden:
		var v := float(c.x * sx + c.y * sy) + rng.randf() * 0.1
		if v > mejor:
			mejor = v
			inicio = c
	final = _mas_lejana(inicio)
	for c in orden:
		var s: Dictionary = salas[c]
		for i in 4:
			var v: Vector2i = c + DIRS[i]
			s.puertas[i] = salas.has(v) and conectadas(c, v)
		s.inicio = c == inicio
		s.final = c == final
	var sf: Dictionary = salas[final]
	sf.salida = dir_libre(sf)


func _agregar(c: Vector2i) -> void:
	salas[c] = {
		"celda": c,
		"centro": centro(c),
		"puertas": [false, false, false, false],
		"nodo": null,
		"inicio": false,
		"final": false,
		"id": orden.size(),
		"enemigo": false,
		"salida": -1,
	}
	orden.append(c)


func _mas_lejana(desde: Vector2i) -> Vector2i:
	var dist := {desde: 0}
	var cola: Array[Vector2i] = [desde]
	var lejos := desde
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for d in DIRS:
			var v: Vector2i = c + d
			if salas.has(v) and conectadas(c, v) and not dist.has(v):
				dist[v] = dist[c] + 1
				cola.append(v)
				if dist[v] > dist[lejos]:
					lejos = v
	return lejos


func construir_sala(c: Vector2i) -> void:
	var s: Dictionary = salas[c]
	var nodo := Node3D.new()
	nodo.name = "Sala_%d" % s.id
	raiz.add_child(nodo)
	s.nodo = nodo
	destino_nodo = nodo
	var piso := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3(celda, 0.2, celda)
	piso.mesh = malla
	piso.material_override = estilo.material_suelo()
	piso.position = s.centro + Vector3(0, -0.1, 0)
	nodo.add_child(piso)
	caja(s.centro + Vector3(0, -0.5, 0), Vector3(celda, 1.0, celda), raiz)
	estilo.decorar(s)
	nodo.visible = false


func construir_muros() -> void:
	var m := celda / 2.0
	for c in orden:
		var s: Dictionary = salas[c]
		for i in 4:
			var v: Vector2i = c + DIRS[i]
			if salas.has(v) and (i == 1 or i == 2):
				continue
			var d := Vector3(DIRS[i].x, 0, DIRS[i].y)
			var lado := Vector3(-d.z, 0, d.x)
			var medio: Vector3 = s.centro + d * m
			var a := medio - lado * m
			var b := medio + lado * m
			var normales: Array = [-d]
			var duenos: Array = [c]
			if salas.has(v):
				normales.append(d)
				duenos.append(v)
			var grupo := Node3D.new()
			grupo.name = "Muro"
			raiz.add_child(grupo)
			grupo.visible = false
			muros.append({"nodo": grupo, "salas": duenos})
			destino_nodo = grupo
			if s.puertas[i]:
				var h := hueco_puerta / 2.0
				_tramo(a, medio - lado * h, normales)
				_tramo(medio + lado * h, b, normales)
			else:
				_tramo(a, b, normales)


func _tramo(a: Vector3, b: Vector3, normales: Array) -> void:
	var largo := a.distance_to(b)
	if largo < 0.1:
		return
	var dir := (b - a).normalized()
	var cuerpo := StaticBody3D.new()
	raiz.add_child(cuerpo)
	cuerpo.global_position = (a + b) / 2.0 + Vector3(0, alto_muro / 2.0, 0)
	cuerpo.rotation.y = atan2(dir.x, dir.z) + PI / 2.0
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(largo + grosor_muro, alto_muro, grosor_muro)
	cs.shape = f
	cuerpo.add_child(cs)
	estilo.muro(a, b, normales)


func destino() -> Node3D:
	return destino_nodo if destino_nodo else raiz


func caja(pos: Vector3, tam: Vector3, padre: Node3D = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	(padre if padre else raiz).add_child(sb)
	sb.position = pos
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tam
	cs.shape = f
	sb.add_child(cs)
	return sb


func escena(ruta: String) -> PackedScene:
	if not cache.has(ruta):
		cache[ruta] = load(ruta)
	return cache[ruta]


func poner(ruta: String, pos: Vector3, escala: float, giro_y := 0.0, padre: Node3D = null) -> Node3D:
	var ps := escena(ruta)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	(padre if padre else destino()).add_child(n)
	n.global_position = pos
	n.rotation.y = giro_y
	n.scale = Vector3.ONE * escala
	return n


func luz(pos: Vector3, color: Color, energia: float, rango: float, padre: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energia * (0.6 + brillo * 0.4)
	l.omni_range = rango * (1.0 + (brillo - 1.0) * 0.2)
	l.omni_attenuation = 1.3
	(padre if padre else destino()).add_child(l)
	l.global_position = pos
	return l


func abierta(s: Dictionary, i: int) -> bool:
	return s.puertas[i] or s.salida == i


func dir3(i: int) -> Vector3:
	return Vector3(DIRS[i].x, 0, DIRS[i].y)


func giro_hacia(normal: Vector3) -> float:
	return atan2(normal.x, normal.z)


func punto_libre(s: Dictionary, margen := 3.5) -> Vector3:
	var m := celda / 2.0 - margen
	return s.centro + Vector3(rng.randf_range(-m, m), 0, rng.randf_range(-m, m))


func pesos(a: int, b: int, c: int) -> Array[int]:
	var r: Array[int] = [a, b, c]
	return r


func dar_combate(cuerpo: Node3D, datos: Dictionary) -> Node:
	var c := Node.new()
	c.name = "Combate"
	c.set_script(load("res://enemigo_combate.gd"))
	for k in datos:
		c.set(k, datos[k])
	c.set("semilla", rng.randi_range(1, 9999))
	cuerpo.add_child(c)
	return c


func colocar_enemigos() -> void:
	var hay := 0
	for c in orden:
		var s: Dictionary = salas[c]
		if s.inicio:
			continue
		if rng.randf() > prob_enemigo:
			continue
		_enemigo_en(s)
		hay += 1
	if hay == 0 and final != inicio:
		_enemigo_en(salas[final])


func _enemigo_en(s: Dictionary) -> void:
	var e: Node3D = estilo.crear_enemigo(rng)
	if e == null:
		return
	var pos := punto_libre(s, 4.0)
	if e.get("ruta") != null:
		var dx: float = s.centro.x - pos.x
		var ruta: Array[Vector3] = [Vector3.ZERO, Vector3(clampf(dx * 2.0, -6.0, 6.0), 0, 0)]
		e.set("ruta", ruta)
	e.position = pos + Vector3(0, 0.1, 0)
	e.rotation.y = rng.randf() * TAU
	raiz.add_child(e)
	e.visible = false
	enemigos.append(e)
	_marcar(e)
	s.enemigo = true


func dir_libre(s: Dictionary) -> int:
	var opciones: Array[int] = []
	for i in 4:
		if not salas.has(s.celda + DIRS[i]):
			opciones.append(i)
	if opciones.is_empty():
		for i in 4:
			if not s.puertas[i]:
				opciones.append(i)
	if opciones.is_empty():
		return 0
	return opciones[rng.randi() % opciones.size()]


func colocar_salida() -> void:
	var s: Dictionary = salas[final]
	var i: int = s.salida
	destino_nodo = s.nodo
	if estilo.has_method("salida"):
		estilo.salida(s, i)
	else:
		salida_puerta(s, i)


func salida_puerta(s: Dictionary, i: int) -> void:
	var d := Vector3(DIRS[i].x, 0, DIRS[i].y)
	var pos: Vector3 = s.centro + d * (celda / 2.0 - 0.9)
	var puerta := poner("res://modelos_zona_A/puerta.glb", pos + Vector3(0, 2.33, 0), 4.87, giro_hacia(-d))
	if puerta:
		puerta.name = "PuertaSalida"
	luz(pos - d * 1.2 + Vector3(0, 2.5, 0), Color(1.0, 0.6, 0.25), 3.0, 6.0)
	var area := Area3D.new()
	area.name = "Disparador"
	area.set_script(load("res://disparador.gd"))
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(4.0, 3.0, 2.0)
	cs.shape = f
	cs.position = Vector3(0, 1.5, 0)
	area.add_child(cs)
	var audio := AudioStreamPlayer.new()
	audio.name = "AudioStreamPlayer"
	audio.stream = load("res://sonidos/victoria.mp3")
	area.add_child(audio)
	area.set("escena_siguiente", escena_siguiente)
	destino().add_child(area)
	area.global_position = pos - d * 1.4
	area.rotation.y = giro_hacia(-d)


func colocar_jugador() -> void:
	if jugador == null:
		return
	var s: Dictionary = salas[inicio]
	var pos: Vector3 = s.centro + Vector3(0, 0.1, 0)
	jugador.global_position = pos
	var salud := jugador.get_node_or_null("Salud")
	if salud:
		salud.set("punto", pos)
	celda_actual = inicio
	_entrar_sala(inicio)
	limites_piso = rect_sala(inicio)
	usar_limites(limites_piso, 10.0, true)


func rect_sala(c: Vector2i) -> Rect2:
	var m := celda / 2.0 + 2.5
	var p := centro(c)
	return Rect2(p.x - m, p.z - m, m * 2.0, m * 2.0)


func restaurar_limites() -> void:
	usar_limites(rect_sala(celda_actual), 10.0, true)


func usar_limites(r: Rect2, altura := 10.0, saltar := true) -> void:
	if camara == null:
		return
	camara.set("limite_min", r.position)
	camara.set("limite_max", r.end)
	camara.set("altura_max", altura)
	if saltar and camara.has_method("saltar"):
		camara.call("saltar")


func _process(delta: float) -> void:
	if jugador == null:
		return
	var p := jugador.global_position
	var c := Vector2i(roundi(p.x / celda), roundi(p.z / celda))
	if salas.has(c) and c != celda_actual and absf(p.y) < 50.0:
		celda_actual = c
		_entrar_sala(c)
		limites_piso = rect_sala(c)
		usar_limites(limites_piso, 10.0, false)
	reloj_vis -= delta
	if reloj_vis <= 0.0:
		reloj_vis = 0.25
		_ver_enemigos()


func en_piso() -> bool:
	if jugador == null:
		return false
	var p := jugador.global_position
	return salas.has(Vector2i(roundi(p.x / celda), roundi(p.z / celda)))


func _entrar_sala(c: Vector2i) -> void:
	visitadas[c] = true
	vistas[c] = true
	var cerca := {c: true}
	for d in DIRS:
		var v: Vector2i = c + d
		if salas.has(v) and conectadas(c, v):
			vistas[v] = true
			cerca[v] = true
	activas = cerca
	for k in orden:
		var s: Dictionary = salas[k]
		if s.nodo:
			s.nodo.visible = cerca.has(k)
	for w in muros:
		var ver := false
		for k in w.salas:
			if cerca.has(k):
				ver = true
		w.nodo.visible = ver
	_ver_enemigos()


func _ver_enemigos() -> void:
	for e in enemigos:
		if not is_instance_valid(e):
			continue
		var p: Vector3 = e.global_position
		if absf(p.x) > 900.0:
			e.visible = true
			continue
		e.visible = activas.has(Vector2i(roundi(p.x / celda), roundi(p.z / celda)))


func _crear_arena() -> void:
	var arena := Node3D.new()
	arena.name = "ArenaCombate"
	arena.set_script(load("res://arena_estelar.gd"))
	arena.set("gen", self)
	arena.set("estilo", tema)
	arena.position = Vector3(1000, 0, 0)
	add_child(arena)


func _niebla(e: Environment) -> void:
	if e == null:
		return
	var oscuro := e.background_color.darkened(0.6)
	e.background_color = oscuro
	e.ambient_light_energy = e.ambient_light_energy * (1.0 + brillo * 0.6)
	e.tonemap_exposure = e.tonemap_exposure + 0.2 * brillo
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0 + 0.06 * brillo
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = oscuro
	e.fog_light_energy = 1.0
	e.fog_density = 1.0
	e.fog_sky_affect = 1.0
	e.fog_depth_begin = 16.0
	e.fog_depth_end = 36.0
	e.fog_depth_curve = 1.2


func aclarar(e: Environment) -> void:
	if e == null:
		return
	e.ambient_light_energy = e.ambient_light_energy * (1.0 + brillo * 0.35)
	e.tonemap_exposure = e.tonemap_exposure + 0.1 * brillo
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0 + 0.05 * brillo


func _marcar(e: Node3D) -> void:
	var alto := 2.2
	var caja_v := AABB()
	var hay := false
	for g in e.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var c: AABB = gi.global_transform * gi.get_aabb()
		caja_v = c if not hay else caja_v.merge(c)
		hay = true
	if hay:
		alto = clampf(caja_v.end.y - e.global_position.y, 1.0, 6.0)
	var marca := Node3D.new()
	marca.name = "MarcaEnemigo"
	raiz.add_child(marca)
	marca.visible = false
	var mat_brillo := StandardMaterial3D.new()
	mat_brillo.albedo_color = ROJO
	mat_brillo.emission_enabled = true
	mat_brillo.emission = ROJO
	mat_brillo.emission_energy_multiplier = 4.0
	mat_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rombo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.22
	esfera.height = 0.6
	esfera.radial_segments = 4
	esfera.rings = 2
	rombo.mesh = esfera
	rombo.material_override = mat_brillo
	rombo.position = Vector3(0, alto + 0.7, 0)
	rombo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.add_child(rombo)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.75
	tor.outer_radius = 0.85
	tor.rings = 48
	tor.ring_segments = 6
	var aro := MeshInstance3D.new()
	aro.mesh = tor
	aro.material_override = mat_brillo
	aro.position = Vector3(0, 0.04, 0)
	aro.scale = Vector3(1, 0.1, 1)
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.add_child(aro)
	_borde(e)
	marcas.append({"enemigo": e, "nodo": marca, "rombo": rombo, "alto": alto})


func _precalentar() -> void:
	if camara == null or not is_inside_tree():
		return
	var trans = get_node_or_null("/root/Transicion")
	var tapar: bool = trans != null and not trans.get("ocupado")
	if tapar:
		var velo: CanvasItem = trans.get("velo")
		if velo:
			velo.modulate = Color(1, 1, 1, 1)
	for k in orden:
		var sala: Dictionary = salas[k]
		if sala.nodo:
			sala.nodo.visible = true
	for w in muros:
		if w.nodo:
			w.nodo.visible = true
	for e in enemigos:
		if is_instance_valid(e):
			e.visible = true
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for k in orden:
		var p := centro(k)
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.z))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.z))
	var medio := (mn + mx) / 2.0
	var lado := maxf(mx.x - mn.x, mx.y - mn.y) + celda
	camara.set_process(false)
	camara.global_position = Vector3(medio.x, lado * 1.1 + 10.0, medio.y + 0.01)
	camara.look_at(Vector3(medio.x, 0, medio.y), Vector3(0, 0, -1))
	for i in 3:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(camara):
		return
	camara.set_process(true)
	_entrar_sala(celda_actual)
	if camara.has_method("saltar"):
		camara.call("saltar")
	if tapar and is_instance_valid(trans):
		trans.descubrir(0.5)


func _ir_al_jefe() -> void:
	for i in 8:
		await get_tree().process_frame
	var sala = find_child("SalaJefe", true, false)
	if sala and jugador:
		sala.entrar(jugador)


func _cuadro() -> void:
	if not is_inside_tree():
		return
	t = Time.get_ticks_msec() / 1000.0
	_mover_marcas()


func _borde(e: Node3D) -> void:
	if mat_borde == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_back, depth_draw_never;\nuniform vec3 color : source_color = vec3(1.0, 0.25, 0.3);\nuniform float fuerza = 1.6;\nvoid fragment() {\n\tfloat r = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);\n\tALBEDO = color * pow(r, 2.5) * fuerza;\n}\n"
		mat_borde = ShaderMaterial.new()
		mat_borde.shader = sh
	for g in e.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = mat_borde


func _mover_marcas() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var combate = tree.get_first_node_in_group("combate")
	var peleando: bool = combate != null and combate.get("fase") != 0
	for k in range(marcas.size() - 1, -1, -1):
		var m: Dictionary = marcas[k]
		var e = m.enemigo
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			if is_instance_valid(m.nodo):
				m.nodo.queue_free()
			marcas.remove_at(k)
			continue
		if not e.is_inside_tree():
			if is_instance_valid(m.nodo):
				m.nodo.visible = false
			continue
		var combate_e = e.get_node_or_null("Combate")
		if combate_e and combate_e.get("vencido"):
			if is_instance_valid(m.nodo):
				m.nodo.visible = false
			continue
		if not is_instance_valid(m.nodo) or not is_instance_valid(m.rombo):
			marcas.remove_at(k)
			continue
		m.nodo.global_position = e.global_position
		m.nodo.visible = e.visible and not peleando
		m.rombo.position.y = m.alto + 0.7 + sin(t * 2.5 + k) * 0.15
		m.rombo.rotation.y = t * 1.8


func _crear_mapa() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	mapa = Control.new()
	mapa.set_script(load("res://minimapa.gd"))
	mapa.set("gen", self)
	capa.add_child(mapa)


func enemigos_vivos() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemigo_combate"):
		if not e.get("vencido") and not e.get("es_jefe"):
			n += 1
	return n


func cambiar_entorno(env: Environment) -> void:
	if mundo and env:
		mundo.environment = env
