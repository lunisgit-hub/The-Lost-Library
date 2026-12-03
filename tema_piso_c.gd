extends RefCounted

var gen
var util
var destinos := {}

const ORO = Color(1.0, 0.72, 0.32)
const MADERA = Color(0.16, 0.1, 0.06)
const CALIDA = Color(1.0, 0.66, 0.35)


func _util():
	if util == null:
		util = Node3D.new()
		util.name = "UtilidadesC"
		util.set_script(load("res://zona_c.gd"))
		util.set("solo_utilidades", true)
		util.set("semilla", gen.rng.randi())
		gen.add_child(util)
		util.set("raiz", gen.raiz)
	return util


func _preparar():
	var u = _util()
	var dest: Node3D = gen.destino()
	if not destinos.has(dest):
		var madera: Array[Transform3D] = []
		var libros: Array[Transform3D] = []
		var colores: Array[Color] = []
		destinos[dest] = [madera, libros, colores]
	var listas: Array = destinos[dest]
	u.set("madera_tf", listas[0])
	u.set("libros_tf", listas[1])
	u.set("libros_col", listas[2])
	u.set("raiz", dest)
	return u


func entorno() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.018, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.3, 0.16)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.1
	e.glow_enabled = true
	e.glow_intensity = 1.2
	e.glow_strength = 1.15
	e.glow_bloom = 0.12
	e.glow_hdr_threshold = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color(0.42, 0.26, 0.1)
	e.fog_light_energy = 0.9
	e.fog_density = 0.016
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.1
	return e


func material_suelo() -> Material:
	return _util().material(Color(0.05, 0.038, 0.03), 0.05, 0.4)


func muro(a: Vector3, b: Vector3, normales: Array) -> void:
	var u = _preparar()
	var rng: RandomNumberGenerator = gen.rng
	var dir := (b - a).normalized()
	var largo := a.distance_to(b)
	for nrm in normales:
		var x := 0.3
		while x < largo - 0.6:
			var ancho := minf(rng.randf_range(2.2, 2.8), largo - x)
			if ancho < 1.0:
				break
			var alto := rng.randf_range(4.5, 6.5)
			var giro: float = gen.giro_hacia(nrm)
			var orient := Basis(Vector3.UP, giro + rng.randf_range(-0.08, 0.08)) * Basis(Vector3.RIGHT, rng.randf_range(0.0, 0.07)) * Basis(Vector3.FORWARD, rng.randf_range(-0.04, 0.04))
			var sobre: Vector3 = a + dir * (x + ancho / 2.0)
			if not _tapa_escalera(sobre, nrm, ancho):
				u.crear_estante(Transform3D(orient, sobre + nrm * 0.75), ancho, alto, 1.0)
			x += ancho + rng.randf_range(0.05, 0.4)


func _tapa_escalera(p: Vector3, nrm: Vector3, ancho: float) -> bool:
	var sf: Dictionary = gen.salas[gen.final]
	var i: int = sf.salida
	if i < 0:
		return false
	var d: Vector3 = gen.dir3(i)
	if nrm.dot(-d) < 0.9:
		return false
	var pared: Vector3 = sf.centro + d * (gen.celda / 2.0)
	var rel := p - pared
	if absf(rel.dot(d)) > 0.6:
		return false
	var lado := Vector3(-d.z, 0, d.x)
	return absf(rel.dot(lado)) < 3.3 + ancho / 2.0


func decorar(s: Dictionary) -> void:
	var u = _preparar()
	var c: Vector3 = s.centro
	var m: float = gen.celda / 2.0
	var rng: RandomNumberGenerator = gen.rng
	var esquinas := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	esquinas.shuffle()
	for k in rng.randi_range(1, 2):
		var base: Vector3 = c + esquinas[k] * (m - 1.6)
		var cima := c + Vector3(rng.randf_range(-3, 3), rng.randf_range(9.0, 12.0), rng.randf_range(-3, 3))
		u.crear_raiz(base, cima, rng.randf_range(0.6, 1.0), false)
	for k in rng.randi_range(2, 3):
		_estrella(c + Vector3(rng.randf_range(-m + 3, m - 3), rng.randf_range(6.0, 8.5), rng.randf_range(-m + 3, m - 3)), rng.randf_range(0.8, 1.6), false)
	var l: OmniLight3D = gen.luz(c + Vector3(0, 6.0, 0), CALIDA, 2.0, 16.0)
	l.omni_attenuation = 1.2
	_brasas(c)
	if s.inicio or s.final:
		_circulo(c, 3.2)
		return
	match rng.randi() % 4:
		0:
			u.crear_mesa(c + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)))
		1:
			u.crear_atril("Atril_%d" % s.id, c + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)), rng.randf() * TAU)
		2:
			_circulo(c, rng.randf_range(2.5, 4.5))


