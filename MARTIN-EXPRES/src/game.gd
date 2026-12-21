extends "res://src/screens.gd"

var save_store=preload("res://src/save_store.gd").new()
var save_name:="user://mis_maquetas_06.json"
var legacy_save:="user://mis_maquetas.json"
const RATES=[0.0,1.22,2.1,3.0,4.0,5.25]
var depot_back:=TITLE
var pending:=""
var no_save:=false
var last_press:=INVALID
var handle_pointer:=false
var launch_target:=0.0
var station_pause:=0.0
var game_ready:=false
var closing:=false
var restore_engine:=-1
var speech_delay:=0.0
var pending_speech:=""
var pending_cell:=INVALID
var fast_call:=0.0
var speech_hold:=0.0
var waiting_stops:=[]
var pending_tunnel:=false
var inside_tunnel:=false
var crank:=0
var arc_clock:=.0
var reach_speed:=false
var web_song_callback
var web_restart_callback

func _ready():
	Engine.max_fps=60
	OS.low_processor_usage_mode=true
	init_style()
	add_child(snd)
	for i in 3:
		board.preset(i)
		layouts.append(board.encode())
	if not no_save: load_player()
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		save_warning="El navegador solo guardará esta partida hasta cerrar la pestaña."
		no_save=true
	board.restore(layouts[slot])
	depot_choice=train
	get_tree().auto_accept_quit=false
	game_ready=true
	if not no_save:
		snd.start_intro()
		snd.say("inicio")

func load_player():
	# Import the 0.5 layout once. Never open the earlier file for writing.
	var source=save_name
	if not FileAccess.file_exists(save_name) and not FileAccess.file_exists(save_name+".bak") and save_name!=legacy_save:
		source=legacy_save
	var data=save_store.read_game(source)
	if data.is_empty(): return
	layouts=data.layouts
	if data.get("slot") is float or data.get("slot") is int: slot=clampi(int(data.slot),0,2)
	if data.get("train") is float or data.get("train") is int: train=clampi(int(data.train),0,NAMES.size()-1)
	# The original electric train was the orange regional service.
	electric=2 if train==2 else 0
	if data.get("electric") is float or data.get("electric") is int: electric=clampi(int(data.electric),0,2)
	if data.get("steam") is float or data.get("steam") is int: steam=clampi(int(data.steam),0,STEAM_NAMES.size()-1)
	muted=data.get("mute",false)==true
	snd.muted=muted
	snd.speech=data.get("speech",true)==true
	var fmt=data.get("intro","")
	snd.intro_format=fmt if fmt in Sound.FORMATS else ""
	calm=data.get("calm",false)==true
	save_warning=save_store.notice

func save_player(edited:=false) -> bool:
	if no_save: return false
	var data={"version":5,"steam":steam,"layouts":layouts,"slot":slot,"train":restore_engine if restore_engine>=0 else train,"electric":electric,"mute":muted,"speech":snd.speech,"calm":calm,"intro":snd.intro_format}
	var result=save_store.write_game(save_name,data,edited)
	if result==ERR_SKIP: return false
	if result!=OK:
		save_warning=save_store.notice if save_store.read_only else "No se ha podido guardar esta vez."
		message(save_warning)
		return false
	save_warning=""
	return true

func save_layout():
	var current=board.encode()
	if layouts[slot]==current: return
	layouts[slot]=current
	if save_player(true): save_flash=.59

func remember():
	history.append(board.encode())
	if history.size()>80: history.pop_front()
	future.clear()

func travel_history(redo:bool):
	var src=future if redo else history
	var dest=history if redo else future
	if src.is_empty(): return
	dest.append(board.encode())
	board.restore(src.pop_back())
	cue=INVALID
	save_layout()

func message(text:String,seconds=2.2):
	note=text
	note_time=seconds
	queue_redraw()

func change(where:int):
	if page==TITLE and where!=TITLE: snd.finish_intro()
	if page==EDIT: save_layout()
	if restore_engine>=0 and where!=RUN and where!=CRASH:
		train=restore_engine
		restore_engine=-1
	speech_delay=0
	fast_call=0
	speech_hold=0
	waiting_stops.clear()
	pending_tunnel=false
	inside_tunnel=false
	flare=0
	whistle_time=0
	snd.horn.stop()
	snd.brake.stop()
	coupled.clear()
	ribbons.clear()
	arc_clock=.18
	roll_clock=0
	travel_time=0
	reach_speed=false
	pending_cell=INVALID
	page=where
	paused=false
	hits.clear()
	held=""
	hot=""
	popup=""
	note_time=0
	last_press=INVALID
	keycell=INVALID
	charging=false
	pointer=Vector2(-1,-1)
	handle_pointer=false
	paint_mode=false
	elapsed=0
	smoke.clear()
	hearts.clear()
	flashy.clear()
	if where in [TITLE,DEPOT,EDIT]:
		board.restore(layouts[slot])
		duel=false
		tokens.clear()
	if where==DEPOT: depot_choice=train
	if where==TITLE: snd.silence()
	if where==EDIT:
		board.begin()
		board.stopped=true
	queue_redraw()

