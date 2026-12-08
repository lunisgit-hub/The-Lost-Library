class_name EscarabajoTinta
extends CharacterBody3D
# Escarabajo de tinta: enemigo del piso con IA propia y animación procedural.
#
# IA (exploración), máquina de estados:
#   PATRULLAR -> ve a Velam -> ALERTA (se detiene, brillan los ojos)
#   ALERTA -> PERSEGUIR (corre hacia Velam mientras lo vea)
#   PERSEGUIR -> lo pierde -> BUSCAR (va a donde lo vio por última vez y mira)
#   BUSCAR -> no lo encuentra -> VOLVER (regresa a su puesto) -> PATRULLAR
# El combate empieza solo: enemigo_combate.gd (hijo "Combate") lo detecta al
# acercarse. Mientras se pelea, el combate le apaga esta IA.
#
# Animación procedural: no trae esqueleto, así que todo se mueve por código.
#  - Un AnimationPlayer con animaciones creadas por código (idle, Walking,
#    attack-melee-right, hit, die): combate_manager.gd las usa por su nombre.
#  - Encima, una capa viva cada cuadro: respiración y balanceo al caminar.
#  - Al recibir daño: destello violeta, salpicadura de tinta y temblor.

enum Estado { PATRULLAR, ALERTA, PERSEGUIR, BUSCAR, VOLVER }

@export_group("Movimiento")
@export var rapidez_patrulla := 1.2
@export var rapidez_persecucion := 3.0
@export var giro := 8.0                       # qué tan rápido gira hacia donde va
@export var radio_patrulla := 3.0             # da vueltas alrededor de su puesto
@export var espera_patrulla := 1.2
@export_group("Sentidos")
@export var rango_vision := 7.0
@export_range(30, 360) var angulo_vision := 140.0
@export var rango_olvido := 10.0              # más lejos que esto deja de perseguir
@export var tiempo_alerta := 0.6
@export var tiempo_buscar := 2.5
@export_group("Aspecto")
@export var tamano := 1.8                     # 1.8 = normal; el guardián usa más
@export_range(-180, 180) var tono := 0.0      # gira el color: 0 = morado, 120 = ámbar, -120 = verde...
@export_range(0, 60) var inclinacion := 35.0  # echa el caparazón atrás para que la cámara cenital vea su cara
@export var color_tinta := Color(0.62, 0.22, 0.92)

var estado := Estado.PATRULLAR
var puesto := Vector3.ZERO
var destino := Vector3.ZERO
var ultimo_visto := Vector3.ZERO
var reloj := 0.0
var detenido := false
var jugador: Node3D
var t := 0.0
var vida_previa := -1

@onready var cuerpo: Node3D = $Cuerpo           # lo mueve el AnimationPlayer
@onready var capa: Node3D = $Cuerpo/Capa        # lo mueve el código cada cuadro
@onready var malla: MeshInstance3D = $Cuerpo/Capa/Malla
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var ojos: OmniLight3D = get_node_or_null("Cuerpo/Capa/Ojos")
@onready var combate: Node = get_node_or_null("Combate")

var destello: StandardMaterial3D
var tinta: CPUParticles3D


func _ready() -> void:
	add_to_group("enemigos")
	puesto = global_position
	destino = puesto
	jugador = get_tree().get_first_node_in_group("jugador")
	scale = Vector3.ONE * tamano
	if not is_zero_approx(tono):
		_recolorear()
	_crear_animaciones()
	_crear_efectos()
	# Sigue vivo aunque el mundo esté en pausa (el combate pausa el árbol), para
	# que respire y reaccione en la pelea. La IA sí se detiene en pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if anim != null and anim.has_animation("idle"):
		anim.play("idle")
	_elegir_destino()


# ------------------------------------------------------------------ IA

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return                                 # menú de pausa, trivia o combate
	if not is_on_floor():
		velocity += get_gravity() * delta
	reloj = maxf(reloj - delta, 0.0)
	var ve := _lo_ve()
	if ve and jugador != null:
		ultimo_visto = jugador.global_position
	var nuevo := _decidir(ve)
	if nuevo != estado:
		_entrar(nuevo)
	match estado:
		Estado.PATRULLAR:
			if _ir_a(destino, rapidez_patrulla, delta) and reloj <= 0.0:
				reloj = espera_patrulla
				_elegir_destino()
		Estado.ALERTA:
			_frenar(delta)
			if jugador != null:
				_mirar_a(jugador.global_position, delta)
		Estado.PERSEGUIR:
			if jugador != null:
				_ir_a(jugador.global_position, rapidez_persecucion, delta)
		Estado.BUSCAR:
			if _ir_a(ultimo_visto, rapidez_patrulla * 1.3, delta):
				rotate_y(delta * 2.5)             # mira alrededor
		Estado.VOLVER:
			_ir_a(puesto, rapidez_patrulla, delta)
	move_and_slide()


