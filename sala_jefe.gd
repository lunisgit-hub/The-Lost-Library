extends Node3D

var gen
var util
var env: Environment
var cielo_mat: ShaderMaterial
var rayo_luz: DirectionalLight3D
var activa := false
var salida_abierta := false
var reloj_rayo := 4.0
var radio := 22.0
var azar := RandomNumberGenerator.new()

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
	float t = TIME * 0.025;
	float n1 = fbm(d * 2.0 + vec3(t, 0.0, t * 0.6));
	float n2 = fbm(d * 5.5 - vec3(0.0, t * 2.0, t));
	float nube = smoothstep(0.38, 0.78, n1 * 0.75 + n2 * 0.4);
	vec3 claro = vec3(0.66, 0.67, 0.69);
	vec3 oscuro = vec3(0.07, 0.075, 0.08);
	vec3 col = mix(claro, oscuro, nube);
	float columnas = smoothstep(0.55, 0.8, fbm(vec3(d.x * 3.0, d.y * 0.6, d.z * 3.0) + vec3(4.0, -t, 2.0)));
	col = mix(col, oscuro * 0.6, columnas * (1.0 - smoothstep(0.0, 0.55, d.y)) * 0.85);
	float horizonte = 1.0 - smoothstep(0.0, 0.3, abs(d.y));
	col = mix(col, vec3(0.6, 0.6, 0.62), horizonte * 0.55);
	col += vec3(0.85, 0.88, 1.0) * relampago * (1.0 - nube * 0.5);
	COLOR = col;
}
"""

const GRIETAS = """
shader_type spatial;
uniform vec3 piedra : source_color = vec3(0.43, 0.43, 0.44);
uniform vec3 grieta : source_color = vec3(0.025, 0.025, 0.03);
uniform float escala = 0.42;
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
	float cr = 1.0 - smoothstep(0.025, 0.08, borde);
	float tono = 0.72 + 0.38 * h2(celda).x;
	float bulto = smoothstep(0.0, 0.5, borde);
	vec3 c = piedra * tono * (0.7 + 0.4 * bulto);
	ALBEDO = mix(c, grieta, cr);
	ROUGHNESS = mix(0.5, 1.0, cr);
	SPECULAR = 0.45;
}
"""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	azar.randomize()
	_entorno()
	_suelo()
	_muros()
	_ceniza()
	_jefe()


func _entorno() -> void:
	var sh := Shader.new()
	sh.code = CIELO % RUIDO
	cielo_mat = ShaderMaterial.new()
	cielo_mat.shader = sh
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.56, 0.58)
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.53, 0.55)
	env.fog_light_energy = 1.0
	env.fog_density = 0.022
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 0.15
	rayo_luz = DirectionalLight3D.new()
	rayo_luz.light_color = Color(0.85, 0.88, 0.95)
	rayo_luz.light_energy = 0.0
	rayo_luz.rotation = Vector3(deg_to_rad(-60), deg_to_rad(30), 0)
	add_child(rayo_luz)
	var tenue := DirectionalLight3D.new()
	tenue.light_color = Color(0.75, 0.76, 0.8)
	tenue.light_energy = 0.45
	tenue.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-140), 0)
	tenue.shadow_enabled = true
	add_child(tenue)


func _suelo() -> void:
	var sh := Shader.new()
	sh.code = GRIETAS
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var q := PlaneMesh.new()
	q.size = Vector2(320, 320)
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


func _muros() -> void:
	var n := 44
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


func _ceniza() -> void:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(radio + 6.0, 5.0, radio + 6.0)
	p.direction = Vector3(1, -0.2, 0.3)
	p.spread = 30.0
	p.gravity = Vector3(0.4, -0.15, 0.1)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.0
	var s := SphereMesh.new()
	s.radius = 0.03
	s.height = 0.06
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.8, 0.82, 0.7)
	s.material = m
	p.mesh = s
	p.position = Vector3(0, 5.0, 0)
	add_child(p)


func _jefe() -> void:
	if util == null:
		return
	var antes = util.get("raiz")
	util.set("raiz", self)
	util.set("centro_arena", Vector3.ZERO)
	util.call("crear_jefe")
	util.set("raiz", antes)


func entrar(pj: Node3D) -> void:
	var tr = get_node_or_null("/root/Transicion")
	if tr:
		await tr.cubrir(0.7)
	var pos := global_position + Vector3(0, 0.1, 15.0)
	pj.global_position = pos
	var salud := pj.get_node_or_null("Salud")
	if salud:
		salud.set("punto", pos)
	if gen:
		gen.cambiar_entorno(env)
		gen.usar_limites(Rect2(global_position.x - radio - 4.0, global_position.z - radio - 4.0, radio * 2.0 + 8.0, radio * 2.0 + 8.0), 20.0)
	activa = true
	reloj_rayo = 1.5
	var n := _fortalecer()
	if tr:
		await tr.descubrir(1.2)
	if n > 0:
		_aviso_fuerza(n)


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
	var p := Vector3(0, 0, -17.0)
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