func new_layout(preset_id:int):
	remember()
	board.preset(preset_id)
	save_layout()
	cue=INVALID

func choose_engine(i:int):
	restore_engine=-1
	train=clampi(i,0,NAMES.size()-1)
	save_player()
	change(EDIT)
	snd.say("gas" if train==1 else engine_voice(train))
	if train==1: message("EL TREN DE PAPÁ    ·    DIÉSEL    ·    GASOIL",2.5)
	elif train in [0,ROSE,MINE]: message(engine_name())
	elif train==2: message(engine_name()+"    ·    ELÉCTRICO")

func start_journey(challenge:=false,next_level:int=level):
	# Build the trip separately. change() may still save the workshop on exit.
	var route=Rail.new()
	var goals=[]
	if challenge: goals=route.challenge(next_level)
	else: route.restore(board.encode() if page==EDIT else layouts[slot])
	if not route.begin() or (challenge and goals.is_empty()):
		message("Coloca una vía para empezar")
		snd.say("taller")
		return
	change(RUN)
	board=route
	duel=challenge
	tokens=goals
	collected=0
	if challenge:
		level=next_level
		goal_count=tokens.size()
		if train in [3,4]:
			restore_engine=train
			train=1
	turnpos=board.next_points()
	speed=2
	car_count=0 if challenge or train in [3,4] else 3 if train==MINE else 2
	# Dropping cars on the layout lets the child choose the whole consist.
	# Keep both passenger sections of the articulated tram.
	if not board.wagons.is_empty() and train!=TRAM:
		car_count=1 if train==ROSE or (train==0 and steam==0) else 0
	collect_parked(board.origin)
	stop_routes=board.stop_map()
	inside_tunnel=board.tiles[board.cell].x==Rail.TUNNEL
	pending_tunnel=inside_tunnel
	station_pause=0.0
	roll_clock=0
	snd.say(engine_voice(train))
	speech_hold=snd.clips[engine_voice(train)].get_length()
	snd.honk(whistle(train),-19)
	if challenge:
		message("¡Engancha %d vagones!"%goal_count,2.3)
		speech_delay=snd.clips[engine_voice(train)].get_length()+.1
		pending_speech=["camino","camino2","camino3"][level]
		speech_hold=speech_delay+snd.clips[pending_speech].get_length()

func call_fast():
	if fast_call>0: return
	if not calm: flare=.88
	fast_call=snd.clips["tope"].get_length()+.12
	speech_hold=fast_call
	message("TREN A MÁXIMA VELOCIDAD",fast_call+.4)
	snd.say("tope")

func accelerate():
	if speed>=5: return
	if train in [3,4]:
		speed=5
		call_fast()
	else: speed+=1

func switch_track(p:Vector2i=INVALID):
	var target=turnpos if p==INVALID else p
	if target==INVALID:
		message("Pon un desvío en el taller",1.3)
		return
	if board.tiles.has(target) and board.tiles[target].x==Rail.POINTS:
		if page==EDIT: remember()
		board.toggle(target)
		if page==EDIT: save_layout()
		snd.fx("wood",-4,.9)
		for i in 4: add_spark(cell_pos(target),GOLD)
		if duel: note_time=0

func enter_crash():
	crash_direction=board.out
	change(CRASH)
	crash_clock=0
	crash_tick=0
	snd.fx("puff",-6)
	snd.fx("bounce",-9,.82)
	if train==1 and not snd.voice.playing: snd.say("diesel")

func repair():
	var target=board.missing
	var last=board.cell
	change(EDIT)
	if not board.valid(target): target=last
	cue=target
	var want=Rail.STRAIGHT
	if board.valid(target):
		var candidate=board.suggest(target,Rail.CURVE)
		for d in Rail.ports(candidate):
			if d!=((crash_direction+2)%4) and board.joins(target,d) and (crash_direction+2)%4 in Rail.ports(candidate):
				want=Rail.CURVE
	tool=want
	orient=crash_direction%2 if want==Rail.STRAIGHT else 0
	snd.say("repair")

