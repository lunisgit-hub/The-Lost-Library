extends Node3D

var gen
var util
var env: Environment
var cielo_mat: ShaderMaterial
var rayo_luz: DirectionalLight3D
var activa := false
var salida_abierta := false
var reloj_rayo := 4.0
var radio := 38.0
var escala_jefe := 1.6
var centro_jefe := Vector3(0, 0, -12.0)
var azar := RandomNumberGenerator.new()
var t := 0.0
var alas: Array = []
var orbitas: Array = []

const PIEDRA = Color(0.17, 0.16, 0.18)
const ORO = Color(1.0, 0.72, 0.32)
const PAPEL = Color(0.95, 0.88, 0.72)
const TINTA = Color(0.45, 0.18, 0.7)
const COLORES_LIBROS = [Color(0.42, 0.12, 0.1), Color(0.33, 0.2, 0.1), Color(0.55, 0.38, 0.16), Color(0.12, 0.24, 0.26), Color(0.24, 0.14, 0.22), Color(0.62, 0.55, 0.42)]

const RUIDO = """
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }
float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * ruido(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}
"""

const CIELO = """
shader_type sky;
uniform float relampago = 0.0;
%s
void sky() {
	vec3 d = EYEDIR;
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(vec3(0.2, 0.18, 0.24), vec3(0.06, 0.05, 0.08), clamp(d.y, 0.0, 1.0));
	} else {
	float t = TIME * 0.025;
	float n1 = fbm(d * 2.0 + vec3(t, 0.0, t * 0.6));
	float n2 = fbm(d * 5.5 - vec3(0.0, t * 2.0, t));
	float nube = smoothstep(0.38, 0.78, n1 * 0.75 + n2 * 0.4);
	vec3 claro = vec3(0.32, 0.31, 0.38);
	vec3 oscuro = vec3(0.03, 0.025, 0.04);
	vec3 col = mix(claro, oscuro, nube);
	float columnas = smoothstep(0.55, 0.8, fbm(vec3(d.x * 3.0, d.y * 0.6, d.z * 3.0) + vec3(4.0, -t, 2.0)));
	col = mix(col, oscuro * 0.6, columnas * (1.0 - smoothstep(0.0, 0.55, d.y)) * 0.85);
	float horizonte = 1.0 - smoothstep(0.0, 0.3, abs(d.y));
	col = mix(col, vec3(0.28, 0.25, 0.32), horizonte * 0.5);
	col += vec3(0.85, 0.88, 1.0) * relampago * (1.0 - nube * 0.5);
	COLOR = col;
	}
}
"""

const GRIETAS = """
shader_type spatial;
uniform vec3 piedra : source_color = vec3(0.09, 0.085, 0.1);
uniform vec3 grieta : source_color = vec3(0.02, 0.015, 0.02);
uniform vec3 oro : source_color = vec3(1.0, 0.62, 0.22);
uniform float escala = 0.32;
uniform float brillo_grietas = 1.6;
varying vec3 mundo;
vec2 h2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = mundo.xz * escala;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 celda = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = h2(i + g) * 0.85 + 0.075;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				celda = i + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float borde = sqrt(d2) - sqrt(d1);
	float cr = 1.0 - smoothstep(0.02, 0.07, borde);
	float tono = 0.7 + 0.4 * h2(celda).x;
	float bulto = smoothstep(0.0, 0.5, borde);
	vec3 c = piedra * tono * (0.75 + 0.35 * bulto);
	ALBEDO = mix(c, grieta, cr);
	ROUGHNESS = mix(0.35, 1.0, cr);
	SPECULAR = 0.55;
	float pulso = 0.6 + 0.4 * sin(TIME * 1.3 + h2(celda).y * 6.28);
	EMISSION = oro * cr * brillo_grietas * pulso * step(0.55, h2(celda + vec2(3.0, 9.0)).x);
}
"""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	azar.randomize()
	_entorno()
	_suelo()
	_runas()
	_muros()
	_salon()
	_ceniza()
	_paginas()
	_libros_flotantes()
	_jefe()


