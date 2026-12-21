extends SceneTree
# Standalone workshop and audio scenarios. All writes go to a disposable folder.
const Game=preload("res://src/game.gd")
const Rail=preload("res://src/railway.gd")
var g=Game.new()
var failures:=0
var folder="user://world-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())

func _init(): call_deferred("test")

func check(ok:bool,what:String):
	if not ok:
		printerr("TEST FAILURE: ",what)
		failures+=1

func show_screen(id:=""):
	g.queue_redraw()
	await process_frame
	await process_frame
	var dir=OS.get_environment("WORLD_CAPTURE")
	if dir!="" and id!="":
		g.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(dir.path_join(id+".png"))==OK,"capture "+id)

func tap(at:Vector2):
	g.press_at(at)
	g.release_at(at)

func test_audio():
	var heard=[]
	for i in g.NAMES.size():
		var count=6 if i==0 else 3 if i==2 else 1
		for model in count:
			if i==0: g.steam=model
			if i==2: g.electric=model
			g.choose_engine(i)
			g.start_journey()
			var stream=g.snd.clips[g.whistle(i)]
			check(g.snd.horn.stream==stream and not heard.has(stream),"unique starting signal "+g.engine_name())
			heard.append(stream)
			g.key_action(KEY_H)
			check(g.snd.horn.stream==stream,"driver horn "+g.engine_name())
			g.snd.brake.stream=null
			g.key_action(KEY_DOWN)
			check(g.snd.brake.stream==null,"no brake at normal speed")
			for step in 4: g.key_action(KEY_KP_ADD)
			check(g.speed==5,"full throttle")
			g.key_action(KEY_KP_SUBTRACT)
			check(g.speed==4 and g.snd.brake.stream==g.snd.clips.freno,"brake at top speed")
			g.snd.brake.stream=null
			g.do_action("minus")
			check(g.snd.brake.stream==null,"no brake repeats")
	check(heard.size()==15,"all models")
	g.speed=5
	g.paused=true
	g.do_action("minus")
	check(g.snd.brake.stream==null,"no brake when paused")
	g.paused=false
	g.snd.muted=true
	g.snd.horn.stream=null
	g.speed=5
	g.do_action("minus")
	g.do_action("horn")
	check(g.snd.brake.stream==null and g.snd.horn.stream==null,"mute")
	g.snd.muted=false

func test_save():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	check(g.save_name=="user://mis_maquetas_05_vapor.json","private save namespace")
	g.legacy_save=folder.path_join("mis_maquetas.json")
	g.save_name=folder.path_join("mis_maquetas_05_vapor.json")
	var legacy=g.layouts.duplicate(true)
	for table in legacy: table.erase("wagons")
	var f=FileAccess.open(g.legacy_save,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":4,"train":1,"layouts":legacy}))
	f.close()
	var digest=FileAccess.get_sha256(g.legacy_save)
	g.load_player()
	check(g.train==1 and g.layouts[0].wagons.is_empty(),"old layouts")
	g.no_save=false
	g.change(g.EDIT)
	g.steam=5
	g.choose_engine(0)
	g.tool=Rail.WAGON
	g.wagon_kind=Rail.Wagon.PORT
	g.painted.clear()
	g.paint(Vector2i(4,7))
	g.steam=1
	g.layouts=[]
	g.load_player()
	check(g.steam==5 and g.layouts[0].wagons==[[4,7,2]],"rolling stock roundtrip")
	check(FileAccess.get_sha256(g.legacy_save)==digest,"original unaffected")
	check(not FileAccess.file_exists(g.legacy_save+".bak"),"no legacy writes")
	g.do_action("slot1")
	g.do_action("slot2")
	g.load_player()
	check(g.slot==2 and g.layouts[0].wagons==[[4,7,2]],"repeated saves with backup")
	g.no_save=true
	g.legacy_save=""
	var dir=DirAccess.open(folder)
	for file in dir.get_files(): dir.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))