func add_spark(at:Vector2,c:Color):
	if not calm:
		flashy.append([at,Vector2(randf_range(-319,318),randf_range(-625,-315)),0.0,randf_range(0,6),c])

func win():
	popup="win"
	queue_redraw()
	snd.say("bravo" if page==RUN else "tibidabo")
	snd.fx("reward",-11)
	for j in 71:
		add_spark(Vector2(randf_range(210,1390),390),[GOLD,GREEN,RED,CREAM,BLUE][j%5])

func reset_hill():
	change(HILL)
	power=0
	launched=false
	hill_x=160
	result=""
	flight=0
	goal=[1230.0,1120.0,1325.0][stage%3]

func arm():
	if page==FUTURE and popup=="":
		if not charging and train in [3,4]: call_fast()
		charging=true
		return
	if page!=HILL or popup!="" or charging: return
	if result!="":
		reset_hill()
		return
	if not launched:
		charging=true
		flight=0
		snd.fx("click")

func release_charge():
	if page==FUTURE:
		charging=false
		return
	if not charging: return
	charging=false
	launched=true
	launch_target=160+(goal-160)*(.065+1.40*power)
	reach_speed=power>=.86
	if reach_speed:
		speech_delay=0
		message("¡A MÁXIMA VELOCIDAD!",2.1)
		snd.say("cumbre")
		if not calm and train in [3,4]: flare=.88
	snd.honk(whistle(train),-9)

func popup_show(id:String):
	popup_prev=popup
	popup=id
	if id=="challenges": challenge_choice=0
	charging=false
	held=""
	hits.clear()
	queue_redraw()

func popup_close():
	queue_redraw()
	pending_cell=INVALID
	if popup=="win": change(EDIT)
	else:
		popup=popup_prev if popup in ["confirm","music"] or (popup=="quit" and popup_prev=="settings") else ""
		hits.clear()
		held=""

func open_picker(which:String,drop:=INVALID):
	choice={"paradas":stop_kind,"vias":point_hand,"electricos":electric,"vapor":steam,"vagones":wagon_kind}[which]
	pending_cell=drop
	popup_show(which)
	snd.say(which)

func select_tool(kind:int,drop:=INVALID):
	if kind==Rail.WAGON:
		open_picker("vagones",drop)
	elif kind in [Rail.POINTS,Rail.STATION]:
		open_picker("vias" if kind==Rail.POINTS else "paradas",drop)
	else:
		tool=kind
		orient=0
		last_press=INVALID
		if drop!=INVALID: paint(drop)
		elif tool==Rail.START: message("Toca la vía para colocar tu tren")

func pick_option(i:int):
	if not PICK_VOICE.has(popup) or i<0 or i>=PICK_VOICE[popup].size(): return
	var mode=popup
	var drop=pending_cell
	popup_close()
	last_press=INVALID
	if mode=="vapor":
		steam=i
		choose_engine(0)
		return
	if mode=="electricos":
		electric=i
		choose_engine(2)
		return
	if mode=="vagones":
		tool=Rail.WAGON
		wagon_kind=i
		if drop!=INVALID:
			painted.clear()
			paint(drop)
		else:
			message(WAGON_NAMES[i]+"   ·   Toca una vía recta o curva")
			snd.say(PICK_VOICE.vagones[i])
		return
	if mode=="paradas":
		tool=Rail.STATION
		stop_kind=i
		orient=0
	else:
		tool=Rail.POINTS
		point_hand=i
		orient=1+i*4
	if drop!=INVALID:
		painted.clear()
		paint(drop)
	else:
		message(STOPS[i] if mode=="paradas" else "DESVÍO A LA IZQUIERDA" if i==0 else "DESVÍO A LA DERECHA",1.4)
	if mode=="vias" or drop==INVALID: snd.say(PICK_VOICE[mode][i])

func select_song(path:String):
	if not path.is_empty() and snd.import_song(path):
		music_status="Se escuchará la próxima vez que abras el juego."
		save_player()
	else: music_status="No se pudo leer el audio. Prueba otro archivo."
	queue_redraw()

func web_song_ready(args:Array):
	# The chooser only writes to a fixed temporary file in the in-memory filesystem.
	var ext=String(args[0]) if not args.is_empty() else ""
	if ext not in Sound.FORMATS:
		select_song("")
		return
	var path="/tmp/portada."+ext
	select_song(path)
	DirAccess.remove_absolute(path)

