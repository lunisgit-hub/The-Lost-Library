extends RefCounted

var gen

const NARANJA = Color(1.0, 0.39, 0.09)
const AMARILLA = Color(1.0, 0.7, 0.11)
const M = "res://modelos_zona_A/"


func entorno() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.04, 0.025, 0.02)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.33, 0.2)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.1
	e.glow_enabled = true
	e.glow_intensity = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.3, 0.16, 0.07)
	e.fog_light_energy = 0.8
	e.fog_density = 0.02
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.05
	return e


func material_suelo() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.75, 0.68)
	m.albedo_texture = load("res://herramientas/piso.png")
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission = Color(0.3, 0.2, 0.13)
	m.emission_energy_multiplier = 0.35
	return m


func muro(a: Vector3, b: Vector3, normales: Array) -> void:
	var largo := a.distance_to(b)
	var dir := (b - a).normalized()
	var n := maxi(int(ceil(largo / 5.8)), 1)
	var paso := largo / n
	for k in n:
		var p := a + dir * (paso * (k + 0.5))
		var w: Node3D = gen.poner(M + "muro.glb", p + Vector3(0, 3.0, 0), 1.0, atan2(dir.x, dir.z) + PI / 2.0)
		if w:
			w.scale = Vector3(paso / 0.92, 6.25, 2.88)
	if largo > 5.0 and gen.rng.randf() < 0.6:
		var nrm: Vector3 = normales[0]
		var p: Vector3 = (a + b) / 2.0 + nrm * 0.55 + Vector3(0, 3.0, 0)
		gen.poner(M + "farol_pared.glb", p, 1.1, gen.giro_hacia(nrm))


func decorar(s: Dictionary) -> void:
	var c: Vector3 = s.centro
	var m: float = gen.celda / 2.0
	var rng: RandomNumberGenerator = gen.rng
	for i in 4:
		if gen.abierta(s, i) or rng.randf() < 0.4:
			continue
		var d: Vector3 = gen.dir3(i)
		var lado := Vector3(-d.z, 0, d.x)
		for o in [-4.0, 0.0, 4.0]:
			if rng.randf() < 0.3:
				continue
			_estante(c + d * (m - 1.1) + lado * o, -d)
	var esquinas := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	esquinas.shuffle()
	for k in 2:
		var p: Vector3 = c + esquinas[k] * (m - 2.4)
		gen.poner(M + "brasero_violeta.glb", p + Vector3(0, 0.5, 0), 1.0)
		gen.caja(p + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), gen.raiz)
	gen.luz(c + Vector3(0, 4.5, 0), NARANJA.lerp(AMARILLA, 0.4), 3.0, 15.0)
	if s.inicio:
		return
	match rng.randi() % 3:
		0:
			gen.poner(M + "libro_mesa.glb", c + Vector3(0, 0.9, 0), 1.9, rng.randf() * TAU)
			gen.poner(M + "lampara.glb", c + Vector3(1.4, 0.35, 0.8), 0.7)
		1:
			for k in 4:
				var a := TAU * k / 4.0 + PI / 4.0
				var p := c + Vector3(cos(a), 0, sin(a)) * 3.2
				gen.poner(M + "lampara.glb", p + Vector3(0, 0.35, 0), 0.7)
		2:
			gen.poner(M + "mesa.glb", c + Vector3(0, 0.47, 0), 2.6, rng.randf() * TAU)
			gen.caja(c + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 2.0), gen.raiz)
			gen.poner(M + "libro_mesa.glb", c + Vector3(-2.6, 0.9, 1.5), 1.9, rng.randf() * TAU)


func _estante(p: Vector3, normal: Vector3) -> void:
	var e: Node3D = gen.poner(M + "estanteria.glb", p + Vector3(0, 1.9, 0), 1.0, gen.giro_hacia(normal))
	if e:
		e.scale = Vector3(7.0, 4.0, 7.0)
	var tam := Vector3(1.2, 4.0, 3.6) if absf(normal.x) > 0.5 else Vector3(3.6, 4.0, 1.2)
	gen.caja(p + Vector3(0, 2.0, 0), tam, gen.raiz)


func crear_enemigo(rng: RandomNumberGenerator) -> Node3D:
	match rng.randi() % 3:
		0:
			var e: Node3D = gen.escena("res://escarabajo_tinta.tscn").instantiate()
			e.set("tono", 120.0)
			gen.dar_combate(e, {
				"nombre": "Escarabajo de ámbar",
				"vida": 40,
				"danio": 12,
				"danio_fuerte": 18,
				"pesos": gen.pesos(55, 30, 15),
				"ritmo": 0.95,
				"habilidad": "cura",
				"lore": "Los escarabajos de la Sala de Cruces aprendieron a leer de tanto comer índices: ahora solo devoran las respuestas.",
			})
			return e
		1:
			var e: Node3D = gen.escena("res://escarabajo_tinta.tscn").instantiate()
			e.set("tono", -110.0)
			gen.dar_combate(e, {
				"nombre": "Escarabajo de musgo",
				"vida": 40,
				"danio": 12,
				"danio_fuerte": 18,
				"pesos": gen.pesos(45, 35, 20),
				"ritmo": 0.9,
				"habilidad": "llama",
				"lore": "Su caparazón huele a ceniza: alguien quemó el libro donde vivía y él siguió la llama hasta aquí.",
			})
			return e
	var k: Node3D = gen.escena("res://errante.tscn").instantiate()
	gen.dar_combate(k, {
		"nombre": "Caballero del archivo",
		"vida": 60,
		"curas": 1,
		"vida_baja": 20,
		"ritmo": 0.95,
		"habilidad": "escudo",
		"lore": "Custodiaba el archivo de la torre. Cuando la tinta lo alcanzó siguió haciendo su ronda… pero ya no deja salir a nadie.",
		"radio": 2.2,
		"color_luz": Color(0.85, 0.45, 0.2),
	})
	return k


func terminar() -> void:
	pass