func _decidir(ve: bool) -> Estado:
	if detenido or _enfriado():
		return Estado.VOLVER if global_position.distance_to(puesto) > 0.6 else Estado.PATRULLAR
	match estado:
		Estado.PATRULLAR, Estado.VOLVER:
			if ve:
				return Estado.ALERTA
			if estado == Estado.VOLVER and global_position.distance_to(puesto) < 0.6:
				return Estado.PATRULLAR
		Estado.ALERTA:
			if reloj <= 0.0:
				return Estado.PERSEGUIR if ve else Estado.BUSCAR
		Estado.PERSEGUIR:
			if not ve or jugador == null or _distancia(jugador.global_position) > rango_olvido:
				return Estado.BUSCAR
		Estado.BUSCAR:
			if ve:
				return Estado.PERSEGUIR
			if reloj <= 0.0:
				return Estado.VOLVER
	return estado


func _entrar(nuevo: Estado) -> void:
	estado = nuevo
	match estado:
		Estado.ALERTA:
			reloj = tiempo_alerta
			_brillo_ojos(4.0)
			_temblor(0.12, 0.25)
		Estado.PERSEGUIR:
			_brillo_ojos(2.5)
		Estado.BUSCAR:
			reloj = tiempo_buscar + 2.0
			_brillo_ojos(1.2)
		Estado.VOLVER, Estado.PATRULLAR:
			_brillo_ojos(0.6)
	print(name, " -> ", Estado.keys()[estado])


func _lo_ve() -> bool:
	if jugador == null or detenido:
		return false
	var hacia := jugador.global_position - global_position
	hacia.y = 0.0
	var d := hacia.length()
	if d > rango_vision:
		return false
	# Cono de visión hacia adelante (-Z). Muy cerca lo siente aunque esté detrás.
	var frente := -global_basis.z
	frente.y = 0.0
	if d > 1.5 and rad_to_deg(frente.normalized().angle_to(hacia.normalized())) > angulo_vision / 2.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 0.8 * tamano, 0),
		jugador.global_position + Vector3(0, 1.0, 0)
	)
	q.exclude = [get_rid()]
	var golpe := get_world_3d().direct_space_state.intersect_ray(q)
	return golpe.is_empty() or golpe.collider == jugador


func _enfriado() -> bool:
	return combate != null and combate.get("enfriado") == true


func detener_persecucion() -> void:
	detenido = true


func _elegir_destino() -> void:
	var a := randf() * TAU
	destino = puesto + Vector3(cos(a), 0, sin(a)) * randf_range(radio_patrulla * 0.4, radio_patrulla)


func _ir_a(p: Vector3, rapidez: float, delta: float) -> bool:
	var hacia := p - global_position
	hacia.y = 0.0
	if hacia.length() < 0.4:
		_frenar(delta)
		return true
	var dir := hacia.normalized()
	velocity.x = move_toward(velocity.x, dir.x * rapidez, rapidez * 6.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * rapidez, rapidez * 6.0 * delta)
	_mirar_a(p, delta)
	return false


func _frenar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


func _mirar_a(p: Vector3, delta: float) -> void:
	var hacia := p - global_position
	hacia.y = 0.0
	if hacia.length() < 0.05:
		return
	var meta := atan2(-hacia.x, -hacia.z)
	rotation.y = lerp_angle(rotation.y, meta, 1.0 - exp(-giro * delta))