func choose_music():
	if OS.has_feature("web"):
		var bridge=JavaScriptBridge.get_interface("MartinWeb")
		if bridge==null or no_save:
			music_status="No se puede guardar música en este navegador."
			queue_redraw()
			return
		if web_song_callback==null:
			web_song_callback=JavaScriptBridge.create_callback(web_song_ready)
		bridge.pickSong(web_song_callback)
		return
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters=PackedStringArray(["*.mp3,*.ogg,*.wav ; Música de inicio"])
	dialog.title="Elige música para la portada"
	dialog.use_native_dialog=true
	add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.file_selected.connect(func(path):
		dialog.queue_free()
		select_song(path)
	)
	dialog.popup_centered_ratio(.8)

func do_action(id:String):
	if id=="": return
	snd.fx("click",-16)
	if id.begins_with("listen"):
		var n=int(id.right(1))
		snd.voice.stop()
		if popup in ["electricos","vapor"]:
			choice=n
			snd.honk(whistle(0 if popup=="vapor" else 2,n))
		else:
			depot_choice=n
			snd.honk(whistle(n))
	elif id=="train0":
		open_picker("vapor")
	elif id=="train2":
		open_picker("electricos")
	elif id.begins_with("train"):
		choose_engine(int(id.right(1)))
	elif id.begins_with("pick"):
		pick_option(int(id.right(1)))
	elif id.begins_with("tool"):
		select_tool(int(id.right(1)))
	elif id.begins_with("slot"):
		slot=int(id.right(1))
		history.clear()
		future.clear()
		cue=INVALID
		board.restore(layouts[slot])
		save_player()
		popup=""
		tool=0
	else:
		match id:
			"play","depot":
				depot_back=TITLE if page==TITLE else EDIT
				change(DEPOT)
				snd.say("garage")
			"back": change(depot_back)
			"home": change(TITLE)
			"settings","challenges","saves","help","quit": popup_show(id)
			"music":
				music_status=""
				popup_show("music")
			"choose_music": choose_music()
			"default_music":
				snd.intro_format=""
				music_status="Melodía original para el próximo inicio."
				save_player()
			"cancel": popup_close()
			"edit","free":
				cue=INVALID
				change(EDIT)
				snd.say("taller")
			"empty","restore":
				pending=id
				popup_show("confirm")
			"accept":
				if popup=="quit":
					close_game()
				else:
					new_layout(2 if pending=="empty" else slot)
					popup=""
					tool=0
			"sound":
				muted=not muted
				snd.muted=muted
				snd.silence()
				if not muted: snd.fx("click")
				save_player()
			"voices":
				snd.speech=not snd.speech
				snd.voice.stop()
				if snd.speech: snd.say(engine_voice(train))
				save_player()
			"calm":
				calm=not calm
				save_player()
			"screen":
				if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"undo": travel_history(false)
			"redo": travel_history(true)
			"rotate":
				if tool<Rail.ERASE and tool!=Rail.STATION:
					orient=Rail.rotated(tool,orient)
					if keycell!=INVALID and board.tiles.has(keycell): rotate_at(keycell)
					elif board.tiles.has(last_press) and board.tiles[last_press].x==tool: rotate_at(last_press)
			"start": start_journey()
			"collect": start_journey(true,0)
			"hill":
				stage=0
				reset_hill()
				if train==1:
					snd.say("diesel")
					pending_speech="presiona"
					speech_delay=1.65
				else: snd.say("presiona")
			"future":
				begin_future()
			"points": switch_track()
			"miranda","basilica":
				message("LA TORRE DE LA MIRANDA DE CORNELLÀ" if id=="miranda" else "LA SAGRADA FAMÍLIA",2.5)
				if fast_call<=0: snd.say(id)
			"pause": paused=not paused
			"horn":
				whistle_time=.88
				snd.honk(whistle(4 if page==FUTURE else train))
			"minus":
				if page==RUN and speed==RATES.size()-1 and not paused and station_pause<=0 and not board.stopped:
					snd.brake_from_top()
					flare=0
					if note=="TREN A MÁXIMA VELOCIDAD": note_time=0
				speed=maxi(1,speed-1)
			"plus": accelerate()
			"reset_run":
				if page==HILL: reset_hill()
				else: start_journey(duel)
			"fix","skip": repair()
			"replay": enter_crash()
			"next":
				if page==FUTURE: begin_future()
				elif page==HILL:
					stage=(stage+1)%3
					reset_hill()
				else:
					start_journey(true,(level+1)%3)
	queue_redraw()

func rotate_at(p:Vector2i):
	if board.tiles.has(p):
		remember()
		board.rotate_piece(p)
		if board.tiles[p].x==tool and (tool!=Rail.POINTS or (board.tiles[p].y>=4)==(point_hand==1)):
			orient=board.tiles[p].y
		save_layout()
		snd.fx("wood")

