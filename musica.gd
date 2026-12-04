extends Node

@export var volumen_db := -6.0
@export var fundido := 1.5

var pistas := {
	"menu": "res://sonidos/Clair Obscur Expedition 33 Alicia [Official Music Video].mp3",
	"explorar": "res://audio/musica/lobby.mp3",
	"explorar_a": "res://audio/musica/menu_greenpath.mp3",     # Sendero Verde: ambiente de la zona A
	"jefe": "res://sonidos/Clair Obscur Expedition 33 (Original Soundtrack) 127 - Paintress.mp3",
	"combate": "res://audio/Clair Obscur Expedition 33 (Original Soundtrack) 66 - Forgotten Battlefield - Dualliste.mp3",
	"caballero": "res://sonidos/Une vie à t'aimer.mp3",
}
# Pistas que solo suenan en un tramo y lo repiten (segundos de la canción).
# Las que no están aquí suenan completas en bucle.
var tramos := {
	"combate": Vector2(288.0, 334.0),     # Forgotten Battlefield, 4:48 a 5:34
	"caballero": Vector2(69.0, 143.0),    # Une vie à t'aimer, 1:09 a 2:23 (el coro)
	"jefe": Vector2(294.0, 360.0),        # Paintress, 4:54 a 6:00
}
# Escenas que usan otra música al explorar (si no están, suena "explorar").
var explorar_por_escena := {
	"res://piso_a.tscn": "explorar_a",
	"res://zona_a.tscn": "explorar_a",
}
@export var fundido_tramo := 0.6                     # fundido al volver al inicio del tramo
var combate_por_piso := {}
var volviendo := false
var reproductores: Array[AudioStreamPlayer] = []
var activo := 0
var actual := ""
var tw: Tween
var cache := {}


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var r := AudioStreamPlayer.new()
		r.volume_db = -80.0
		add_child(r)
		reproductores.append(r)


func _process(_delta):
	var deseada := _pista_deseada()
	if deseada != "" and deseada != actual:
		_cambiar(deseada)
	_repetir_tramo()


# Si la pista tiene tramo, al llegar al final se funde y vuelve a su inicio.
func _repetir_tramo():
	if not tramos.has(actual) or volviendo:
		return
	var tramo: Vector2 = tramos[actual]
	var r := reproductores[activo]
	if r.playing and r.get_playback_position() >= tramo.y - fundido_tramo:
		volviendo = true
		var t := create_tween()
		t.tween_property(r, "volume_db", -40.0, fundido_tramo)
		t.tween_callback(func(): r.seek(tramo.x))
		t.tween_property(r, "volume_db", volumen_db, fundido_tramo)
		t.tween_callback(func(): volviendo = false)


func _pista_deseada() -> String:
	var escena := get_tree().current_scene
	if escena == null:
		return ""
	if escena.scene_file_path == "res://menu.tscn" or escena.scene_file_path == "res://final.tscn":
		return "menu"
	var combate = get_tree().get_first_node_in_group("combate")
	if combate != null and combate.get("fase") != 0:
		if combate.get("es_jefe") == true:
			return "jefe"
		# Música de combate por piso: agrega la pista en "pistas" y el piso aquí,
		# p. ej. "res://piso_b.tscn": "combate_b". Si el piso no está, suena la de E33.
		var e = combate.get("enemigo")
		if e != null and is_instance_valid(e) and e.get("tarjeta") == 2:
			return "caballero"
		return combate_por_piso.get(escena.scene_file_path, "combate")
	return explorar_por_escena.get(escena.scene_file_path, "explorar")


func _cambiar(nombre: String):
	actual = nombre
	if tw:
		tw.kill()
	var viejo := reproductores[activo]
	activo = 1 - activo
	var nuevo := reproductores[activo]
	if not cache.has(nombre):
		cache[nombre] = load(pistas[nombre])
	var pista = cache[nombre]
	if pista is AudioStreamMP3:
		pista.loop = not tramos.has(nombre)    # las de tramo repiten solo su parte
	nuevo.stream = pista
	nuevo.volume_db = -40.0
	volviendo = false
	nuevo.play(tramos[nombre].x if tramos.has(nombre) else 0.0)
	tw = create_tween().set_parallel()
	tw.tween_property(nuevo, "volume_db", volumen_db, fundido)
	tw.tween_property(viejo, "volume_db", -80.0, fundido)
	tw.chain().tween_callback(viejo.stop)