func _estrella(pos: Vector3, escala: float, con_luz: bool) -> void:
	var u = _util()
	var e := Node3D.new()
	gen.destino().add_child(e)
	e.global_position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = u.malla_estrella()
	var brillo: StandardMaterial3D = u.material_brillo(ORO, 4.0)
	brillo.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = brillo
	mi.scale = Vector3.ONE * escala
	e.add_child(mi)
	var hilo := MeshInstance3D.new()
	var cuerda := CylinderMesh.new()
	cuerda.top_radius = 0.012
	cuerda.bottom_radius = 0.012
	cuerda.height = 1.0
	cuerda.radial_segments = 4
	hilo.mesh = cuerda
	hilo.material_override = u.material(Color(0.2, 0.15, 0.1), 0.8)
	var largo := 16.0 - pos.y
	hilo.position = Vector3(0, escala * 0.5 + largo / 2.0, 0)
	hilo.scale = Vector3(1, largo, 1)
	e.add_child(hilo)
	if con_luz:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.45)
		l.light_energy = 1.2
		l.omni_range = 8.0
		e.add_child(l)
	var lista: Array = u.get("estrellas")
	lista.append(e)


func _circulo(c: Vector3, r: float) -> void:
	var u = _util()
	var oro: StandardMaterial3D = u.material_brillo(ORO, 1.2)
	for k in [1.0, 0.55]:
		var tor := TorusMesh.new()
		tor.inner_radius = r * k - 0.05
		tor.outer_radius = r * k + 0.05
		tor.rings = 96
		tor.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = tor
		mi.material_override = oro
		gen.destino().add_child(mi)
		mi.global_position = c + Vector3(0, 0.01, 0)
		mi.scale = Vector3(1, 0.15, 1)


