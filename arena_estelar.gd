extends Node3D

var gen
var estilo := "C"
var paleta := {}
var activa := false
var jugador: Node3D
var cuerpo: Node3D
var combate_nodo: Node
var pos_pj := Transform3D()
var pos_e := Transform3D()
var env: Environment
var flotantes: Array[Node3D] = []
var bases: Array[Vector3] = []
var t := 0.0
var radio := 11.0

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
uniform vec3 base_baja : source_color = vec3(0.025, 0.014, 0.008);
uniform vec3 base_alta : source_color = vec3(0.004, 0.002, 0.006);
uniform vec3 nebula : source_color = vec3(0.6, 0.3, 0.08);
uniform vec3 brillo_banda : source_color = vec3(0.9, 0.5, 0.15);
uniform vec3 estrellas : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 abajo : source_color = vec3(0.06, 0.035, 0.015);
%s
void sky() {
	vec3 d = EYEDIR;
	vec3 col = mix(base_baja, base_alta, clamp(d.y, 0.0, 1.0));
	if (AT_CUBEMAP_PASS) {
		COLOR = col;
	} else {
	vec3 n = normalize(vec3(0.25, 0.35, 0.9));
	float q = dot(d, n) * 3.5;
	float banda = exp(-q * q);
	float neb = fbm(d * 3.0 + vec3(0.0, TIME * 0.004, 0.0));
	col += nebula * pow(neb, 2.6) * (0.4 + 1.8 * banda);
	col += brillo_banda * banda * 0.05;
	float s1 = h3(floor(d * 170.0));
	float e1 = step(0.9965, s1) * (0.65 + 0.35 * sin(TIME * 2.0 + s1 * 60.0));
	float e2 = step(0.996, h3(floor(d * 400.0))) * banda;
	col += estrellas * (e1 * 2.6 + e2 * 1.8);
	float bajo = 1.0 - smoothstep(-0.3, 0.05, d.y);
	col = mix(col, abajo, bajo * 0.7);
	COLOR = col;
	}
}
"""

const LADRILLOS = """
shader_type spatial;
uniform vec3 ladrillo : source_color = vec3(0.3, 0.28, 0.28);
uniform vec3 junta : source_color = vec3(0.05, 0.045, 0.05);
uniform vec3 oro : source_color = vec3(1.0, 0.75, 0.35);
varying vec3 mundo;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = mundo.xz * vec2(1.1, 2.2);
	float fila = floor(p.y);
	p.x += mod(fila, 2.0) * 0.5;
	vec2 id = floor(p);
	vec2 f = fract(p);
	float dx = min(f.x, 1.0 - f.x) / 1.1;
	float dy = min(f.y, 1.0 - f.y) / 2.2;
	float mortero = 1.0 - smoothstep(0.012, 0.028, min(dx, dy));
	vec3 c = ladrillo * (0.65 + 0.55 * h2(id));
	ALBEDO = mix(c, junta, mortero);
	ROUGHNESS = mix(0.75, 1.0, mortero);
	float g = step(0.94, h2(id + vec2(5.3, 1.7)));
	float dc = length(vec2(f.x / 1.1, f.y / 2.2));
	EMISSION = oro * g * (1.0 - smoothstep(0.0, 0.14, dc)) * 7.0;
}
"""

const CIUDAD = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.25);
varying vec3 mundo;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = mundo.xz * 0.3;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float on = step(0.86, h2(i));
	vec2 c = vec2(h2(i + 3.1), h2(i + 7.7));
	float d = length(f - c);
	float punto = on * (1.0 - smoothstep(0.0, 0.1, d));
	float halo = on * (1.0 - smoothstep(0.0, 0.5, d)) * 0.12;
	ALBEDO = vec3(0.012, 0.008, 0.01) + color * (punto * 2.5 + halo);
}
"""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("arena_combate")
	paleta = _paleta(estilo)
	_entorno()
	_plataforma()
	_ciudad()
	_flotantes()
	_luces()