func paint(p:Vector2i,drag:=false):
	if not board.valid(p) or painted.has(p): return
	if tool==Rail.WAGON:
		if not board.can_park(p):
			message("Pon el vagón en una recta o una curva")
			snd.say("ponvia")
			return
		if not board.wagons.has(p) and board.wagons.size()>=Rail.WAGON_LIMIT:
			message("¡Tren completo! Cambia un vagón con la goma.")
			return
	if tool in [Rail.POINTS,Rail.TUNNEL,Rail.BRIDGE] and board.wagons.has(p):
		message("Quita el vagón con la goma primero")
		return
	if tool==Rail.STATION or (tool==Rail.ERASE and not board.wagons.has(p)):
		p=station_at_position(p)
		if painted.has(p): return
	if tool==Rail.START and not board.tiles.has(p):
		message("Coloca la bandera sobre una vía",1.3)
		return
	if painted.is_empty(): remember()
	painted[p]=true
	if drag and board.tiles.has(p) and board.tiles[p].x==tool and tool!=Rail.START: return
	board.stamp(p,tool,wagon_kind if tool==Rail.WAGON else orient,stop_kind)
	if p==cue and tool not in [Rail.STATION,Rail.WAGON,Rail.ERASE]: cue=INVALID
	last_press=p
	snd.fx("wood",-7,randf_range(.9,1.18))
	if tool==Rail.STATION: snd.say(PICK_VOICE.paradas[stop_kind])
	if tool==Rail.WAGON:
		snd.say(PICK_VOICE.vagones[wagon_kind])
		message(WAGON_NAMES[wagon_kind]+"   ·   "+("¡Enganchado!" if p==board.origin else "¡Listo para recoger!"),1.35)
	save_layout()

func press_at(pos:Vector2):
	keycell=INVALID
	pointer=pos
	held=button_at(pos)
	handle_pointer=true
	painted.clear()
	if held=="power": arm()
	if held.begins_with("tool") and int(held.right(1)) not in [Rail.POINTS,Rail.STATION,Rail.WAGON]:
		tool=int(held.right(1))
		orient=0
	if held!="" or popup!="": return
	var p=grid_at(pos)
	if page==EDIT and board.valid(p):
		if tool<Rail.ERASE and tool!=Rail.STATION and board.tiles.has(p) and board.tiles[p].x==Rail.POINTS and pos.distance_to(lever_tip(p))<=18:
			switch_track(p)
			return
		paint_mode=true
		paint(p)
	elif page==RUN and board.valid(p):
		if board.tiles.has(p) and board.tiles[p].x==Rail.POINTS: switch_track(p)
		elif board.cell==p: do_action("horn")

func move_to(pos:Vector2):
	pointer=pos
	hot=button_at(pos)
	if not handle_pointer or page!=EDIT or popup!="": return
	var p=grid_at(pos)
	if not board.valid(p): return
	if held.begins_with("tool"):
		# A piece taken from the shelf stays in preview until release.
		return
	if paint_mode and tool not in [Rail.START,Rail.POINTS,Rail.STATION,Rail.WAGON]: paint(p,true)

func release_at(pos:Vector2):
	var id=held
	held=""
	var active=handle_pointer
	handle_pointer=false
	paint_mode=false
	if not active: return
	if id=="power":
		release_charge()
	elif id.begins_with("tool") and page==EDIT and board.valid(grid_at(pos)):
		select_tool(int(id.right(1)),grid_at(pos))
	elif id!="" and id==button_at(pos): do_action(id)

func back_action():
	if popup!="": popup_close()
	elif page==TITLE: popup_show("quit")
	elif page==DEPOT: change(depot_back)
	elif page==EDIT: change(TITLE)
	elif page==CRASH: repair()
	elif page==RUN and not paused: do_action("pause")
	else: change(EDIT)

