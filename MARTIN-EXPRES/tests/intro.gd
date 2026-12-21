extends SceneTree
# Only copies the game's own jingle into an isolated test directory.
const Game=preload("res://src/game.gd")
var folder="user://test_music_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
func _finalize():
	var tmp=DirAccess.open(folder)
	if tmp:
		for file in tmp.get_files(): tmp.remove(file)
		DirAccess.remove_absolute(folder)

func _init(): call_deferred("test_intro")

func test_intro():
	var g=Game.new()
	g.no_save=true
	root.add_child(g)
	g.set_process(false)
	var sound=g.snd
	sound.intro_folder=folder
	# Check the actual default of the shipped edition before testing overrides.
	sound.start_intro()
	if ResourceLoader.exists(sound.COVER_TRACK):
		if not sound.intro.stream is AudioStreamMP3 or sound.intro.stream.loop or not sound.intro.playing:
			printerr("Bundled MP3 did not start or is looping")
			quit(1)
			return
		print("Opening MP3 seconds: ",sound.intro.stream.get_length())
	elif sound.intro.stream!=sound.clips.jingle:
		quit(1)
		return
	g.do_action("play")
	await create_timer(.48).timeout
	g.change(g.TITLE)
	sound.start_intro()
	if sound.intro.playing:
		printerr("Default song repeated on return")
		quit(1)
		return
	sound.intro_started=false
	var src=OS.get_environment("TEST_MUSIC")
	if src=="":
		src=ProjectSettings.globalize_path("res://audio")
		if not sound.import_song(src.path_join("jingle.wav")):
			printerr("Cannot import WAV")
			quit(1)
			return
	else:
		for ext in ["mp3","ogg","wav"]:
			var path=src.path_join("intro."+ext)
			if not sound.import_song(path) or sound.intro_format!=ext:
				printerr("Cannot import ",ext)
				quit(1)
				return
			# Separate regression check for replacing an existing song on Windows.
			if not sound.import_song(path):
				printerr("Cannot replace ",ext)
				quit(1)
				return
	if sound.import_song("res://project.godot") or sound.intro_format!="wav":
		printerr("Invalid choice should not replace the song")
		quit(1)
		return
	sound.start_intro()
	if not sound.intro.playing or sound.intro.stream==sound.clips.jingle:
		printerr("Intro must use the local audio")
		quit(1)
		return
	g.do_action("play")
	await create_timer(.48).timeout
	if sound.intro.playing:
		printerr("Music continued past the title")
		quit(1)
		return
	g.change(g.TITLE)
	sound.start_intro()
	if sound.intro.playing:
		printerr("Intro replayed on return")
		quit(1)
		return
	g.do_action("settings")
	g.do_action("music")
	g.do_action("default_music")
	if sound.intro_format!="":
		quit(1)
		return
	sound.silence()
	await create_timer(.25).timeout
	g.queue_free()
	await process_frame
	print("Intro import, fallback, fade-out and play-once checks OK")
	quit()