func _entorno() -> void:
	var sh := Shader.new()
	sh.code = CIELO % RUIDO
	cielo_mat = ShaderMaterial.new()
	cielo_mat.shader = sh
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.33, 0.42)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.06, 0.09)
	env.fog_light_energy = 1.0
	env.fog_density = 0.011
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.6
	if gen:
		gen.aclarar(env)
	rayo_luz = DirectionalLight3D.new()
	rayo_luz.light_color = Color(0.85, 0.88, 0.95)
	rayo_luz.light_energy = 0.0
	rayo_luz.rotation = Vector3(deg_to_rad(-60), deg_to_rad(30), 0)
	add_child(rayo_luz)
	var tenue := DirectionalLight3D.new()
	tenue.light_color = Color(0.75, 0.76, 0.8)
	tenue.light_energy = 0.25
	tenue.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-140), 0)
	tenue.shadow_enabled = true
	add_child(tenue)


func _mat(color: Color, rugosidad := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	m.metallic = metal
	return m


func _mat_brillo(color: Color, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energia
	return m


func _caja(tam: Vector3, mat: Material, pos: Vector3, padre: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	(padre if padre else self).add_child(mi)
	return mi


func _suelo() -> void:
	var sh := Shader.new()
	sh.code = GRIETAS
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var q := PlaneMesh.new()
	q.size = Vector2(radio * 2.0 + 6.0, radio * 2.0 + 6.0)
	q.subdivide_width = 4
	q.subdivide_depth = 4
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	add_child(mi)
	var sb := StaticBody3D.new()
	add_child(sb)
	sb.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(radio * 2.0 + 6.0, 1.0, radio * 2.0 + 6.0)
	cs.shape = f
	sb.add_child(cs)


func _runas() -> void:
	var oro := _mat_brillo(ORO, 1.4)
	for r in [7.0, 12.5, 18.0, 24.0]:
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.07
		tor.outer_radius = r + 0.07
		tor.rings = 160
		tor.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = tor
		mi.material_override = oro
		mi.position = centro_jefe + Vector3(0, 0.02, 0)
		mi.scale = Vector3(1, 0.12, 1)
		add_child(mi)
	for k in 24:
		var a := TAU * k / 24.0
		var largo := 5.5 if k % 2 == 0 else 11.0
		var c := _caja(Vector3(0.08, 0.02, largo), oro, centro_jefe + Vector3(sin(a), 0, cos(a)) * (7.0 + largo / 2.0) + Vector3(0, 0.025, 0))
		c.rotation.y = a


func _muros() -> void:
	var n := 72
	var r := radio + 0.8
	for k in n:
		var a := TAU * k / n
		var sb := StaticBody3D.new()
		add_child(sb)
		sb.position = Vector3(sin(a), 0, cos(a)) * r + Vector3(0, 4.0, 0)
		sb.rotation.y = a
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = Vector3(TAU * r / n * 1.2, 8.0, 1.0)
		cs.shape = f
		sb.add_child(cs)


func _salon() -> void:
	if util:
		var madera_antes = util.get("madera_tf")
		var libros_antes = util.get("libros_tf")
		var col_antes = util.get("libros_col")
		var raiz_antes = util.get("raiz")
		var madera: Array[Transform3D] = []
		var libros: Array[Transform3D] = []
		var colores: Array[Color] = []
		util.set("madera_tf", madera)
		util.set("libros_tf", libros)
		util.set("libros_col", colores)
		util.set("raiz", self)
		var n := 64
		for k in n:
			var a := TAU * k / n
			var dir := Vector3(sin(a), 0, cos(a))
			var pos := dir * (radio - 0.6)
			var giro := atan2(-dir.x, -dir.z)
			var orient := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, azar.randf_range(0.02, 0.1))
			util.call("crear_estante", Transform3D(orient, pos), TAU * radio / n * 0.98, azar.randf_range(16.0, 24.0), 2.2)
		util.call("armar_multimesh", madera, [], _mat(Color(0.14, 0.09, 0.05), 0.75))
		var mat_libros := _mat(Color.WHITE, 0.8)
		mat_libros.vertex_color_use_as_albedo = true
		util.call("armar_multimesh", libros, colores, mat_libros)
		util.set("madera_tf", madera_antes)
		util.set("libros_tf", libros_antes)
		util.set("libros_col", col_antes)
		util.set("raiz", raiz_antes)
	var piedra := _mat(PIEDRA, 0.85)
	var oro := _mat_brillo(ORO, 0.9)
	oro.metallic = 0.7
	var columnas := 16
	var r := radio - 4.0
	var altura := 34.0
	var puntos: Array = []
	for k in columnas:
		var a := TAU * (k + 0.5) / columnas
		var p := Vector3(sin(a), 0, cos(a)) * r
		puntos.append(p)
		_caja(Vector3(2.0, altura, 2.0), piedra, p + Vector3(0, altura / 2.0, 0))
		_caja(Vector3(2.6, 0.6, 2.6), oro, p + Vector3(0, 0.3, 0))
		_caja(Vector3(2.6, 0.6, 2.6), oro, p + Vector3(0, altura - 0.3, 0))
		_caja(Vector3(2.3, 0.3, 2.3), oro, p + Vector3(0, altura * 0.5, 0))
	for k in columnas:
		if azar.randf() < 0.3:
			continue
		var a: Vector3 = puntos[k]
		var b: Vector3 = puntos[(k + 1) % columnas]
		var medio := (a + b) / 2.0 + Vector3(0, altura + 0.8, 0)
		var seg := _caja(Vector3(a.distance_to(b) * azar.randf_range(0.6, 1.0), 1.6, 1.6), piedra, medio)
		seg.rotation.y = atan2((b - a).x, (b - a).z) + PI / 2.0
		seg.rotation.z = azar.randf_range(-0.12, 0.12)
	var cadena := _mat(Color(0.08, 0.07, 0.07), 0.5, 0.8)
	var llama := _mat_brillo(Color(1.0, 0.7, 0.35), 5.0)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var p := Vector3(sin(a), 0, cos(a)) * azar.randf_range(14.0, 26.0) + centro_jefe * 0.3
		var alto := azar.randf_range(9.0, 16.0)
		var c := _caja(Vector3(0.06, altura - alto, 0.06), cadena, p + Vector3(0, alto + (altura - alto) / 2.0, 0))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_caja(Vector3(0.7, 0.9, 0.7), cadena, p + Vector3(0, alto, 0))
		var fuego := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.22
		esf.height = 0.44
		fuego.mesh = esf
		fuego.material_override = llama
		fuego.position = p + Vector3(0, alto - 0.1, 0)
		add_child(fuego)


func _ceniza() -> void:
	var p := CPUParticles3D.new()
	p.amount = 220
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(radio - 4.0, 8.0, radio - 4.0)
	p.direction = Vector3(1, -0.2, 0.3)
	p.spread = 30.0
	p.gravity = Vector3(0.3, -0.12, 0.1)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.4
	var s := SphereMesh.new()
	s.radius = 0.03
	s.height = 0.06
	s.radial_segments = 6
	s.rings = 3
	s.material = _mat_brillo(Color(1.0, 0.7, 0.35), 2.0)
	p.mesh = s
	p.position = Vector3(0, 8.0, 0)
	add_child(p)


func _paginas() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(radio - 6.0, 1.0, radio - 6.0)
	p.direction = Vector3.DOWN
	p.spread = 30.0
	p.gravity = Vector3(0.15, -0.5, 0.0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -80.0
	p.angular_velocity_max = 80.0
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.48)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = PAPEL
	q.material = m
	p.mesh = q
	p.position = Vector3(0, 30.0, 0)
	add_child(p)


func _libros_flotantes() -> void:
	for k in 36:
		var libro := Node3D.new()
		add_child(libro)
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 1.25, 0.28) * azar.randf_range(0.8, 1.6)
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = _mat(COLORES_LIBROS[k % COLORES_LIBROS.size()], 0.7)
		libro.add_child(mi)
		var hojas := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(b.size.x * 0.9, b.size.y * 0.95, b.size.z * 0.8)
		hojas.mesh = hb
		hojas.material_override = _mat(PAPEL, 0.9)
		hojas.position = Vector3(0.04, 0, 0)
		libro.add_child(hojas)
		orbitas.append({
			"nodo": libro,
			"radio": azar.randf_range(9.0, radio - 8.0),
			"angulo": azar.randf() * TAU,
			"velocidad": azar.randf_range(0.03, 0.09) * (1.0 if azar.randf() < 0.5 else -1.0),
			"altura": azar.randf_range(5.0, 22.0),
			"fase": azar.randf() * TAU,
			"giro": Vector3(azar.randf_range(-0.6, 0.6), azar.randf_range(-0.6, 0.6), azar.randf_range(-0.6, 0.6)),
		})


func _jefe() -> void:
	if util == null:
		return
	var antes = util.get("raiz")
	util.set("raiz", self)
	util.set("centro_arena", Vector3.ZERO)
	util.call("crear_jefe")
	util.set("raiz", antes)
	var jefe = util.get("jefe")
	if not is_instance_valid(jefe):
		return
	jefe.position = centro_jefe
	jefe.scale = Vector3.ONE * escala_jefe
	var c = jefe.get_node_or_null("Combate")
	if c:
		c.set("radio", 12.0)
	var cuerpo = util.get("jefe_cuerpo")
	if cuerpo:
		_adornar(jefe, cuerpo)
	if cuerpo:
		_borde_jefe(cuerpo)
	var giro := Node3D.new()
	giro.name = "Giro"
	jefe.add_child(giro)
	giro.rotation.y = PI
	for hijo in jefe.get_children():
		if hijo != giro and hijo is Node3D:
			hijo.reparent(giro, false)
	jefe.rotation.y = PI
	var pie := OmniLight3D.new()
	pie.light_color = Color(0.62, 0.3, 0.95)
	pie.light_energy = 3.0
	pie.omni_range = 16.0
	pie.position = centro_jefe + Vector3(0, 1.2, 5.0)
	add_child(pie)
	var frente := OmniLight3D.new()
	frente.light_color = Color(1.0, 0.78, 0.45)
	frente.light_energy = 3.5
	frente.omni_range = 34.0
	frente.omni_attenuation = 0.9
	frente.position = centro_jefe + Vector3(0, 4.0, 12.0)
	add_child(frente)
	var contorno := OmniLight3D.new()
	contorno.light_color = Color(0.7, 0.78, 1.0)
	contorno.light_energy = 3.0
	contorno.omni_range = 50.0
	contorno.omni_attenuation = 0.8
	contorno.position = centro_jefe + Vector3(0, 30.0, -20.0)
	add_child(contorno)


func _adornar(jefe: Node3D, cuerpo: Node3D) -> void:
	var papel := _mat_brillo(PAPEL, 0.55)
	papel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var oro := _mat_brillo(ORO, 2.2)
	oro.metallic = 0.8
	for lado in [-1.0, 1.0]:
		var pivote := Node3D.new()
		pivote.position = Vector3(lado * 1.9, 7.4, -0.9)
		cuerpo.add_child(pivote)
		for i in 7:
			var a := deg_to_rad(5.0 + i * 15.0)
			var dir := Vector3(cos(a) * lado, sin(a), 0)
			var largo := 4.4 - absf(i - 3.0) * 0.35
			var hoja := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.5, largo)
			hoja.mesh = q
			hoja.material_override = papel
			hoja.position = dir * (largo / 2.0 + 0.4) + Vector3(0, 0, -0.08 * i)
			hoja.rotation.z = atan2(dir.y, dir.x) - PI / 2.0
			hoja.rotation.y = lado * 0.25
			pivote.add_child(hoja)
			var nervio := MeshInstance3D.new()
			var nb := BoxMesh.new()
			nb.size = Vector3(0.07, largo + 0.3, 0.07)
			nervio.mesh = nb
			nervio.material_override = oro
			nervio.position = hoja.position + Vector3(0, 0, 0.03)
			nervio.rotation = hoja.rotation
			pivote.add_child(nervio)
		alas.append({"nodo": pivote, "lado": lado})
	var tapa := _mat(Color(0.3, 0.05, 0.06), 0.6)
	var tomo := Node3D.new()
	tomo.position = Vector3(0, 4.2, -3.2)
	tomo.rotation.x = 0.35
	cuerpo.add_child(tomo)
	for lado in [-1.0, 1.0]:
		var pagina := _caja(Vector3(2.6, 0.25, 3.6), _mat_brillo(PAPEL, 1.4), Vector3(lado * 1.32, 0.12, 0), tomo)
		pagina.rotation.z = lado * 0.22
		var cubierta := _caja(Vector3(2.8, 0.1, 3.8), tapa, Vector3(lado * 1.42, -0.05, 0), tomo)
		cubierta.rotation.z = lado * 0.22
	var mascara := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.75
	em.height = 1.6
	mascara.mesh = em
	mascara.material_override = _mat(Color(0.92, 0.9, 0.86), 0.25)
	mascara.position = Vector3(0, 8.95, 0.98)
	mascara.scale = Vector3(0.95, 1.0, 0.38)
	cuerpo.add_child(mascara)
	var cera := _mat(Color(0.95, 0.9, 0.78), 0.6)
	var fuego := _mat_brillo(Color(1.0, 0.7, 0.3), 6.0)
	for k in 7:
		var a := PI * (0.15 + 0.7 * k / 6.0)
		var p := Vector3(cos(a) * 1.0, 10.15, -0.1 - sin(a) * 0.6)
		var alto := 0.35 + 0.25 * sin(k * 1.7)
		_caja(Vector3(0.12, alto, 0.12), cera, p + Vector3(0, alto / 2.0, 0), cuerpo)
		var llama := MeshInstance3D.new()
		var ls := SphereMesh.new()
		ls.radius = 0.07
		ls.height = 0.2
		llama.mesh = ls
		llama.material_override = fuego
		llama.position = p + Vector3(0, alto + 0.08, 0)
		cuerpo.add_child(llama)
	var tinta := _mat_brillo(TINTA, 1.2)
	for lado in [-1.0, 1.0]:
		var mano := Vector3(lado * 1.3, 5.3, 2.3)
		for k in 2:
			var fin := Vector3(lado * (1.8 + k * 0.9), 0.2, 2.8 + k * 0.6)
			var cad := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.07
			cil.bottom_radius = 0.07
			cil.height = mano.distance_to(fin)
			cil.radial_segments = 6
			cad.mesh = cil
			cad.material_override = tinta
			cad.position = (mano + fin) / 2.0
			cad.basis = _basis_hacia((mano - fin).normalized())
			cuerpo.add_child(cad)
	var charco := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 4.2
	disco.bottom_radius = 4.2
	disco.height = 0.02
	disco.radial_segments = 48
	charco.mesh = disco
	charco.material_override = _mat(Color(0.03, 0.01, 0.05), 0.35, 0.0)
	charco.position = Vector3(0, 0.03, 0)
	jefe.add_child(charco)
	var tor := TorusMesh.new()
	tor.inner_radius = 4.1
	tor.outer_radius = 4.3
	tor.rings = 64
	var halo := MeshInstance3D.new()
	halo.mesh = tor
	halo.material_override = tinta
	halo.position = Vector3(0, 0.05, 0)
	halo.scale = Vector3(1, 0.1, 1)
	jefe.add_child(halo)