func key_action(code:int,ctrl:bool=false):
	if code==KEY_ESCAPE:
		back_action()
		return
	if code==KEY_F11: do_action("screen")
	var fire=code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
	if popup!="":
		if PICK_VOICE.has(popup):
			if code==KEY_H and popup in ["electricos","vapor"]: do_action("listen"+str(choice))
			if code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
				var step=3 if popup in ["paradas","vagones","vapor"] and code in [KEY_UP,KEY_DOWN] else 1
				choice=posmod(choice+(-step if code in [KEY_UP,KEY_LEFT] else step),PICK_VOICE[popup].size())
				snd.say(PICK_VOICE[popup][choice])
			if fire: do_action("pick"+str(choice))
		elif popup=="challenges":
			if code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
				challenge_choice=posmod(challenge_choice+(-1 if code in [KEY_UP,KEY_LEFT] else 1),4)
			if fire: do_action(["free","collect","hill","future"][challenge_choice])
		elif fire:
			if popup=="win": do_action("next")
			elif popup=="help": popup_close()
			elif popup=="quit": do_action("accept")
		return
	if code==KEY_M: do_action("sound")
	match page:
		TITLE:
			if fire: do_action("play")
		DEPOT:
			if code==KEY_H: do_action("listen"+str(depot_choice))
			if code==KEY_TAB: do_action("challenges")
			if code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
				var step=2 if code in [KEY_UP,KEY_DOWN] else 1
				depot_choice=posmod(depot_choice+(-step if code in [KEY_UP,KEY_LEFT] else step),NAMES.size())
				snd.say("vapor" if depot_choice==0 else engine_voice(depot_choice))
			if fire: do_action("train"+str(depot_choice))
		EDIT:
			if code==KEY_SPACE: start_journey()
			if code==KEY_Z and ctrl: travel_history(false)
			if code==KEY_Y and ctrl: travel_history(true)
			if code==KEY_TAB: do_action("tool"+str((tool+1)%9))
			if code>=KEY_1 and code<=KEY_9: do_action("tool"+str(code-KEY_1))
			if code==KEY_R: do_action("rotate")
			if code==KEY_H and keycell!=INVALID: switch_track(keycell)
			if code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
				if keycell==INVALID: keycell=board.origin if board.origin!=INVALID else Vector2i(8,4)
				var d=[KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP].find(code)
				if board.valid(keycell+Rail.STEP[d]): keycell+=Rail.STEP[d]
			if keycell!=INVALID and code in [KEY_ENTER,KEY_KP_ENTER,KEY_DELETE]:
				var old=tool
				if code==KEY_DELETE: tool=Rail.ERASE
				painted.clear()
				paint(keycell)
				tool=old
		RUN:
			if fire: do_action("pause")
			if code in [KEY_UP,KEY_PLUS,KEY_KP_ADD]: do_action("plus")
			if code in [KEY_DOWN,KEY_MINUS,KEY_KP_SUBTRACT]: do_action("minus")
			if code==KEY_H: do_action("horn")
			if code in [KEY_RIGHT,KEY_LEFT]: do_action("points")
		CRASH:
			if fire: repair()
			if code==KEY_R: enter_crash()
		HILL,FUTURE:
			if fire: arm()

func _input(e):
	if closing: return
	if e is InputEventMouseMotion:
		move_to(e.position)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: press_at(e.position)
			else: release_at(e.position)
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and page==EDIT and popup=="":
			rotate_at(grid_at(e.position))
	elif e is InputEventKey and not e.echo:
		if e.pressed:
			var key=e.keycode
			# A US keyboard produces + with Shift and the equals key.
			if key==KEY_EQUAL and (e.shift_pressed or e.unicode==43): key=KEY_PLUS
			key_action(key,e.ctrl_pressed)
		elif e.keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] and page in [HILL,FUTURE]: release_charge()
	queue_redraw()

# Called without await by input and window handlers. The tree owns the timer,
# closing prevents reentry, and a web restart creates a fresh scene.
func close_game():
	if closing: return
	closing=true
	save_player()
	snd.silence()
	# Allow the audio server to release the final playback before exiting.
	await get_tree().create_timer(.2).timeout
	if OS.has_feature("web"):
		var bridge=JavaScriptBridge.get_interface("MartinWeb")
		if bridge!=null:
			# Return to the ticket. Reloading the document would require a
			# second download if the player started online and then went offline.
			web_restart_callback=JavaScriptBridge.create_callback(restart_in_tab)
			get_tree().paused=true
			bridge.returnToTicket(web_restart_callback)
			return
	get_tree().quit()

func restart_in_tab(_args:Array):
	get_tree().paused=false
	get_tree().call_deferred("reload_current_scene")

func _notification(what):
	if not game_ready or closing: return
	if what==NOTIFICATION_WM_SIZE_CHANGED: queue_redraw()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if popup=="quit": close_game()
		else: popup_show("quit")
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		held=""
		handle_pointer=false
		paint_mode=false
		charging=false
		if page==RUN: paused=true
		save_player()
		queue_redraw()

func collect_parked(p:Vector2i):
	if not board.wagons.has(p): return
	coupled.append(board.wagons[p])
	board.wagons.erase(p)
	car_count+=1
	if p!=board.origin:
		snd.fx("klink",-7)
		if not calm:
			for i in 10: add_spark(cell_pos(p),GOLD)
		message("¡ENGANCHADO!    "+WAGON_NAMES[coupled.back()],1.1)

