extends SceneTree
# Write only into this dedicated test location, using the same JSON save protocol.
const Game=preload("res://src/game.gd")
var folder="user://Pruebas de Martín y Núria ñ "+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())

func _finalize():
	var tmp=DirAccess.open(folder)
	if tmp:
		for file in tmp.get_files(): tmp.remove(file)
		DirAccess.remove_absolute(folder)

func write(path:String,data:Dictionary):
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func recovery_cases(g) -> bool:
	var path=g.save_name
	var latest=g.layouts.duplicate(true)
	var old=latest.duplicate(true)
	old[0]=old[2]
	old[2]=old[1]
	var damaged=latest.duplicate(true)
	damaged[1]={"cells":[[-5,1,0,0,0]],"start":[1,1,0]}
	write(path+".bak",{"version":4,"layouts":old})
	write(path,{"version":4,"layouts":damaged,"slot":2,"train":3})
	var original=FileAccess.get_sha256(path)
	var backup=FileAccess.get_sha256(path+".bak")
	g.load_player()
	if g.layouts!=latest or g.train!=3 or not "copia" in g.save_warning: return false
	g.change(g.EDIT)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.change(g.DEPOT)
	g.choose_engine(3)
	g.save_player()
	if FileAccess.get_sha256(path)!=original or FileAccess.get_sha256(path+".bak")!=backup: return false
	var protected_copy=false
	for file in DirAccess.get_files_at(folder):
		if ".dañado-" in file and FileAccess.get_sha256(folder.path_join(file))==original: protected_copy=true
	if not protected_copy: return false
	g.board.stamp(Vector2i(1,8),g.Rail.STRAIGHT)
	g.save_layout()
	if g.save_warning!="" or FileAccess.get_sha256(path+".bak")!=backup: return false
	var custom=g.board.encode()
	g.do_action("challenges")
	g.do_action("collect")
	if g.page!=g.RUN or g.train!=1 or g.layouts[2]!=custom: return false
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.do_action("edit")
	if g.board.encode()!=custom or g.train!=3: return false
	g.load_player()
	if g.layouts[2]!=custom or g.train!=3: return false
	# When neither version of a table is valid only that table is reset.
	write(path,{"version":4,"layouts":damaged})
	write(path+".bak",{"version":4,"layouts":damaged})
	g.load_player()
	var model=g.Rail.new()
	model.preset(1)
	if g.layouts!=[latest[0],model.encode(),latest[2]] or not "inicial" in g.save_warning: return false
	DirAccess.remove_absolute(path)
	write(path+".bak",{"version":4,"layouts":latest})
	g.load_player()
	g.save_player()
	return g.layouts==latest and not FileAccess.file_exists(path) and "copia" in g.save_warning

func rotation(store) -> bool:
	var path=folder.path_join("rotación ñ.json")
	for i in range(6):
		if store.write_game(path,{"revision":i,"layouts":[]},true)!=OK: return false
		if store._read(path).get("revision")!=float(i): return false
		if i and store._read(path+".bak").get("revision")!=float(i-1): return false
	# A directory in the way simulates a failed replacement, even as admin.
	var backup=path+".bak"
	if DirAccess.remove_absolute(backup)!=OK or DirAccess.make_dir_absolute(backup)!=OK: return false
	var outcome=store.write_game(path,{"layouts":[]},true)
	DirAccess.remove_absolute(backup)
	if outcome==OK or FileAccess.file_exists(path+".new") or store._read(path).get("revision")!=5.0: return false
	var blocked=folder.path_join("blocked")
	if DirAccess.make_dir_absolute(blocked)!=OK: return false
	outcome=store.write_game(blocked,{"layouts":[]},true)
	DirAccess.remove_absolute(blocked)
	return outcome!=OK and not FileAccess.file_exists(blocked+".new")