func _paleta(e: String) -> Dictionary:
	match e:
		"A":
			return {
				"base_baja": Color(0.02, 0.015, 0.05), "base_alta": Color(0.004, 0.003, 0.012),
				"nebula": Color(0.38, 0.2, 0.7), "brillo_banda": Color(0.55, 0.35, 0.95),
				"estrellas": Color(0.85, 0.82, 1.0), "abajo": Color(0.03, 0.02, 0.07),
				"ladrillo": Color(0.27, 0.27, 0.34), "junta": Color(0.04, 0.035, 0.07),
				"acento": Color(0.72, 0.45, 1.0), "ciudad": Color(0.6, 0.45, 1.0),
				"ambiente": Color(0.42, 0.38, 0.62), "niebla": Color(0.1, 0.07, 0.2),
				"luz": Color(0.75, 0.55, 1.0), "luz_arriba": Color(0.85, 0.8, 1.0),
			}
		"B":
			return {
				"base_baja": Color(0.05, 0.018, 0.008), "base_alta": Color(0.01, 0.004, 0.003),
				"nebula": Color(0.75, 0.28, 0.07), "brillo_banda": Color(1.0, 0.45, 0.12),
				"estrellas": Color(1.0, 0.75, 0.5), "abajo": Color(0.08, 0.03, 0.01),
				"ladrillo": Color(0.38, 0.23, 0.17), "junta": Color(0.06, 0.035, 0.025),
				"acento": Color(1.0, 0.5, 0.15), "ciudad": Color(1.0, 0.5, 0.2),
				"ambiente": Color(0.6, 0.4, 0.26), "niebla": Color(0.25, 0.1, 0.04),
				"luz": Color(1.0, 0.55, 0.22), "luz_arriba": Color(1.0, 0.8, 0.6),
			}
	return {
		"base_baja": Color(0.025, 0.014, 0.008), "base_alta": Color(0.004, 0.002, 0.006),
		"nebula": Color(0.6, 0.3, 0.08), "brillo_banda": Color(0.9, 0.5, 0.15),
		"estrellas": Color(1.0, 0.85, 0.6), "abajo": Color(0.06, 0.035, 0.015),
		"ladrillo": Color(0.3, 0.28, 0.28), "junta": Color(0.05, 0.045, 0.05),
		"acento": Color(1.0, 0.75, 0.35), "ciudad": Color(1.0, 0.62, 0.25),
		"ambiente": Color(0.55, 0.4, 0.26), "niebla": Color(0.2, 0.11, 0.05),
		"luz": Color(1.0, 0.72, 0.35), "luz_arriba": Color(1.0, 0.82, 0.6),
	}


func _entorno() -> void:
	var sh := Shader.new()
	sh.code = CIELO % RUIDO
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for k in ["base_baja", "base_alta", "nebula", "brillo_banda", "estrellas", "abajo"]:
		mat.set_shader_parameter(k, paleta[k])
	var cielo := Sky.new()
	cielo.sky_material = mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = paleta.ambiente
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.3
	env.glow_enabled = true
	env.glow_intensity = 1.3
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = paleta.niebla
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	if gen:
		gen.aclarar(env)


func _plataforma() -> void:
	var sh := Shader.new()
	sh.code = LADRILLOS
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ladrillo", paleta.ladrillo)
	mat.set_shader_parameter("junta", paleta.junta)
	mat.set_shader_parameter("oro", paleta.acento)
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio * 0.82
	cil.height = 1.6
	cil.radial_segments = 48
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.material_override = mat
	mi.position = Vector3(0, -0.8, 0)
	add_child(mi)
	var sb := StaticBody3D.new()
	add_child(sb)
	sb.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = radio
	f.height = 1.0
	cs.shape = f
	sb.add_child(cs)
	var oro := StandardMaterial3D.new()
	oro.albedo_color = paleta.acento
	oro.emission_enabled = true
	oro.emission = paleta.acento
	oro.emission_energy_multiplier = 1.4
	var tor := TorusMesh.new()
	tor.inner_radius = 6.4
	tor.outer_radius = 6.5
	tor.rings = 96
	tor.ring_segments = 6
	var anillo := MeshInstance3D.new()
	anillo.mesh = tor
	anillo.material_override = oro
	anillo.position = Vector3(0, 0.01, 0)
	anillo.scale = Vector3(1, 0.12, 1)
	add_child(anillo)