func _borde_jefe(jefe: Node3D) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_back, depth_draw_never;\nuniform vec3 color : source_color = vec3(1.0, 0.72, 0.38);\nuniform float fuerza = 1.5;\nvoid fragment() {\n\tfloat r = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);\n\tALBEDO = color * pow(r, 2.2) * fuerza;\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for g in jefe.find_children("*", "GeometryInstance3D", true, false):
		if g is CPUParticles3D:
			continue
		(g as GeometryInstance3D).material_overlay = mat


func _basis_hacia(y: Vector3) -> Basis:
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func entrar(pj: Node3D) -> void:
	var tr = get_node_or_null("/root/Transicion")
	if tr:
		await tr.cubrir(0.7)
	var pos := global_position + Vector3(0, 0.1, 18.0)
	pj.global_position = pos
	pj.look_at(global_position + centro_jefe + Vector3(0, 0.1, 0), Vector3.UP)
	var salud := pj.get_node_or_null("Salud")
	if salud:
		salud.set("punto", pos)
	if gen:
		gen.cambiar_entorno(env)
		_camara_epica(gen.camara)
		var m := radio - 6.0
		gen.usar_limites(Rect2(global_position.x - m, global_position.z - m, m * 2.0, m * 2.0), 40.0)
	activa = true
	reloj_rayo = 1.5
	var n := _fortalecer()
	if tr:
		await tr.descubrir(1.2)
	if n > 0:
		_aviso_fuerza(n)