func move_train(dt:float):
	if station_pause>0:
		station_pause-=dt
		return
	var ds=dt*RATES[speed]
	if pending_tunnel and (speech_hold<=0 or muted or not snd.speech):
		snd.say("tunel")
		pending_tunnel=false
		message("TÚNEL OSCURO",1.3)
		speech_hold=snd.clips.tunel.get_length()
	var middle=Rail.length_of(board.entry,board.out)*.5
	if not waiting_stops.is_empty() and board.distance+ds>=middle:
		board.distance=middle
		if speech_hold>0 and snd.speech and not muted: return
		var waiting_stop=waiting_stops.pop_front()
		var line=Sound.ARRIVAL[waiting_stop]
		station_pause=clampf(snd.clips[line].get_length()-.3,1.35,2.4)
		message(STOPS[waiting_stop],station_pause)
		snd.say(line)
		speech_hold=snd.clips[line].get_length()
		return
	board.advance(ds)
	if board.stopped:
		enter_crash()
		return
	for p in board.visits:
		collect_parked(p)
		if p in tokens:
			tokens.erase(p)
			car_count+=1
			collected+=1
			snd.fx("klink",-6)
			for i in 12: add_spark(cell_pos(p),GOLD)
			if tokens.is_empty():
				win()
				break
		var tunnel=board.tiles[p].x==Rail.TUNNEL
		if tunnel and not inside_tunnel: pending_tunnel=true
		inside_tunnel=tunnel
		if stop_routes.has(p): waiting_stops.append_array(stop_routes[p])
		if p==board.origin and not duel:
			snd.fx("reward",-17)
		turnpos=board.next_points()
	board.visits.clear()
	travel_time+=dt
	roll_clock+=ds
	if roll_clock>=.58:
		roll_clock-=.58
		if train in [0,ROSE]: steam_beat(.83+speed*.065)
		elif train==1: snd.fx("dieselmotor",-26,.83+speed*.065)
		else: snd.fx("wood",-31,1.1)
		if train in [0,ROSE] and not calm and not inside_tunnel:
			var pt=board.sample(0)
			var pos=EDGE+Vector2(pt.x,pt.y)*TILE
			var funnel=Vector2(25,-28) if train==ROSE else FLUES[steam]
			emit_steam(pos+cab_offset(pt.z,funnel))
	if train in [2,TRAM] and not calm and not inside_tunnel:
		arc_clock-=dt
		if arc_clock<=0:
			arc_clock=randf_range(.8,1.65)
			var tip=board.sample(.94 if train==TRAM and car_count>0 else .0)
			if tip!=null:
				var pos=EDGE+Vector2(tip.x,tip.y)*TILE
				shower(pos+cab_offset(tip.z,Vector2(8 if train==TRAM else -18,-27 if train==TRAM else -22)),tip.z,true)

func emit_steam(at:Vector2):
	if train==ROSE:
		hearts.append([at,0.0,age*3.0])
	else:
		smoke.append([at,0.0])

func steam_beat(pitch:float):
	if train==0: pitch*=[1.0,1.26,1.1,.94,.87,.76][steam]
	crank=1-crank
	snd.fx("biela"+str(crank),-13,pitch)
	snd.fx("chuff",-19,pitch)

func shower(at:Vector2,heading:float,blue:bool):
	if calm: return
	for i in (8 if blue else 6):
		var velocity=Vector2(randf_range(-120,95),randf_range(-111,44)) if blue else Vector2(randf_range(-260,-90),randf_range(-226,-67))
		ribbons.append([at,velocity.rotated(heading),0.0,blue,randf_range(.15,.32)])

func advance_hill(dt):
	if charging:
		flight+=dt
		power=1.0-absf(fmod(flight*.75,2)-1.0)
	if not launched or result!="" or popup!="": return
	# Energy is lost to rolling resistance and gained back on the descent.
	var free=2.0*300.0*(launch_target-hill_x)-2.0*330.0*(678.0-slope(hill_x))
	var v=sqrt(maxf(0,free))
	hill_x+=maxf(v,12)*dt
	if v<10 or hill_x>1480:
		if absf(hill_x-goal)<=(119 if stage==0 else 97):
			result="¡EN LA ESTACIÓN!"
			win()
		else:
			result="¡UN POCO MÁS!" if hill_x<goal else "¡UN POCO MENOS!"
			snd.fx("bounce",-13)
	if result=="" and v>30:
		var heading=atan2(slope(hill_x+30)-slope(hill_x-30),60)
		var axle=Vector2(hill_x,slope(hill_x))
		arc_clock-=dt
		if not calm and arc_clock<=0 and (v>725 or reach_speed or train==2):
			if v>725 or reach_speed:
				shower(axle+Vector2(-55,-5).rotated(heading),heading,false)
				shower(axle+Vector2(66,-5).rotated(heading),heading,false)
			if train==2: shower(axle+Vector2(-43,-110).rotated(heading),heading,true)
			arc_clock=.08 if reach_speed else .45
		if train in [0,ROSE]:
			roll_clock+=dt*v
			if roll_clock>103:
				roll_clock=0
				if not calm:
					var funnel=Vector2(62,-143) if train==ROSE else FLUES[steam]*2.4-Vector2(0,66)
					emit_steam(axle+funnel.rotated(heading))
				steam_beat(.89+v/3200.0)