func _brasas(c: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 50
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(gen.celda / 2.0 - 1.0, 3.0, gen.celda / 2.0 - 1.0)
	p.direction = Vector3.UP
	p.spread = 60.0
	p.gravity = Vector3(0, 0.08, 0)
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.18
	var s := SphereMesh.new()
	s.radius = 0.03
	s.height = 0.06
	s.radial_segments = 6
	s.rings = 3
	s.material = _util().material_aditivo(Color(1.0, 0.62, 0.25, 0.9))
	p.mesh = s
	gen.destino().add_child(p)
	p.global_position = c + Vector3(0, 3.5, 0)


func crear_enemigo(rng: RandomNumberGenerator) -> Node3D:
	match rng.randi() % 3:
		0:
			var e: Node3D = gen.escena("res://escarabajo_tinta.tscn").instantiate()
			e.set("tono", 95.0)
			e.set("tamano", 2.0)
			gen.dar_combate(e, {
				"nombre": "Escarabajo áureo",
				"vida": 55,
				"danio": 13,
				"danio_fuerte": 20,
				"pesos": gen.pesos(50, 30, 20),
				"ritmo": 0.9,
				"habilidad": "cura",
				"color_luz": ORO,
				"lore": "Dormía entre las hojas doradas de la recepción. La tinta lo despertó con hambre de nombres.",
			})
			return e
		1:
			var e: Node3D = gen.escena("res://escarabajo_tinta.tscn").instantiate()
			e.set("tono", 160.0)
			e.set("tamano", 2.7)
			gen.dar_combate(e, {
				"nombre": "Guardián de la escalera",
				"vida": 70,
				"danio": 15,
				"danio_fuerte": 24,
				"pesos": gen.pesos(40, 40, 20),
				"curas": 1,
				"vida_baja": 25,
				"ritmo": 0.8,
				"habilidad": "llama",
				"lore": "Nadie sube a ver al Bibliotecario sin pasar por él. Nadie ha subido en siglos.",
			})
			return e
	var k: Node3D = gen.escena("res://errante.tscn").instantiate()
	gen.dar_combate(k, {
		"nombre": "Caballero de la recepción",
		"vida": 65,
		"danio": 14,
		"curas": 1,
		"vida_baja": 20,
		"ritmo": 0.9,
		"habilidad": "escudo",
		"radio": 2.2,
		"color_luz": ORO,
		"lore": "Recibía a los lectores con una reverencia. Ahora los recibe con la espada, pero la reverencia sigue ahí.",
	})
	return k


func salida(s: Dictionary, i: int) -> void:
	var u = _preparar()
	var sala := Node3D.new()
	sala.name = "SalaJefe"
	sala.set_script(load("res://sala_jefe.gd"))
	sala.set("gen", gen)
	sala.set("util", u)
	sala.position = Vector3(-1000, 0, 0)
	gen.add_child(sala)
	_escalera(s, i, sala)


func _escalera(s: Dictionary, i: int, sala: Node3D) -> void:
	var u = _util()
	var d: Vector3 = gen.dir3(i)
	var lado := Vector3(-d.z, 0, d.x)
	var m: float = gen.celda / 2.0
	var piedra: StandardMaterial3D = u.material(Color(0.32, 0.31, 0.33), 0.9)
	var pasos := 8
	var fondo := 0.7
	var alto := 0.45
	var ancho := 5.0
	var pared: Vector3 = s.centro + d * (m - 0.4)
	for k in pasos:
		var dist := (pasos - k) * fondo - fondo / 2.0
		var h := alto * (k + 1)
		var p := pared - d * dist + Vector3(0, h / 2.0, 0)
		var tam := Vector3(ancho, h, fondo) if absf(d.z) > 0.5 else Vector3(fondo, h, ancho)
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = tam
		mi.mesh = b
		mi.material_override = piedra
		gen.destino().add_child(mi)
		mi.global_position = p
		gen.caja(p, tam, gen.raiz)
	var tope: Vector3 = pared + Vector3(0, alto * pasos, 0)
	for o in [-1.0, 1.0]:
		var col := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.6, 6.0, 0.6)
		col.mesh = cb
		col.material_override = piedra
		gen.destino().add_child(col)
		col.global_position = tope + lado * o * (ancho / 2.0 + 0.3) + Vector3(0, 3.0, 0) - d * 0.3
	var portal := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ancho, 6.0)
	portal.mesh = q
	portal.material_override = u.material_aditivo(Color(0.8, 0.82, 0.86, 0.55), u.degradado(false, Color(0.9, 0.92, 0.95, 0.0), Color(0.9, 0.92, 0.95, 1.0)))
	gen.destino().add_child(portal)
	portal.global_position = tope + Vector3(0, 3.0, 0) - d * 0.15
	portal.rotation.y = gen.giro_hacia(-d)
	var l: OmniLight3D = gen.luz(tope + Vector3(0, 2.5, 0) - d * 1.5, Color(0.8, 0.84, 0.9), 3.0, 9.0)
	l.omni_attenuation = 1.2
	var ceniza := CPUParticles3D.new()
	ceniza.amount = 40
	ceniza.lifetime = 4.0
	ceniza.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ceniza.emission_box_extents = Vector3(ancho / 2.0, 2.5, 0.3)
	ceniza.direction = -d
	ceniza.spread = 25.0
	ceniza.gravity = Vector3(0, -0.2, 0)
	ceniza.initial_velocity_min = 0.3
	ceniza.initial_velocity_max = 0.9
	var gota := SphereMesh.new()
	gota.radius = 0.035
	gota.height = 0.07
	gota.radial_segments = 6
	gota.rings = 3
	gota.material = u.material_aditivo(Color(0.75, 0.77, 0.8, 0.8))
	ceniza.mesh = gota
	gen.destino().add_child(ceniza)
	ceniza.global_position = tope + Vector3(0, 3.0, 0) - d * 0.5
	var area := Area3D.new()
	area.name = "EscaleraJefe"
	area.set_script(load("res://escalera_jefe.gd"))
	area.set("gen", gen)
	area.set("sala", sala)
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(ancho, 3.0, 1.6) if absf(d.z) > 0.5 else Vector3(1.6, 3.0, ancho)
	cs.shape = f
	cs.position = Vector3(0, 1.5, 0)
	area.add_child(cs)
	gen.destino().add_child(area)
	area.global_position = pared - d * (pasos * fondo + 0.6)


func terminar() -> void:
	var u = _util()
	var mat_madera: StandardMaterial3D = u.material(MADERA, 0.75)
	var mat_libros: StandardMaterial3D = u.material(Color.WHITE, 0.8)
	mat_libros.vertex_color_use_as_albedo = true
	for dest in destinos:
		var listas: Array = destinos[dest]
		u.set("raiz", dest)
		if listas[0].size() > 0:
			u.call("armar_multimesh", listas[0], [], mat_madera)
		if listas[1].size() > 0:
			u.call("armar_multimesh", listas[1], listas[2], mat_libros)
	u.set("raiz", gen.raiz)