func _camara_epica(cam: Camera3D) -> void:
	if cam == null:
		return
	var valores := {
		"altura_foco": 5.0,
		"distancia": 16.0,
		"distancia_min": 10.0,
		"distancia_max": 20.0,
		"inclinacion": 18.0,
		"inclinacion_min": 12.0,
		"inclinacion_max": 45.0,
		"combate_atras": 6.0,
		"combate_lado": 4.0,
		"combate_altura": 1.5,
		"combate_fov": 78.0,
		"combate_hacia_enemigo": 0.9,
		"combate_separacion_min": 13.0,
		"combate_suavizado": 3.0,
	}
	for k in valores:
		cam.set(k, valores[k])
	var combate = get_tree().get_first_node_in_group("combate")
	if combate:
		var pelea := {
			"separacion": 16.0,
			"cam_atras": 5.0,
			"cam_lado": 4.0,
			"cam_alto": 1.0,
			"cam_mira_alto": 8.5,
			"cam_mira_mezcla": 0.85,
			"fov_combate": 70.0,
			"cam_duracion": 1.1,
		}
		for k in pelea:
			combate.set(k, pelea[k])


func _fortalecer() -> int:
	var D = load("res://disparador.gd")
	var n: int = D.total_sobrevivientes(get_tree())
	if n <= 0 or util == null:
		return 0
	var jefe = util.get("jefe")
	if not is_instance_valid(jefe):
		return 0
	var c = jefe.get_node_or_null("Combate")
	if c == null:
		return 0
	var f_vida := 1.0 + 0.12 * n
	var f_danio := 1.0 + 0.08 * n
	var vida := int(round(c.vida * f_vida))
	c.vida = vida
	c.danio = int(round(c.danio * f_danio))
	c.danio_fuerte = int(round(c.danio_fuerte * f_danio))
	c.ritmo = maxf(c.ritmo * pow(0.96, n), 0.45)
	c.curas = c.curas + int(n / 3)
	var t = c.get("turno")
	if t:
		t.vida = vida
		t.danio = c.danio
		t.ritmo = c.ritmo
		t.curas = c.curas
	return n


