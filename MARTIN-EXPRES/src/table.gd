extends "res://src/ui.gd"

const GRASS=preload("res://art/jardin.png")
const CITY=preload("res://art/futuro.png")
const TILE=86.0
const EDGE=Vector2((1600-Rail.W*TILE)/2,94)
const CELL_BOX=Vector2.ONE*(TILE-2)
const INVALID=Vector2i(-100,-100)
enum {TITLE, DEPOT, EDIT, RUN, CRASH, HILL, FUTURE}
var page:=TITLE
var popup:=""
var popup_prev:=""
var slot:=0
var layouts:=[]
var history:=[]
var future:=[]
var tool:=0
var orient:=0
var pointer:=Vector2(-1,-1)
var keycell:=INVALID
var cue:=INVALID
var speed:=2
var paused:=false
var duel:=false
var level:=0
var goal_count:=3
var stop_routes:={}
var ribbons:=[]
var flare:=0.0
var whistle_time:=0.0
var travel_time:=0.0
var collected:=0
var tokens:=[]
var smoke:=[]
var hearts:=[]
const HEART_LIFETIME=1.16
var flashy:=[]
var car_count:=2
var coupled:=[]
var turnpos:=INVALID
var paint_mode:=false
var painted:={}
var save_warning:=""
# draw_route resets this flag every draw. _process uses the previous frame
# to animate the ends of disconnected rails until the next edit.
var open_ends:=false
var save_flash:=0.0
var patterns:={}
var note:=""
var note_time:=0.0

func cell_pos(p:Vector2i) -> Vector2:
	return EDGE+(Vector2(p)+Vector2(.5,.5))*TILE

func grid_at(xy:Vector2) -> Vector2i:
	return Vector2i(((xy-EDGE)/TILE).floor())

func wood(at:Vector2, a:int,b:int,unit:float=TILE,theme:int=0,light:=false):
	var path=PackedVector2Array()
	var k=[a,b,unit]
	if not patterns.has(k):
		var length=Rail.length_of(a,b)
		var count=1 if length==1 else 12
		for i in count+1:
			var pose=Rail.pose(Vector2i.ZERO,a,b,length*i/count)
			path.append((Vector2(pose.x,pose.y)-Vector2(.5,.5))*unit)
		patterns[k]=path
	path=patterns[k]
	var gauge=92.0 if unit==TILE else unit
	draw_set_transform(at+Vector2(0,4))
	draw_polyline(path,Color("57320784"),gauge*.58,true)
	draw_set_transform(at)
	if theme>0:
		draw_polyline(path,Color("174665"),gauge*.61,true)
		draw_polyline(path,Color("ecfaff"),gauge*.56,true)
		draw_polyline(path,Color("65b9cc"),gauge*.47,true)
		draw_polyline(path,Color("184d73"),gauge*.35,true)
		draw_polyline(path,Color("2bffff"),gauge*(.25 if theme==4 else .06),true)
	else:
		draw_polyline(path,Color("955022"),gauge*.575,true)
		draw_polyline(path,Color("df9340"),gauge*.54,true)
		draw_polyline(path,Color("fff0b0"),gauge*.475,true)
		draw_polyline(path,Color("ffcc80"),gauge*.43,true)
		draw_polyline(path,Color("b56b32"),gauge*.325,true)
		draw_polyline(path,Color("ffebb2"),gauge*.265,true)
		draw_polyline(path,Color("ffd58c"),gauge*.22,true)
	if light:
		draw_polyline(path,Color("ffe514ba"),gauge*.48,true)
		draw_polyline(path,Color("fffdb1"),gauge*.11,true)
	draw_set_transform(Vector2.ZERO)

func tracks(at:Vector2,t:Vector3i,unit:float,theme=0,on_path:=false):
	var dirs=Rail.ports(t)
	if t.x==Rail.BRIDGE:
		wood(at,1,3,unit,theme)
		wood(at,0,2,unit,theme)
		for y in [-.315,.315]:
			var q=at+Vector2(0,y*unit)
			draw_line(q-Vector2(unit*.48,0),q+Vector2(unit*.48,0),Color("8b1b15"),9,true)
			draw_line(q-Vector2(unit*.48,2),q+Vector2(unit*.48,-2),RED,5,true)
	else:
		wood(at,dirs[0],dirs[1],unit,theme)
		if t.x==Rail.POINTS:
			wood(at,dirs[0],dirs[2],unit,theme)
			if on_path: wood(at,dirs[0],dirs[1+t.z],unit,theme,true)