func _ciudad() -> void:
	var sh := Shader.new()
	sh.code = CIUDAD
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("color", paleta.ciudad)
	var q := PlaneMesh.new()
	q.size = Vector2(700, 700)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = Vector3(0, -45, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _flotantes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paleta.ladrillo
	mat.roughness = 0.9
	for k in 34:
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 0.22, 0.45) * rng.randf_range(0.7, 1.6)
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = mat
		var a := rng.randf() * TAU
		var r := rng.randf_range(radio + 1.0, radio + 9.0)
		var p := Vector3(cos(a) * r, rng.randf_range(-4.0, 3.0), sin(a) * r)
		mi.position = p
		mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		add_child(mi)
		flotantes.append(mi)
		bases.append(p)


func _luces() -> void:
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var l := OmniLight3D.new()
		l.light_color = paleta.luz
		l.light_energy = 2.2
		l.omni_range = 9.0
		l.position = Vector3(cos(a) * 6.5, 0.6, sin(a) * 6.5)
		add_child(l)
	var arriba := OmniLight3D.new()
	arriba.light_color = paleta.luz_arriba
	arriba.light_energy = 1.8
	arriba.omni_range = 22.0
	arriba.position = Vector3(0, 9.0, 0)
	add_child(arriba)


func _process(delta: float) -> void:
	t += delta
	for k in flotantes.size():
		var n := flotantes[k]
		n.position = bases[k] + Vector3(0, sin(t * 0.6 + k) * 0.35, 0)
		n.rotate_y(delta * 0.15)


func entrar(pj: Node3D, e: Node) -> void:
	activa = true
	jugador = pj
	combate_nodo = e
	cuerpo = e.get_parent() as Node3D
	pos_pj = pj.global_transform
	if cuerpo:
		pos_e = cuerpo.global_transform
	var tr = get_node_or_null("/root/Transicion")
	if tr:
		await tr.cubrir(0.3)
	pj.global_position = global_position + Vector3(0, 0.1, 4.5)
	if cuerpo:
		cuerpo.global_position = global_position + Vector3(0, 0.02, -4.5)
		cuerpo.global_position.y += _alto_pies(cuerpo)
	if gen:
		gen.cambiar_entorno(env)
		gen.usar_limites(Rect2(global_position.x - 18.0, global_position.z - 18.0, 36.0, 36.0), 14.0)
	if tr:
		await tr.descubrir(0.35)


func salir() -> void:
	var tr = get_node_or_null("/root/Transicion")
	if tr:
		await tr.cubrir(0.3)
	if is_instance_valid(jugador):
		jugador.global_transform = pos_pj
	var vivo: bool = is_instance_valid(combate_nodo) and not combate_nodo.get("vencido")
	if vivo and is_instance_valid(cuerpo):
		cuerpo.global_transform = pos_e
	if gen:
		gen.cambiar_entorno(gen.entorno_piso)
		gen.restaurar_limites()
	activa = false
	if tr:
		await tr.descubrir(0.4)


func _alto_pies(n: Node3D) -> float:
	var bajo := INF
	for c in n.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if cs.shape == null or cs.disabled:
			continue
		var mitad := 0.0
		var sh := cs.shape
		if sh is CapsuleShape3D:
			mitad = (sh as CapsuleShape3D).height * 0.5
		elif sh is CylinderShape3D:
			mitad = (sh as CylinderShape3D).height * 0.5
		elif sh is BoxShape3D:
			mitad = (sh as BoxShape3D).size.y * 0.5
		elif sh is SphereShape3D:
			mitad = (sh as SphereShape3D).radius
		else:
			continue
		var y := cs.global_position.y - mitad * cs.global_transform.basis.get_scale().y
		bajo = minf(bajo, y)
	if bajo == INF:
		return 0.0
	return maxf(n.global_position.y - bajo, 0.0)
