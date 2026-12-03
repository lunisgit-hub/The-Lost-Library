extends RefCounted

var gen

const MORADO = Color(0.62, 0.3, 0.95)
const CALIDA = Color(1.0, 0.7, 0.4)
const M = "res://modelos_zona_A/"


func entorno() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.26, 0.31, 0.55)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 1.2
	e.fog_enabled = true
	e.fog_light_color = Color(0.11, 0.13, 0.26)
	e.fog_light_energy = 0.8
	e.fog_density = 0.018
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.08
	return e


func material_suelo() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.12, 0.17)
	m.roughness = 0.75
	return m


func muro(a: Vector3, b: Vector3, _normales: Array) -> void:
	var largo := a.distance_to(b)
	var dir := (b - a).normalized()
	var n := maxi(int(ceil(largo / 5.8)), 1)
	var paso := largo / n
	for k in n:
		var p := a + dir * (paso * (k + 0.5))
		var w: Node3D = gen.poner(M + "muro.glb", p + Vector3(0, 3.0, 0), 1.0, atan2(dir.x, dir.z) + PI / 2.0)
		if w:
			w.scale = Vector3(paso / 0.92, 6.25, 2.88)


func decorar(s: Dictionary) -> void:
	var c: Vector3 = s.centro
	var m: float = gen.celda / 2.0
	var rng: RandomNumberGenerator = gen.rng
	for i in 4:
		var d: Vector3 = gen.dir3(i)
		var lado := Vector3(-d.z, 0, d.x)
		var offs: Array = [-6.0, 6.0] if gen.abierta(s, i) else [-5.2, 0.0, 5.2]
		for o in offs:
			if rng.randf() < 0.25:
				continue
			_estante(c + d * (m - 1.1) + lado * o, -d)
	for e in [Vector3(-1, 0, -1), Vector3(1, 0, 1)]:
		var p: Vector3 = c + e * (m - 2.6)
		gen.poner(M + "candelabro_pie.glb", p + Vector3(0, 0.9, 0), 1.8)
	gen.poner(M + "lampara_colgante.glb", c + Vector3(0, 4.6, 0), 1.6)
	gen.luz(c + Vector3(0, 4.5, 0), MORADO.lerp(CALIDA, 0.45), 2.8, 15.0)
	if s.inicio:
		gen.poner(M + "mancha.glb", c + Vector3(2, 0.01, 2), 5.0, rng.randf() * TAU)
		return
	match rng.randi() % 3:
		0:
			gen.poner(M + "mesa.glb", c + Vector3(0, 0.47, 0), 2.6, rng.randf() * TAU)
			gen.caja(c + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 2.0), gen.raiz)
			gen.poner(M + "velas_libros.glb", c + Vector3(2.2, 0.45, 1.5), 0.9, rng.randf() * TAU)
		1:
			for x in [-3.0, 3.0]:
				gen.poner(M + "libro_mesa.glb", c + Vector3(x, 0.77, 0), 1.6, rng.randf_range(-0.4, 0.4))
			gen.poner(M + "velas_libros.glb", c + Vector3(0, 0.45, 2.0), 0.9)
		2:
			gen.poner(M + "brasero_violeta.glb", c + Vector3(0, 0.65, 0), 1.3)
			gen.caja(c + Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 1.0), gen.raiz)
			for k in 3:
				var a := rng.randf() * TAU
				gen.poner(M + "mancha.glb", c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.5, 5.0) + Vector3(0, 0.01, 0), rng.randf_range(3.0, 5.0), rng.randf() * TAU)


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
			gen.dar_combate(e, {
				"nombre": "Escarabajo de tinta",
				"habilidad": "cura",
				"pesos": gen.pesos(70, 20, 10),
				"ritmo": 1.2,
				"lore": "Un escarabajo que roía los márgenes de los herbarios. Su caparazón aún guarda las runas de las páginas que devoró.",
			})
			return e
		1:
			var e: Node3D = gen.escena("res://escarabajo_tinta.tscn").instantiate()
			e.set("tamano", 2.4)
			gen.dar_combate(e, {
				"nombre": "Escarabajo guardián",
				"vida": 50,
				"pesos": gen.pesos(45, 35, 20),
				"curas": 1,
				"vida_baja": 15,
				"ritmo": 0.85,
				"habilidad": "llama",
				"lore": "El diario del último bibliotecario: «Si alguien llega hasta aquí, que no queme lo que no entiende».",
			})
			return e
	var k: Node3D = gen.escena("res://errante.tscn").instantiate()
	gen.dar_combate(k, {
		"nombre": "Caballero corrupto",
		"vida": 50,
		"habilidad": "escudo",
		"lore": "Un tratado de astronomía manchado de violeta: alguien tachó las estrellas una por una.",
	})
	return k


func terminar() -> void:
	pass