func joins_and_knobs(at:Vector2,p:Vector2i,t:Vector3i):
	for dir in Rail.ports(t):
		var side=Vector2(Rail.STEP[dir])
		var pos=at+side*TILE*.5
		var orth=side.orthogonal()
		var linked=board.joins(p,dir)
		if linked and dir>=2: continue
		var col=Color("98572f")
		if not linked and page==EDIT:
			open_ends=true
			draw_circle(pos,13+sin(age*4),Color("ffed6373"))
		draw_line(pos+orth*24,pos-orth*24,col,1.8,true)
		draw_circle(pos+side*5,9,col,true,-1,true)
		draw_circle(pos+side*5,7.3,Color("ffcc80"),true,-1,true)
		draw_line(pos-side*3,pos+side*5,Color("ffcc80"),9)

func lever_tip(p:Vector2i) -> Vector2:
	var t=board.tiles[p]
	return cell_pos(p)+Vector2(Rail.STEP[Rail.ports(t)[1+t.z]])*29

func lever(p:Vector2i):
	var base=cell_pos(p)
	draw_circle(base,16,NAVY,true,-1,true)
	draw_circle(base,12,Color("cac9a7"),true,-1,true)
	var line=lever_tip(p)-base
	draw_line(base,base+line,NAVY,9,true)
	draw_line(base,base+line,Color("f6ddaf"),4,true)
	draw_circle(base+line,14,Color("882308"),true,-1,true)
	draw_circle(base+line,11,RED,true,-1,true)
	draw_circle(base+line-Vector2(2,3),4,CREAM,true,-1,true)
	if page==RUN and turnpos==p:
		draw_circle(base,38+sin(age*4)*3,GOLD,false,5,true)

func tile_icon(t:int,mid:Vector2,w:float,rot:=0):
	match t:
		Rail.BRIDGE: prop(3,mid,w)
		Rail.TUNNEL: prop(4,mid,w)
		Rail.STATION: station_sprite(stop_kind,mid,w)
		Rail.ERASE: icon("erase",mid,w*.72,TEAL)
		Rail.START: icon("flag",mid,w*.67,TEAL)
		_: tracks(mid,Vector3i(t,rot,0),w)

func show_grass():
	draw_texture_rect(GRASS,AREA,false,Color(.86,1.0,1.0))
	draw_rect(AREA,Color("60c58940"))
	# The board is a fixed play mat. Only build mode has grid lines.
	if page==EDIT:
		for x in Rail.W+1:
			draw_line(EDGE+Vector2(x*TILE,0),EDGE+Vector2(x*TILE,Rail.H*TILE),Color("27774675"),1.8,true)
		for y in Rail.H+1:
			draw_line(EDGE+Vector2(0,y*TILE),EDGE+Vector2(Rail.W*TILE,y*TILE),Color("27774675"),1.8,true)
		box(Rect2(EDGE,Vector2(Rail.W,Rail.H)*TILE),Color.TRANSPARENT,8,Color("24794088"),3)
	for item in [[9,6,8,80],[2,5,2,79],[15,2,2,73],[9,0,2,76],[5,4,2,81],[10,4,2,65],[4,2,5,89],[6,6,2,70]]:
		var v=Vector2i(item[0],item[1])
		if board.tiles.has(v) or board.stops.has(v): continue
		if page==EDIT and (grid_at(pointer)==v or keycell==v): continue
		prop(item[2],cell_pos(v),item[3],0,1.0)
	for v in [Vector2i(14,5),Vector2i(14,3),Vector2i(12,4),Vector2i(15,4),Vector2i(10,5)]:
		if board.tiles.has(v) or board.stops.has(v) or board.tiles.has(v+Vector2i.LEFT) or board.tiles.has(v+Vector2i.RIGHT): continue
		if page==EDIT and (grid_at(pointer)==v or keycell==v): break
		var basilica=cell_pos(v)
		if board.tiles.has(v+Vector2i.UP): basilica.y+=TILE*.5
		prop(1,basilica,173)
		if page==RUN: register("basilica",Rect2(basilica-Vector2(75,77),Vector2(150,154)))
		break
	for v in [Vector2i(3,3),Vector2i(4,6),Vector2i(11,5),Vector2i(6,5),Vector2i(14,3)]:
		if board.tiles.has(v) or board.stops.has(v) or board.tiles.has(v+Vector2i.UP): continue
		if page==EDIT and (grid_at(pointer) in [v,v+Vector2i.UP] or keycell in [v,v+Vector2i.UP]): break
		var mid=cell_pos(v)-Vector2(0,44 if board.tiles.has(v+Vector2i.DOWN) else 34)
		sprite(CORNELLA,TOWER,mid,72)
		if page==RUN: register("miranda",Rect2(mid-Vector2(43,83),Vector2(86,166)))
		box(Rect2(mid+Vector2(-67,74),Vector2(134,28)),TEAL,12,CREAM,2)
		label("LA MIRANDA",mid+Vector2(0,88),19,CREAM,121)
		break
	for cell in [Vector2i(0,0),Vector2i(6,4),Vector2i(Rail.W-1,Rail.H-1),Vector2i(0,Rail.H-1),Vector2i(Rail.W-1,0),Vector2i(7,2)]:
		if not board.tiles.has(cell) and not board.stops.has(cell):
			box(Rect2(cell_pos(cell)-Vector2(23,23),Vector2(46,46)),Color("86a467"),8,Color("cbe4a9"),3)
			panot(cell_pos(cell),32,Color("e8ecc5"))