func _aviso_fuerza(n: int) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)
	var l := Label.new()
	l.text = "El Bibliotecario absorbió la tinta de %d enemigo%s que dejaste atrás" % [n, "" if n == 1 else "s"]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y += 90
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_y", 3)
	var fuente := load("res://assets/CormorantGaramond-MediumItalic.woff2") as Font
	if fuente:
		l.add_theme_font_override("font", fuente)
	l.modulate.a = 0.0
	capa.add_child(l)
	var tw := capa.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.6)
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(capa.queue_free)


func _process(delta: float) -> void:
	t += delta
	for a in alas:
		a.nodo.rotation.z = a.lado * (sin(t * 0.7) * 0.12 - 0.05)
		a.nodo.rotation.y = a.lado * sin(t * 0.5) * 0.08
	for o in orbitas:
		o.angulo += o.velocidad * delta
		var p: Vector3 = centro_jefe * 0.5 + Vector3(sin(o.angulo), 0, cos(o.angulo)) * o.radio
		p.y = o.altura + sin(t * 0.6 + o.fase) * 0.8
		o.nodo.position = p
		o.nodo.rotation += o.giro * delta
	if not activa:
		return
	reloj_rayo -= delta
	if reloj_rayo <= 0.0:
		reloj_rayo = azar.randf_range(3.5, 8.0)
		_relampago()
	if not salida_abierta and util and not is_instance_valid(util.get("jefe")):
		_abrir_salida()