func _init(): call_deferred("test")
func test():
	var g=Game.new()
	g.no_save=true
	root.add_child(g)
	g.set_process(false)
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(1)
		return
	if not rotation(g.save_store):
		printerr("Backup rotation or temporary cleanup failed")
		quit(1)
		return
	print("Six repeated saves + two failed replacements OK on ",OS.get_name())
	g.save_name=folder.path_join("mis_maquetas.json")
	g.no_save=false
	g.do_action("slot2")
	g.choose_engine(3)
	g.paint(Vector2i(1,1))
	g.paint(Vector2i(2,1))
	g.paint(Vector2i(3,1))
	g.slot=0
	g.train=0
	g.layouts=[]
	g.load_player()
	if g.slot!=2 or g.train!=3 or g.layouts.size()!=3 or g.layouts[2].cells.size()!=3:
		printerr("Save failed")
		quit(1)
		return
	var f=FileAccess.open(g.save_name,FileAccess.WRITE)
	f.store_string("incomplete")
	f.close()
	g.layouts=[]
	g.load_player()
	if g.layouts.size()!=3 or g.layouts[2].cells.size()!=2:
		printerr("Backup recovery failed")
		quit(1)
		return
	g.do_action("slot2")
	g.do_action("train2")
	g.do_action("pick1")
	g.do_action("tool2")
	g.do_action("pick1")
	g.paint(Vector2i(4,4))
	g.do_action("tool5")
	g.do_action("pick2")
	g.paint(Vector2i(7,4))
	g.electric=0
	g.layouts=[]
	g.load_player()
	g.board.restore(g.layouts[2])
	if g.train!=2 or g.electric!=1 or g.board.tiles[Vector2i(4,4)].y<4 or g.board.stops[Vector2i(7,4)]!=2:
		printerr("Model, school or switch lost")
		quit(1)
		return
	var legacy={"cells":[[1,2,5,0,0],[2,2,2,2,1]],"start":[1,2,0]}
	f=FileAccess.open(g.save_name,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":1,"layouts":[legacy,legacy,legacy],"slot":0,"train":2}))
	f.close()
	g.load_player()
	g.board.restore(g.layouts[g.slot])
	if g.electric!=2 or g.board.stops[Vector2i(1,2)]!=0 or g.board.tiles[Vector2i(1,2)].x!=g.Rail.STRAIGHT or g.board.tiles[Vector2i(2,2)].z!=1:
		printerr("Failed version 1 compatibility")
		quit(1)
		return
	for v in [1,2]:
		var old=g.Rail.new()
		old.preset(0,v)
		var original=old.encode()
		old.preset(1,v)
		var eight=old.encode()
		old.preset(0,v)
		old.toggle(Vector2i(5,6))
		old.stamp(Vector2i(15,7),g.Rail.STRAIGHT)
		var custom=old.encode()
		for changed in [false,true]:
			f=FileAccess.open(g.save_name,FileAccess.WRITE)
			f.store_string(JSON.stringify({"version":v,"layouts":[custom if changed else original,eight,custom],"slot":0,"train":2}))
			f.close()
			g.load_player()
			var bigger=g.Rail.new()
			bigger.preset(0)
			if g.layouts[0]!=(custom if changed else bigger.encode()) or g.layouts[2]!=custom:
				printerr("Changed old layout or failed to upgrade stock layouts in v",v)
				quit(1)
				return
			bigger.preset(1)
			if g.layouts[1]!=bigger.encode():
				printerr("Upgrading the figure eight failed in v",v)
				quit(1)
				return
	g.do_action("slot2")
	g.train=g.TRAM
	g.board.stamp(Vector2i(17,8),g.Rail.STATION,0,g.Rail.Stop.PRIMA)
	g.board.stamp(Vector2i(16,8),g.Rail.POINTS,5)
	g.save_layout()
	var expanded=g.board.encode()
	g.layouts=[]
	g.load_player()
	if g.layouts[2]!=expanded or g.train!=g.TRAM:
		printerr("Could not save new edge pieces")
		quit(1)
		return
	g.choose_engine(g.ROSE)
	g.train=0
	g.load_player()
	if g.train!=g.ROSE or g.layouts[2]!=expanded:
		printerr("Pink engine or saved layout lost")
		quit(1)
		return
	if not recovery_cases(g):
		printerr("Recovery, backup protection or challenge isolation failed")
		quit(1)
		return
	print("Per-table recovery, backup protection, challenges, legacy layouts and pink engine OK")
	g.snd.silence()
	await create_timer(.30).timeout
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(0)
