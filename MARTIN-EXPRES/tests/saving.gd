extends SceneTree
# Write only into this dedicated test location, using the same JSON save protocol.
const Game=preload("res://src/game.gd")
func _init(): call_deferred("test")
func test():
	var g=Game.new()
	g.no_save=true
	root.add_child(g)
	g.set_process(false)
	g.save_name="user://save_test_"+str(Time.get_ticks_usec())+".json"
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
	print("Save, recovery, v1 and v2 layouts, new grid limits and pink engine OK")
	g.snd.silence()
	for suffix in ["",".bak",".new"]:
		var path=g.save_name+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(.30).timeout
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(0)