func _relampago() -> void:
	var tw := create_tween()
	for k in azar.randi_range(1, 3):
		var fuerza := azar.randf_range(0.6, 1.0)
		tw.tween_method(_fijar_rayo, 0.0, fuerza, 0.04)
		tw.tween_method(_fijar_rayo, fuerza, 0.0, azar.randf_range(0.08, 0.2))
		tw.tween_interval(azar.randf_range(0.05, 0.15))
	var cam := get_viewport().get_camera_3d()
	if cam and cam.has_method("sacudir"):
		cam.call("sacudir", 0.06)


func _fijar_rayo(v: float) -> void:
	if cielo_mat:
		cielo_mat.set_shader_parameter("relampago", v)
	if rayo_luz:
		rayo_luz.light_energy = v * 4.0


func _abrir_salida() -> void:
	salida_abierta = true
	var p := centro_jefe + Vector3(0, 0, 2.0)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.85, 0.6)
	luz.light_energy = 0.0
	luz.omni_range = 9.0
	luz.position = p + Vector3(0, 2.0, 0)
	add_child(luz)
	create_tween().tween_property(luz, "light_energy", 5.0, 1.5)
	var oro := StandardMaterial3D.new()
	oro.albedo_color = Color(1.0, 0.75, 0.35)
	oro.emission_enabled = true
	oro.emission = Color(1.0, 0.72, 0.32)
	oro.emission_energy_multiplier = 3.0
	var tor := TorusMesh.new()
	tor.inner_radius = 1.3
	tor.outer_radius = 1.45
	tor.rings = 64
	var aro := MeshInstance3D.new()
	aro.mesh = tor
	aro.material_override = oro
	aro.position = p + Vector3(0, 0.03, 0)
	aro.scale = Vector3(0.01, 0.15, 0.01)
	add_child(aro)
	create_tween().tween_property(aro, "scale", Vector3(1, 0.15, 1), 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var area := Area3D.new()
	area.name = "Disparador"
	area.set_script(load("res://disparador.gd"))
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(3.0, 3.0, 3.0)
	cs.shape = f
	cs.position = Vector3(0, 1.5, 0)
	area.add_child(cs)
	var audio := AudioStreamPlayer.new()
	audio.name = "AudioStreamPlayer"
	audio.stream = load("res://sonidos/victoria.mp3")
	area.add_child(audio)
	area.set("escena_siguiente", "res://final.tscn")
	area.set("contar_sobrevivientes", false)
	add_child(area)
	area.position = p
	var aviso := Label3D.new()
	aviso.text = "La última página te espera"
	aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	aviso.pixel_size = 0.012
	aviso.font_size = 64
	aviso.outline_size = 12
	aviso.modulate = Color(1.0, 0.85, 0.55, 0.0)
	aviso.outline_modulate = Color(0.1, 0.05, 0.0, 0.0)
	aviso.position = p + Vector3(0, 3.2, 0)
	add_child(aviso)
	var tw := create_tween()
	tw.tween_property(aviso, "modulate:a", 1.0, 1.0)
	tw.parallel().tween_property(aviso, "outline_modulate:a", 0.8, 1.0)
	tw.tween_interval(3.5)
	tw.tween_property(aviso, "modulate:a", 0.0, 1.5)
	tw.parallel().tween_property(aviso, "outline_modulate:a", 0.0, 1.5)