func stop_display_cell(p:Vector2i) -> Vector2i:
	if not board.tiles.has(p): return p
	var part=board.tiles[p]
	var side=Vector2i.RIGHT if part.x in [Rail.STRAIGHT,Rail.TUNNEL] and part.y==1 else (Vector2i.DOWN if p.y>=Rail.H-3 else Vector2i.UP)
	for offset in [side,-side,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var neighbor=p+offset
		if board.valid(neighbor) and not board.tiles.has(neighbor) and not board.stops.has(neighbor): return neighbor
	return p

func station_at_position(p:Vector2i) -> Vector2i:
	if not board.stops.has(p) and not board.tiles.has(p):
		for step in Rail.STEP:
			var q=p+step
			if board.stops.has(q) and stop_display_cell(q)==p: return q
	return p

func show_stop(p:Vector2i,id:int):
	var dest=stop_display_cell(p)
	var mid=cell_pos(dest)
	var packed=board.tiles.has(dest)
	for neighbor in [dest+Vector2i.RIGHT,dest+Vector2i.LEFT]:
		if board.tiles.has(neighbor) or board.stops.has(neighbor): packed=true
		if neighbor!=p and station_at_position(neighbor)!=neighbor: packed=true
	if board.tiles.has(p) and dest!=p:
		mid+=Vector2(p-dest)*4
	elif board.tiles.has(p):
		mid.y+=-32 if p.y>0 else 31
	var width=72 if packed else 115
	var school=id==Rail.Stop.ESCOLA
	station_sprite(id,mid-Vector2(0,9),width)
	var sign=mid+Vector2(0,16 if packed else 26)
	sign.x=clampf(sign.x,86,1514)
	sign.y=clampf(sign.y,117,846)
	var w=84 if packed else 164 if school else 144 if id>=3 else 123
	var h=42 if school else 30
	box(Rect2(sign-Vector2(w,h)*.5,Vector2(w,h)),TEAL,10,CREAM,2)
	if school:
		label("ESCOLA",sign-Vector2(0,9),16,CREAM,w-10)
		label("SAGRADA FAMÍLIA",sign+Vector2(0,8),16,CREAM,w-9)
	else: label(STOPS[id],sign,21,CREAM,w-10)

func parked_car(p:Vector2i,kind:int,preview:=false):
	var tile=board.tiles[p]
	var dirs=Rail.ports(tile)
	var pose=Rail.pose(p,dirs[0],dirs[1],Rail.length_of(dirs[0],dirs[1])*.5)
	var at=EDGE+Vector2(pose.x,pose.y)*TILE
	var angle=wrapf(pose.z,-PI*.5,PI*.5)
	var w=66
	if p==board.origin:
		# A badge on the cab means the car will be coupled before departure.
		angle=0
		w=49
		at=cell_pos(p)+Vector2(-20,-26 if p.y>0 else 26)
	draw_circle(at,w*.54,Color("fff0a5ec"))
	draw_circle(at,w*.54,GOLD,false,3,true)
	wagon(kind,at,w,angle,.55 if preview else 1.0)

func draw_route():
	open_ends=false
	show_grass()
	var theme=train if page==RUN and train in [3,4] else 0
	for p in board.tiles:
		var t=board.tiles[p]
		var at=cell_pos(p)
		tracks(at,t,TILE,theme,page==RUN or (t.x==Rail.POINTS and t.z==1))
	if theme==0:
		for p in board.tiles: joins_and_knobs(cell_pos(p),p,board.tiles[p])
	for p in board.tiles:
		var t=board.tiles[p]
		var at=cell_pos(p)
		match t.x:
			Rail.POINTS: lever(p)
			Rail.BRIDGE:
				if page==EDIT: prop(3,at-Vector2(0,14),96)
			Rail.TUNNEL:
				if page==EDIT: prop(4,at-Vector2(0,10),93)
	for p in board.stops: show_stop(p,board.stops[p])
	for p in board.wagons:
		if p!=board.origin: parked_car(p,board.wagons[p])
	if page==EDIT:
		if board.origin!=INVALID:
			var from=cell_pos(board.origin)
			var v=Vector2(Rail.STEP[board.forward])
			vehicle(train,from-Vector2(0,4),loco_width(),0,0.0 if board.forward%2==0 else v.angle(),board.forward==2)
			draw_set_transform(from+v*49,v.angle())
			poly([Vector2(-4,-10),Vector2(11,0),Vector2(-4,10)],TEAL)
			draw_set_transform(Vector2.ZERO)
			if board.wagons.has(board.origin): parked_car(board.origin,board.wagons[board.origin])
		var cursor=keycell if keycell!=INVALID else grid_at(pointer)
		if cue!=INVALID and board.valid(cue):
			var q=cell_pos(cue)
			box(Rect2(q-CELL_BOX*.5,CELL_BOX),Color("ffe94c66"),16,GOLD,4)
			var where=q+Vector2(0,(-54+sin(age*5)*5) if cue.y>0 else 56)
			draw_set_transform(where,PI/2 if cue.y>0 else -PI/2)
			poly([Vector2(-20,-17),Vector2(9,0),Vector2(-20,17)],TEAL)
			poly([Vector2(-17,-11),Vector2(4,0),Vector2(-17,11)],GOLD)
			draw_set_transform(Vector2.ZERO)
		if board.valid(cursor) and popup=="":
			var mid=cell_pos(cursor)
			box(Rect2(mid-CELL_BOX*.5,CELL_BOX),Color("ffffbe66"),12,Color("ffffdd"),4)
			var preview=int(held.right(1)) if held.begins_with("tool") else tool
			if preview==Rail.WAGON and board.can_park(cursor) and not board.wagons.has(cursor):
				parked_car(cursor,wagon_kind,true)
			if not board.tiles.has(cursor) and not board.stops.has(cursor) and station_at_position(cursor)==cursor and preview<Rail.ERASE:
				var angle=orient if preview==tool else 1+4*point_hand if preview==Rail.POINTS else 0
				var pick=board.suggest(cursor,preview,angle)
				tile_icon(preview,mid,79,pick.y)
	else:
		for p in tokens:
			var loc=cell_pos(p)
			draw_circle(loc,33,Color("ffcc0c88"))
			draw_circle(loc,29+3*sin(age*4),Color("fff4b1"),false,4,true)
			vehicle(train,loc,57,1)
		show_convoy()
		for p in board.tiles:
			var piece=board.tiles[p]
			if piece.x==Rail.TUNNEL: prop(4,cell_pos(p)-Vector2(0,12),105)
			if piece.x==Rail.BRIDGE:
				var pos=cell_pos(p)
				for i in [-1,1]:
					draw_line(pos+Vector2(i*41,-25),pos+Vector2(i*41,31),Color("aa3524"),7,true)
				draw_arc(pos+Vector2(0,18),43,-PI,0,24,RED,6,true)
		if train==4:
			for p in board.tiles:
				var part=board.tiles[p]
				var dirs=Rail.ports(part)
				for j in (2 if part.x in [Rail.POINTS,Rail.BRIDGE] else 1):
					var a=dirs[2] if j==1 and part.x==Rail.BRIDGE else dirs[0]
					var b=dirs[1] if j==0 else dirs.back()
					draw_set_transform(cell_pos(p))
					if patterns.has([a,b,TILE]):
						draw_polyline(patterns[[a,b,TILE]],Color("d4ffff30"),50,true)
					draw_set_transform(Vector2.ZERO)

func show_convoy():
	var standard=car_count-coupled.size()
	for i in range(car_count,-1,-1):
		var pos=board.sample((i*77.0+4.0+(loco_width()-98.0)*.5)/TILE if i>0 else 0)
		if pos==null: continue
		var point=EDGE+Vector2(pos.x,pos.y)*TILE
		var ang=wrapf(pos.z,-PI,PI)
		var mirror=abs(ang)>PI*.5
		if mirror: ang=wrapf(ang+PI,-PI,PI)
		draw_circle(point+Vector2(0,5),23,SHADOW)
		var w=loco_width() if i==0 else 81 if train==TRAM else 78
		if train in [3,4]: point.y+=sin(age*5)*2
		if i==0 and train in [3,4] and speed==5 and not calm and not paused and not board.stopped:
			draw_wake(point,pos.z)
		if i>standard:
			wagon(coupled[i-standard-1],point,w,ang)
		else:
			var tram_section=(2 if i==standard and i>0 else 1 if i>0 else 0) if train==TRAM else i
			vehicle(train,point,w,tram_section,ang,mirror)
		if i==0 and whistle_time>0 and not calm:
			for ring in 2:
				draw_arc(point-Vector2(0,14),28+ring*13+(1-whistle_time)*27,-2.1,-1.0,12,CREAM,4,true)

func table_header():
	btn("home",Rect2(18,12,77,75),"",CREAM,"home")
	engine_button(Rect2(108,12,386,75),32)
	if page==EDIT:
		btn("saves",Rect2(509,12,236,75),"MI MAQUETA",CREAM,"folder",28)
		btn("challenges",Rect2(760,12,204,75),"RETOS",GOLD,"star",32)
		btn("undo",Rect2(1072,12,78,75),"",CREAM,"undo")
		btn("redo",Rect2(1160,12,78,75),"",CREAM,"redo")
		btn("rotate",Rect2(1248,12,160,75),"GIRAR",CREAM,"rotate",25)
		btn("sound",Rect2(1418,12,78,75),"",CREAM,"silent" if muted else "sound")
		btn("help",Rect2(1506,12,76,75),"?",CREAM,"",48)
		if save_flash>0: icon("star",Vector2(1016,51),38,GOLD)
		box(Rect2(36,875,1176,117),CREAM,35,Color("995a29"),3)
		for i in 9:
			var r=Rect2(47+i*129,882,121,102)
			btn("tool"+str(i),r,"",GOLD if tool==i else CREAM,"",28,tool==i)
			if i==Rail.WAGON:
				wagon(wagon_kind,r.get_center()-Vector2(0,14),70)
				label("VAGONES",r.get_center()+Vector2(0,29),21,TEAL,109)
			elif i in [Rail.POINTS,Rail.STATION]:
				tile_icon(i,r.get_center()-Vector2(0,15),61,orient if tool==i else 1+4*point_hand)
				label("DESVÍOS" if i==Rail.POINTS else "PARADAS",r.get_center()+Vector2(0,29),22,TEAL,120)
			else:
				tile_icon(i,r.get_center()-Vector2(0,3),84,orient if tool==i else 0)
		btn("start",Rect2(1225,875,350,117),"INICIAR",GREEN,"play",52)
	else:
		if duel: plaque(Rect2(507,13,327,73),"NIVEL %d    ·    VAGONES %d/%d"%[level+1,collected,goal_count],25,false)
		if note_time>0 and popup=="":
			plaque(Rect2(840,13,466,73) if duel else Rect2(521,13,781,73),note,32,not duel)
		elif not duel:
			if not board.wagons.is_empty() or not coupled.is_empty():
				box(Rect2(510,13,800,73),TEAL,26,CREAM,3)
				var first=910-(coupled.size()+board.wagons.size()-1)*44
				var cars=coupled+board.wagons.values()
				for i in cars.size():
					var at=Vector2(first+i*88,49)
					if i<coupled.size(): draw_circle(at,30,GOLD)
					wagon(cars[i],at,72,0,1.0 if i<coupled.size() else .45)
			else: plaque(Rect2(545,13,300,73),"MARTIN EXPRES",29)
		btn("sound",Rect2(1325,12,77,75),"",CREAM,"silent" if muted else "sound")
		btn("pause",Rect2(1418,12,160,75),"SIGUE" if paused else "PAUSA",GREEN if paused else CREAM,"play" if paused else "pause",26)
		btn("edit",Rect2(24,878,310,108),"TALLER",CREAM,"tool",40)
		btn("points",Rect2(354,878,253,108),"DESVÍO",GOLD,"branch",34)
		btn("minus",Rect2(657,878,105,108),"",CREAM,"minus")
		box(Rect2(774,892,230,73),TEAL,25,CREAM,3)
		for i in 5: icon("play",Vector2(809+i*41,929),31,GOLD if i<speed else Color("367975"))
		btn("plus",Rect2(1016,878,105,108),"",CREAM,"plus")
		btn("horn",Rect2(1138,878,189,108),"PITAR",GOLD if whistle_time<=0 else GREEN,"whistle",29,whistle_time>0)
		btn("reset_run",Rect2(1343,878,221,108),"INICIO",BLUE,"again",32)
		if paused: plaque(Rect2(625,423,350,106),"PAUSA",48)

func cab_offset(heading:float,local:Vector2) -> Vector2:
	# The locomotive sprite mirrors its nose when travelling left.
	if cos(heading)<-.001: local.y=-local.y
	return local.rotated(heading)

func draw_wake(pos:Vector2,heading:float):
	draw_set_transform(pos,heading)
	for i in 9:
		var cycle=fposmod(travel_time*2.7+.23*i,1.0)
		var a=Vector2(-28-99*cycle,(1 if i%2 else -1)*(8+4*(i%4)))
		draw_line(a,a-Vector2(29+5*(i%3),0),Color(.95,1,1,sin(cycle*PI)*.83),3,true)
	draw_set_transform(Vector2.ZERO)

func particle_effects():
	if calm: return
	if flare>0 and popup=="":
		# One soft pulse restricted to the periphery, with a clear centre.
		var k=1.0-flare/.88
		var strength=sin(k*PI)
		for i in 40:
			draw_rect(AREA.grow(-2*i-1),Color(.68,.97,1,(1.0-i*.025)*strength*.49),false,2)
		for i in 32:
			var v=Vector2.RIGHT.rotated(TAU*(i+.33)/32.0)
			var radius=1.0/maxf(absf(v.x)/800.0,absf(v.y)/500.0)
			var p=AREA.get_center()+v*radius
			var ray=v*(110+fposmod(i*43,118))*(1.15-k)
			draw_line(p,p-ray,Color(1,1,1,.62*strength),3+(i%3),true)
	for flake in ribbons:
		var t=flake[2]
		var strength=1.0-t/flake[4]
		var p=flake[0]+flake[1]*t+Vector2(0,321*t*t)
		var col=Color(.28,.92,1,strength) if flake[3] else Color(1,.51,.05,strength)
		if flake[3] and t<.11:
			draw_line(flake[0],p,col,2,true)
			draw_circle(flake[0],9,Color(.2,.94,1,.14),true,-1,true)
		var tail=p-flake[1].normalized()*(9 if flake[3] else 17)
		if not flake[3]: draw_line(p,tail,Color(.92,.2,0,strength*.76),6,true)
		draw_line(p,tail,col,4,true)
		draw_circle(p,2.7,Color(1,1,.82,strength),true,-1,true)
	for heart in hearts:
		var u=heart[1]/HEART_LIFETIME
		var drift=sin(heart[2]+u*5.0)
		var size=1.6 if page==HILL else 1.0
		var center=heart[0]+Vector2(-13+12*drift,-102)*u*size
		steam_heart(center,(16+34*sqrt(u))*size,1-smoothstep(.55,1.0,u),drift*.16)
	for cloud in smoke:
		var t=cloud[1]
		var center=cloud[0]+Vector2(-17*t+7*sin(6*t),-73*t)
		for i in 3:
			var at=center+Vector2(-1+i,-.67 if i==1 else 0)*(5+9*t)
			draw_circle(at,6+12*t,Color(.28,.38,.45,.18*(1-t)),true,-1,true)
			draw_circle(at-Vector2(0,3),5+11*t,Color(.98,1,1,.94*(1-t)),true,-1,true)
