extends Node

@export var volumen_db := -6.0
@export var fundido := 1.5

var pistas := {
	"menu": "res://audio/musica/menu_greenpath.mp3",
	"explorar": "res://audio/musica/lobby.mp3",
	"jefe": "res://audio/musica/jefe_pure_vessel.mp3",
	"combate": "res://audio/Clair Obscur Expedition 33 (Original Soundtrack) 66 - Forgotten Battlefield - Dualliste.mp3",
}
# Pistas que solo suenan en un tramo y lo repiten (segundos de la canción).
# Combate: el clímax del coro. Otra buena parte: Vector2(114.0, 138.0) (1:54 a 2:18).
@export var tramo_combate := Vector2(288.0, 334.0)   # 4:48 a 5:34
@export var fundido_tramo := 0.6                     # fundido al volver al inicio del tramo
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
	if actual != "combate" or volviendo:
		return
	var r := reproductores[activo]
	if r.playing and r.get_playback_position() >= tramo_combate.y - fundido_tramo:
		volviendo = true
		var t := create_tween()
		t.tween_property(r, "volume_db", -40.0, fundido_tramo)
		t.tween_callback(func(): r.seek(tramo_combate.x))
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
		return "jefe" if combate.get("es_jefe") == true else "combate"
	return "explorar"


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
		pista.loop = nombre != "combate"    # el combate repite solo su tramo
	nuevo.stream = pista
	nuevo.volume_db = -40.0
	volviendo = false
	nuevo.play(tramo_combate.x if nombre == "combate" else 0.0)
	tw = create_tween().set_parallel()
	tw.tween_property(nuevo, "volume_db", volumen_db, fundido)
	tw.tween_property(viejo, "volume_db", -80.0, fundido)
	tw.chain().tween_callback(viejo.stop)