func advance_crash(dt):
	if elapsed>=crash_length: return
	crash_clock=elapsed if elapsed<.39 else .39+minf(2.7,elapsed-.39)*.25+maxf(0,elapsed-3.09)
	var cue_times=[.39,1.08,1.79,2.38,3.35,3.6,3.78,4.12,4.55]
	if crash_tick<cue_times.size() and elapsed>=cue_times[crash_tick]:
		if crash_tick==8: snd.say("repair")
		else: snd.fx("bounce" if crash_tick in [2,6] else "klink",-12,.75+crash_tick*.115)
		crash_tick+=1

func _process(delta):
	if not game_ready or closing: return
	var dt=minf(delta,.075)
	# Include the final frame of every transient so the last sprite disappears.
	var redraw=not (ribbons.is_empty() and hearts.is_empty() and smoke.is_empty() and flashy.is_empty())
	redraw=redraw or flare>0 or whistle_time>0 or (save_flash>0 and save_flash<=dt) or (note_time>0 and note_time<=dt)
	var hint_tick=int(age*15)!=int((age+dt)*15)
	age+=dt
	flare=maxf(0,flare-dt)
	whistle_time=maxf(0,whistle_time-dt)
	for i in range(ribbons.size()-1,-1,-1):
		ribbons[i][2]+=dt
		if ribbons[i][2]>=ribbons[i][4]: ribbons.remove_at(i)
	fast_call=maxf(0,fast_call-dt)
	speech_hold=maxf(0,speech_hold-dt)
	save_flash=maxf(0,save_flash-dt)
	note_time=maxf(0,note_time-dt)
	if not paused and popup=="":
		elapsed+=dt
		if speech_delay>0:
			speech_delay-=dt
			if speech_delay<=0: snd.say(pending_speech)
		match page:
			RUN: move_train(dt)
			CRASH: advance_crash(dt)
			HILL: advance_hill(dt)
			FUTURE: advance_lights(dt)
	for i in range(hearts.size()-1,-1,-1):
		hearts[i][1]+=dt
		if hearts[i][1]>=HEART_LIFETIME: hearts.remove_at(i)
	for i in range(smoke.size()-1,-1,-1):
		smoke[i][1]+=dt
		if smoke[i][1]>=1: smoke.remove_at(i)
	for i in range(flashy.size()-1,-1,-1):
		flashy[i][2]+=dt
		if flashy[i][2]>=1.72: flashy.remove_at(i)
	if not paused and popup=="":
		match page:
			EDIT: redraw=redraw or ((cue!=INVALID or open_ends) and hint_tick and not calm)
			DEPOT: redraw=redraw or not calm
			HILL: redraw=redraw or charging or launched
			_: redraw=true
	if redraw: queue_redraw()

func _draw():
	hits.clear()
	match page:
		TITLE: welcome()
		DEPOT: depot()
		EDIT,RUN:
			draw_route()
			particle_effects()
			table_header()
		CRASH: crash_view()
		HILL: hill_view()
		FUTURE: lights_view()
	if popup!="": over_menu()
	draw_fx()

func begin_future():
	change(FUTURE)
	lead_x=807
	pod_x=355
	pairs=0
	aligned=0
	paired=false
	snd.say("luz")

func advance_lights(dt):
	if paired:
		aligned-=dt
		if aligned<=0:
			if pairs==3: win()
			else:
				lead_x=1115 if pairs==1 else 527
				paired=false
				aligned=0
		return
	pod_x=clampf(pod_x+dt*(228 if charging else -178),328,1270)
	if absf(lead_x-pod_x)<=81.0:
		aligned+=dt
		if aligned>=.38:
			paired=true
			pairs+=1
			pod_x=lead_x
			aligned=.86
			snd.fx("klink",-6,1+pairs*.12)
			for j in 17: add_spark(Vector2(lead_x,520),[GOLD,CREAM,GREEN][j%3])
	else: aligned=0