func _distancia(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


# ------------------------------------------------------------------ capa viva

func _process(delta: float) -> void:
	t += delta
	var rapidez := Vector2(velocity.x, velocity.z).length()
	var paso := clampf(rapidez / rapidez_persecucion, 0.0, 1.0)
	# Respira quieto; al correr rebota y se balancea de lado a lado.
	var resp := sin(t * 2.2) * 0.025 * (1.0 - paso)
	var rebote := absf(sin(t * 13.0)) * 0.07 * paso
	capa.rotation.z = sin(t * 13.0) * deg_to_rad(6.0) * paso
	capa.rotation.x = deg_to_rad(inclinacion - 14.0 * paso)   # al correr se agacha hacia adelante
	capa.scale = Vector3(1.0 + resp * 0.8, 1.0 - resp * 0.8, 1.0 + resp * 0.8)
	# Al inclinarse gira sobre las patas: se levanta lo justo para no hundirse en el piso.
	capa.position.y = _alzar() + resp + rebote
	# Cambia entre quieto y caminar según se mueva (fuera del combate).
	if not get_tree().paused and anim != null:
		var quiere := "Walking" if rapidez > 0.3 else "idle"
		if anim.current_animation in ["idle", "Walking"] and anim.current_animation != quiere:
			anim.play(quiere, 0.2, 1.0 + paso * 0.6)
	_vigilar_golpes()


# Cuánto hay que subir la capa para que el punto más bajo de la malla, ya
# girada, quede justo sobre el piso (y = 0).
# Puntos que pueden quedar más abajo con cualquier inclinación posible. Se
# calculan una sola vez por malla (todos los escarabajos la comparten).
static var _extremos_por_malla := {}

func _extremos() -> PackedVector3Array:
	if malla == null or malla.mesh == null:
		return PackedVector3Array()
	var clave := malla.mesh.get_rid().get_id() * 31 + hash(malla.transform)
	if _extremos_por_malla.has(clave):
		return _extremos_por_malla[clave]
	var v: PackedVector3Array = malla.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var puntos := PackedVector3Array()
	for i in v.size():
		puntos.append(malla.transform * v[i])
	var elegidos := {}
	# Para cada giro posible (adelante/atrás y de lado), el vértice más bajo.
	for gx in range(-45, 70, 5):
		for gz in range(-15, 20, 5):
			var abajo := Basis.from_euler(Vector3(deg_to_rad(gx), 0, deg_to_rad(gz))).inverse() * Vector3.DOWN
			var mejor := 0
			var mejor_d := -INF
			for i in puntos.size():
				var d := puntos[i].dot(abajo)
				if d > mejor_d:
					mejor_d = d
					mejor = i
			elegidos[mejor] = true
	var res := PackedVector3Array()
	for i in elegidos:
		res.append(puntos[i])
	_extremos_por_malla[clave] = res
	return res


func _alzar() -> float:
	var extremos := _extremos()
	if extremos.is_empty():
		return 0.0
	var xf_giro := Basis.from_euler(capa.rotation) * Basis.from_scale(capa.scale)
	var minimo := INF
	for p in extremos:
		minimo = minf(minimo, (xf_giro * p).y)
	return -minimo


# Detecta el daño del combate mirando la vida del TurnoEnemigo.
func _vigilar_golpes() -> void:
	if combate == null or combate.get("turno") == null:
		return
	var v: int = combate.turno.vida
	if vida_previa >= 0 and v < vida_previa:
		golpeado(v <= 0)
	vida_previa = v


# ------------------------------------------------------------------ efectos

# Otro color con la misma textura (shader de giro de tono). Los ojos y la tinta
# toman el mismo tono para que todo combine.
func _recolorear() -> void:
	if malla == null or malla.mesh == null:
		return
	var original := malla.mesh.surface_get_material(0) as StandardMaterial3D
	var sm := ShaderMaterial.new()
	sm.shader = load("res://recolor_tono.gdshader")
	if original == null:
		original = malla.get_active_material(0) as StandardMaterial3D
	if original:
		if original.albedo_texture:
			sm.set_shader_parameter("textura_color", original.albedo_texture)
		if original.normal_enabled and original.normal_texture:
			sm.set_shader_parameter("textura_normal", original.normal_texture)
			sm.set_shader_parameter("usar_normal", true)
		sm.set_shader_parameter("rugosidad", original.roughness)
	sm.set_shader_parameter("giro_tono", tono)
	sm.set_shader_parameter("saturacion", 1.15)
	malla.set_surface_override_material(0, sm)
	var h := fposmod(color_tinta.h + tono / 360.0, 1.0)
	color_tinta = Color.from_hsv(h, color_tinta.s, color_tinta.v)
	if ojos != null:
		ojos.light_color = Color.from_hsv(h, 0.65, 1.0)


func golpeado(muere := false) -> void:
	if destello != null:
		destello.albedo_color.a = 0.85
		var tw := create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
		tw.tween_property(destello, "albedo_color:a", 0.0, 0.35)
	if tinta != null:
		tinta.amount = 60 if muere else 26
		tinta.restart()
	_temblor(0.18 if muere else 0.1, 0.3)
	if not muere and anim != null and anim.has_animation("hit") and anim.current_animation != "attack-melee-right":
		anim.play("hit", 0.05)
		anim.queue("idle")


func _temblor(fuerza: float, dur: float) -> void:
	if malla == null:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(malla, "position", Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * fuerza, dur / 6.0)
	tw.tween_property(malla, "position", Vector3.ZERO, dur / 6.0)


func _brillo_ojos(e: float) -> void:
	if ojos != null:
		create_tween().tween_property(ojos, "light_energy", e, 0.25)


func _crear_efectos() -> void:
	destello = StandardMaterial3D.new()
	destello.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	destello.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	destello.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	destello.albedo_color = Color(color_tinta.lightened(0.35), 0.0)
	if malla != null:
		malla.material_overlay = destello

	tinta = CPUParticles3D.new()
	tinta.process_mode = Node.PROCESS_MODE_ALWAYS
	tinta.emitting = false
	tinta.one_shot = true
	tinta.explosiveness = 0.95
	tinta.lifetime = 0.7
	tinta.direction = Vector3.UP
	tinta.spread = 75.0
	tinta.initial_velocity_min = 2.0
	tinta.initial_velocity_max = 4.5
	tinta.gravity = Vector3(0, -9.8, 0)
	tinta.scale_amount_min = 0.5
	tinta.scale_amount_max = 1.2
	var gota := SphereMesh.new()
	gota.radius = 0.05
	gota.height = 0.1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color_tinta.darkened(0.2)
	gota.material = m
	tinta.mesh = gota
	tinta.position = Vector3(0, 0.7, 0)
	add_child(tinta)


# Animaciones hechas por código sobre el nodo "Cuerpo" (posición, giro, escala).
func _crear_animaciones() -> void:
	if anim == null:
		return
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _anim(2.0, true, [
		[0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ONE],
		[1.0, Vector3(0, 0.03, 0), Vector3(0, 0, 2), Vector3(1.02, 0.98, 1.02)],
		[2.0, Vector3.ZERO, Vector3.ZERO, Vector3.ONE]]))
	lib.add_animation("Walking", _anim(0.5, true, [
		[0.0, Vector3.ZERO, Vector3(6, 0, -4), Vector3.ONE],
		[0.25, Vector3(0, 0.06, 0), Vector3(6, 0, 4), Vector3(0.98, 1.03, 0.98)],
		[0.5, Vector3.ZERO, Vector3(6, 0, -4), Vector3.ONE]]))
	# Se echa atrás (aviso) y embiste hacia adelante (-Z).
	lib.add_animation("attack-melee-right", _anim(0.75, false, [
		[0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ONE],
		[0.3, Vector3(0, 0.12, 0.3), Vector3(-22, 0, 0), Vector3(1.05, 1.08, 1.05)],
		[0.42, Vector3(0, -0.02, -0.7), Vector3(20, 0, 0), Vector3(1.1, 0.88, 1.1)],
		[0.75, Vector3.ZERO, Vector3.ZERO, Vector3.ONE]]))
	lib.add_animation("hit", _anim(0.35, false, [
		[0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ONE],
		[0.08, Vector3(0, 0.05, 0.3), Vector3(-14, 0, 6), Vector3(1.08, 0.92, 1.08)],
		[0.35, Vector3.ZERO, Vector3.ZERO, Vector3.ONE]]))
	# Se retuerce y se aplasta en un charco.
	lib.add_animation("die", _anim(1.2, false, [
		[0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ONE],
		[0.3, Vector3(0, 0.15, 0.1), Vector3(-10, 0, 18), Vector3(1.1, 1.1, 1.1)],
		[1.2, Vector3(0, -0.25, 0), Vector3(0, 0, -25), Vector3(1.35, 0.12, 1.35)]]))
	anim.add_animation_library("", lib)


# claves: [tiempo, posición, giro en grados, escala]
func _anim(largo: float, bucle: bool, claves: Array) -> Animation:
	var a := Animation.new()
	a.length = largo
	a.loop_mode = Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE
	var tp := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tp, "Cuerpo:position")
	var tr_rot := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr_rot, "Cuerpo:rotation")
	var ts := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(ts, "Cuerpo:scale")
	for c in claves:
		a.track_insert_key(tp, c[0], c[1])
		a.track_insert_key(tr_rot, c[0], Vector3(deg_to_rad(c[2].x), deg_to_rad(c[2].y), deg_to_rad(c[2].z)))
		a.track_insert_key(ts, c[0], c[3])
	for tr_i in [tp, tr_rot, ts]:
		a.track_set_interpolation_type(tr_i, Animation.INTERPOLATION_CUBIC)
	return a