func test():
	g.no_save=true
	root.add_child(g)
	g.set_process(false)
	await show_screen("portada")
	check(g.button_at(Vector2(182,938))=="" and g.button_at(Vector2(810,884))=="play","expansion label clear of play")
	g.change(g.DEPOT)
	await show_screen("cochera")
	tap(Vector2(640,222))
	check(g.page==g.DEPOT and g.snd.horn.stream==g.snd.clips.horn0,"preview without driving")
	tap(Vector2(387,217))
	await show_screen("vapor")
	g.key_action(KEY_DOWN)
	g.key_action(KEY_RIGHT)
	g.key_action(KEY_H)
	check(g.choice==4 and g.snd.horn.stream==g.snd.clips.horn_d51,"Japanese whistle by keyboard")
	g.key_action(KEY_RIGHT)
	g.key_action(KEY_ENTER)
	check(g.train==0 and g.steam==5 and g.loco_width()>g.STEAM_WIDTH[1],"steam selection and size")
	g.start_journey()
	for i in 45: g._process(.0167)
	check(not g.smoke.is_empty(),"big engine steam")
	await show_screen("gigante")
	g.do_action("depot")
	await show_screen()
	tap(Vector2(1140,860))
	check(g.page==g.EDIT and g.train==g.MINE,"mine selection")
	g.start_journey()
	check(g.car_count==3,"three default coal cars")
	g.change(g.EDIT)
	await show_screen()
	var rails=g.board.tiles.duplicate()
	var stops=g.board.stops.duplicate()
	var first=Vector2i(4,7)
	g.press_at(Vector2(1130,932))
	g.release_at(g.cell_pos(first))
	check(g.popup=="vagones","drag wagon chooser")
	await show_screen("vagones")
	tap(Vector2(795,317))
	check(g.board.wagons.get(first)==1,"coal on track")
	g.do_action("undo")
	check(g.board.wagons.is_empty(),"undo")
	g.do_action("redo")
	check(g.board.wagons.get(first)==1,"redo")
	g.key_action(KEY_9)
	g.key_action(KEY_RIGHT)
	g.key_action(KEY_ENTER)
	tap(g.cell_pos(first))
	check(g.board.wagons.get(first)==2,"replace wagon")
	for p in [Vector2i(5,7),Vector2i(4,1),Vector2i(9,4)]: tap(g.cell_pos(p))
	check(g.board.wagons.size()==1,"reject points, tunnel and grass")
	var cells=[g.board.origin,first,Vector2i(6,7),Vector2i(8,7),Vector2i(10,7),Vector2i(16,7)]
	for i in cells.size():
		g.wagon_kind=i
		tap(g.cell_pos(cells[i]))
	check(g.board.wagons.size()==6 and rails==g.board.tiles and stops==g.board.stops,"independent layers")
	g.tool=Rail.ERASE
	tap(g.cell_pos(cells[3]))
	check(not g.board.wagons.has(cells[3]) and stops==g.board.stops and rails==g.board.tiles,"erase car before stop")
	g.do_action("undo")
	g.note_time=0
	g.tool=Rail.WAGON
	g.pointer=Vector2(-1,-1)
	await show_screen("taller")
	var original=g.board.encode()
	var sample=Rail.new()
	sample.preset(0)
	for p in sample.tiles:
		if sample.can_park(p): sample.stamp(p,Rail.WAGON,0)
	check(sample.wagons.size()==Rail.WAGON_LIMIT,"wagon limit")
	var occupied=sample.wagons.keys()[0]
	sample.stamp(occupied,Rail.WAGON,1)
	check(sample.wagons[occupied]==1,"replace a wagon at capacity")
	var invalid=original.duplicate(true)
	invalid.wagons.append([2,1,77])
	check(not g.board.restore(invalid) and g.board.encode()==original,"reject malformed data atomically")
	g.start_journey()
	check(g.coupled==[0],"car at departure")
	g.snd.speech=false
	g.speed=3
	for i in 640:
		g._process(.0167)
		if g.board.cell==Vector2i(11,7) and not g.snd.speech:
			g.snd.speech=true
			await show_screen("mina")
	check(g.coupled==[0,1,2,3,4,5] and g.car_count==6,"collect in encounter order including bend")
	await show_screen("convoy")
	for i in 1190: g._process(.0167)
	check(g.car_count==6,"no duplicate on later laps")
	g.start_journey()
	check(g.coupled==[0] and g.board.wagons.size()==5,"restart")
	g.start_journey(true)
	check(g.duel and g.coupled.is_empty() and g.board.wagons.is_empty(),"challenges isolated")
	g.change(g.EDIT)
	check(g.board.encode()==original,"parked cars return to workshop")
	g.do_action("slot1")
	check(g.board.wagons.is_empty(),"per layout")
	g.do_action("slot0")
	g.board.preset(0)
	g.save_layout()
	test_audio()
	test_save()
	for n in [g.MINE,0]:
		g.choose_engine(n)
		g.start_journey()
		g.enter_crash()
		g._process(.05)
		await show_screen()
		g.do_action("hill")
		await show_screen()
	g.snd.silence()
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("Steam, mine, wagon and sound tests finished. Errors: ",failures)
	quit(1 if failures else 0)
