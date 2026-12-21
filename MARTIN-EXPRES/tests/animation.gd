extends SceneTree
# Observe actual draws, not a second implementation of the scheduling logic.
class Probe:
	extends "res://src/game.gd"
	var draws=0
	func _draw():
		super._draw()
		draws+=1

var g=Probe.new()
var failures=0
func _init(): call_deferred("test")

func frames(label:String,animated:bool=true,steps:int=6):
	g.queue_redraw()
	await process_frame
	await process_frame
	g.draws=0
	for i in steps:
		g._process(.02)
		await process_frame
	await process_frame
	if (animated and g.draws<1) or (not animated and g.draws!=0):
		printerr("Redraw check failed ",label," draws=",g.draws)
		failures+=1

func test():
	g.no_save=true
	g.muted=true
	g.snd.muted=true
	var start=Time.get_ticks_usec()
	root.add_child(g)
	print("Startup including ",g.snd.clips.size()," audio clips: ",Time.get_ticks_usec()-start," us")
	g.set_process(false)
	await frames("cover")
	g.change(g.DEPOT)
	await frames("depot")
	g.choose_engine(0)
	g.note_time=0
	g.save_flash=0
	g.cue=g.INVALID
	await frames("idle editor",false)
	g.board.stamp(Vector2i(0,0),g.Rail.STRAIGHT)
	await frames("disconnected end")
	g.board.preset(0)
	g.start_journey()
	await frames("journey")
	g.paused=true
	await frames("paused",false)
	for train in [0,g.ROSE]:
		g.train=train
		g.emit_steam(Vector2(710,320))
		await frames("steam or hearts")
		g.hearts.clear()
		g.smoke.clear()
	g.shower(Vector2(740,420),0,true)
	await frames("sparks")
	g.ribbons.clear()
	g.flare=.05
	await frames("flare")
	g.whistle_time=.05
	await frames("whistle")
	g.note_time=.04
	await frames("notice expires")
	g.save_flash=.04
	await frames("save icon expires")
	g.paused=false
	g.enter_crash()
	await frames("slow motion")
	g.do_action("hill")
	g.arm()
	await frames("hill charge")
	g.release_charge()
	await frames("hill journey")
	g.begin_future()
	await frames("future trains")
	g.snd.silence()
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("Animation and idle redraw tests finished. Errors: ",failures)
	quit(1 if failures else 0)
