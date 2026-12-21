extends Node
const NAMES = ["martin","diesel","electric","maglev","hyper","tranvia","rosa","mina"]
const ARRIVAL = ["sants","cornella","escuela","avis","yayos","prima"]
const NEW_CLIPS = ["martin","tope","cornella","escuela","paradas","electricos","ave","iryo","rodalies","miranda","izquierda","derecha","vias","nom_co","nom_es","nom_sa","basilica","tranvia","horn5","biela0","biela1","tunel","cumbre","avis","yayos","prima","nom_av","nom_ya","nom_pr","camino2","camino3","rosa","horn6"]
const WHISTLES=["horn0","horn_india","horn_mataro","horn_mallard","horn_d51","horn_big"]
const ELECTRIC_HORNS=["horn_ave","horn_iryo","horn2"]
const WORLD_CLIPS=["vapor","india","mataro","mallard","d51","bigboy","mina","vagones","viajeros","carbon","puerto_carga","carga","troncos","cisterna","ponvia","freno","horn7"]
var horn := AudioStreamPlayer.new()
var brake := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var intro := AudioStreamPlayer.new()
const FORMATS=["mp3","ogg","wav"]
const COVER_TRACK="res://audio/portada.mp3"
var intro_format:=""
var intro_started:=false
var intro_folder:="user://musica"
var channels := []
var clips := {}
var muted := false
var speech := true
var index := 0

func _exit_tree():
	silence()

func _ready():
	add_child(voice)
	add_child(horn)
	add_child(brake)
	# Don't expand a long MP3 into one large Web Audio sample on the title screen.
	if OS.has_feature("web"): intro.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	add_child(intro)
	voice.volume_db=-1
	for i in 9:
		var s=AudioStreamPlayer.new()
		add_child(s)
		channels.append(s)
	for id in WORLD_CLIPS + WHISTLES.slice(1) + ELECTRIC_HORNS.slice(0,2) + NEW_CLIPS + ["luz","gas","camino","presiona","click","chuff","dieselmotor","wood","bounce","klink","puff","reward","jingle","horn0","horn1","horn2","horn3","horn4","steam","diesel","electric","maglev","hyper","sants","ready","repair","fuerza","taller","garage","bravo","tibidabo","inicio","puerto","tren"]:
		clips[id]=load("res://audio/"+id+".wav")

func say(id):
	if speech and not muted:
		voice.stream=clips[id]
		voice.play()

func fx(id,db=-10.0,pitch=1.0):
	if muted: return
	var s=channels[index]
	index=(index+1)%channels.size()
	s.stream=clips[id]
	s.pitch_scale=pitch
	s.volume_db=db
	s.play()

# A second button press restarts a single whistle instead of layering loud sounds.
func honk(id:String,db:float=-5):
	if muted: return
	horn.stream=clips[id]
	horn.volume_db=db
	horn.play()

func brake_from_top():
	if muted: return
	brake.stream=clips.freno
	brake.volume_db=-9
	brake.play()

func silence():
	horn.stop()
	brake.stop()
	intro.stop()
	voice.stop()
	for s in channels: s.stop()

func read_song(path:String) -> AudioStream:
	if not FileAccess.file_exists(path): return null
	var song:AudioStream
	match path.get_extension().to_lower():
		"mp3": song=AudioStreamMP3.load_from_file(path)
		"ogg": song=AudioStreamOggVorbis.load_from_file(path)
		"wav": song=AudioStreamWAV.load_from_file(path)
	if song==null or song.get_length()<=0: return null
	if song is AudioStreamWAV: song.loop_mode=AudioStreamWAV.LOOP_DISABLED
	else: song.loop=false
	return song

func import_song(path:String) -> bool:
	var ext=path.get_extension().to_lower()
	if ext not in FORMATS or read_song(path)==null: return false
	var folder=ProjectSettings.globalize_path(intro_folder)
	if DirAccess.make_dir_recursive_absolute(folder)!=OK: return false
	var target=folder.path_join("portada."+ext)
	if path!=target:
		if DirAccess.copy_absolute(path,target+".part")!=OK: return false
		if DirAccess.rename_absolute(target+".part",target)!=OK: return false
	intro_format=ext
	return true

func start_intro():
	if intro_started: return
	intro_started=true
	if muted: return
	var song:AudioStream
	if intro_format in FORMATS:
		song=read_song(intro_folder.path_join("portada."+intro_format))
	# Optional local edition. Only load the track if the player needs it.
	if not song and ResourceLoader.exists(COVER_TRACK):
		song=load(COVER_TRACK)
		if song is AudioStreamMP3: song.loop=false
	intro.stream=song if song!=null else clips.jingle
	intro.volume_db=-14 if song!=null else -19
	intro.play()

func finish_intro():
	if not intro.playing: return
	var fade=create_tween()
	fade.tween_property(intro,"volume_db",-58.0,.32)
	fade.tween_callback(intro.stop)
