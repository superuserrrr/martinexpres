extends Node2D
const Rail = preload("res://src/railway.gd")
const Sound = preload("res://src/sounds.gd")
const TRAINS = preload("res://art/trenes.png")
const TRAM = 5
const ROSE = 6
const MINE = 7
const WORLD = preload("res://art/mundo.png")
const STEAM_NAMES=["EL TREN FAVORITO DE MARTÍN","DARJEELING B","MATARÓ","MALLARD","D51","BIG BOY"]
const PLACES=["BARCELONA","INDIA","ESPAÑA","REINO UNIDO","JAPÓN","ESTADOS UNIDOS"]
const STEAM_WIDTH=[98,71,91,117,112,140]
const FLUES=[Vector2(28,-21),Vector2(21,-24),Vector2(32,-26),Vector2(40,-21),Vector2(34,-24),Vector2(42,-21)]
const WAGON_NAMES=["PASAJEROS","CARBÓN","PUERTO","MERCANCÍAS","TRONCOS","CISTERNA"]
const PINK = preload("res://art/rosa.png")
const PINK_ENGINE = Rect2(11,128,647,385)
const PINK_TENDER = Rect2(686,171,550,334)
const PINK_CAR = Rect2(12,735,627,409)
const VAPOR_HEART = Rect2(648,689,597,486)
const RASPBERRY = Color("a31455")
const LOCAL = preload("res://art/trambaix.png")
const TRAM_CAB = Rect2(19,125,704,292)
const TRAM_MIDDLE = Rect2(810,21,703,396)
const HOMES = [Rect2(23,503,480,510),Rect2(533,488,467,522),Rect2(1020,521,493,494)]
const FAST = preload("res://art/alta.png")
const CORNELLA = preload("res://art/cornella.png")
const ITEMS = preload("res://art/ciudad.png")
const CARGO = preload("res://art/puerto.png")
const SKY = preload("res://art/tibidabo.png")
const COVER = preload("res://art/inicio.png")
const TYPE = preload("res://art/Fredoka.ttf")
const AREA = Rect2(0,0,1600,1000)
const TEAL = Color("004943")
const NAVY = Color("063638")
const CREAM = Color("fff3c9")
const GOLD = Color("ffbf23")
const GREEN = Color("20a626")
const RED = Color("ec4929")
const BLUE = Color("009cce")
const SHADOW = Color(0.10,0.12,0.08,0.24)
const NAMES = ["EL TREN FAVORITO DE MARTÍN","EL TREN DE PAPÁ","ELÉCTRICO","MAGLEV","HYPERLOOP","TRANVÍA","TREN ESPECIAL ROSA","TREN DE LA MINA"]
const ELECTRICS = ["AVE","IRYO","RODALIES"]
const STOPS = ["SANTS","CORNELLÀ","ESCOLA SAGRADA FAMÍLIA","CASA AVIS","CASA YAYOS","CASA PRIMA"]
const PICK_VOICE = {
	"vapor":["martin","india","mataro","mallard","d51","bigboy"],
	"vagones":["viajeros","carbon","puerto_carga","carga","troncos","cisterna"],
	"electricos":["ave","iryo","rodalies"],"paradas":["nom_sa","nom_co","nom_es","nom_av","nom_ya","nom_pr"],"vias":["izquierda","derecha"]}
const FAST_LOCO = [Rect2(18,132,750,345),Rect2(18,572,750,345)]
const FAST_CAR = [Rect2(777,193,745,284),Rect2(777,633,745,284)]
const TOWER = Rect2(176,10,277,622)
const STATIONS = [Rect2(22,83,390,300),Rect2(610,90,638,492),Rect2(0,699,625,499)]
const ENGINE = [Rect2(67,58,530,267),Rect2(22,380,593,242),Rect2(30,662,577,267),Rect2(11,1019,610,199),Rect2(642,1024,603,171)]
const CARS = [Rect2(709,78,462,250),Rect2(701,377,479,244),Rect2(650,715,580,216)]
const OBJECT = [Rect2(22,83,390,300),Rect2(431,15,392,386),Rect2(851,51,394,347),
 Rect2(8,472,400,320),Rect2(412,457,415,337),Rect2(860,442,370,359),
 Rect2(45,864,340,355),Rect2(461,875,322,326),Rect2(831,901,400,275)]
var font = FontVariation.new()
var cache := {}
var text_metrics := {}
var hits := []
var hot := ""
var held := ""
var age := 0.0
var train := 1
var pink_name:String=ProjectSettings.get_setting("trains/pink_name",NAMES[ROSE])
var steam := 0
var wagon_kind := 0
var electric := 0
var stop_kind := Rail.Stop.SANTS
var point_hand := 0
var choice := 0
var muted := false
var board := Rail.new()
var snd := Sound.new()
var calm := false

func init_style():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font.base_font=TYPE
	font.variation_opentype={0x77676874:650.0}

func label(txt:String,p:Vector2,size:int,col:Color=TEAL,limit:float=1600,outline:int=0):
	var key=[txt,size,limit]
	if not text_metrics.has(key):
		var width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if width>limit:
			size=maxi(11,int(size*limit/width))
			width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if text_metrics.size()>=512: text_metrics.clear()
		text_metrics[key]=[size,Vector2(-width*.5,(font.get_ascent(size)-font.get_descent(size))*.5-1)]
	var metrics=text_metrics[key]
	size=metrics[0]
	var base=(p+metrics[1]).round()
	if outline>0: draw_string_outline(font,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,NAVY)
	draw_string(font,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func box(rect:Rect2,col:Color,radius:int=20,line:Color=Color.TRANSPARENT,stroke:int=0):
	var key=[col,radius,line,stroke]
	if not cache.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=col
		style.set_corner_radius_all(radius)
		style.corner_detail=10
		style.border_color=line
		style.set_border_width_all(stroke)
		cache[key]=style
	draw_style_box(cache[key],rect)

func register(id:String,r:Rect2):
	hits.append([id,r])

func button_at(p:Vector2) -> String:
	for i in range(hits.size()-1,-1,-1):
		if hits[i][1].has_point(p): return hits[i][0]
	return ""

func bevel(rect:Rect2,tone:Color,radius:int=28,selected:=false):
	var rim=GOLD if selected else Color("fff6d9")
	box(Rect2(rect.position+Vector2(0,6),rect.size),SHADOW,radius)
	box(rect,Color("d19a43") if tone==CREAM else tone.darkened(.4),radius,Color("744b29") if tone==CREAM else NAVY,2)
	box(Rect2(rect.position+Vector2(2,1),rect.size-Vector2(4,7)),tone.lightened(.42),radius-2,rim,4)
	box(Rect2(rect.position+Vector2(6,9),rect.size-Vector2(12,19)),tone,radius-6)
	if selected: box(rect.grow(2),Color.TRANSPARENT,radius+2,GOLD,4)

func btn(id:String,r:Rect2,txt:String="",tone:Color=CREAM,ic:String="",size:int=32,selected:=false):
	register(id,r)
	if held==id: r.position.y+=4
	var color=tone.lightened(.14) if hot==id and id!="" else tone
	bevel(r,color,roundi(min(36,r.size.y*.48)),selected)
	var mid=r.get_center()+Vector2(0,-2)
	var ink=TEAL if tone==CREAM or tone==GOLD else Color("fff8e0")
	var gap=0
	if not ic.is_empty():
		var extent=min(44,r.size.y*.45)
		var where=mid
		if txt!="":
			gap=extent+12
			where.x=r.position.x+22+extent/2
		icon(ic,where,extent,ink)
	if txt!="": label(txt,mid+Vector2(gap*0.5,0),size,ink,r.size.x-30-gap)

func plaque(r:Rect2,txt:String,size:int=34,flower:=true):
	box(Rect2(r.position+Vector2(1,5),r.size),SHADOW,28)
	box(r,TEAL,28,CREAM,4)
	if flower: panot(Vector2(r.position.x+41,r.get_center().y),40,CREAM)
	label(txt,r.get_center()+Vector2(26 if flower else 0,0),size,CREAM,r.size.x-(90 if flower else 26))

func panot(at:Vector2,d:float,c:Color):
	for x in [-1,1]:
		for y in [-1,1]:
			draw_circle(at+Vector2(x,y)*d*.222,d*.233,c,false,d*.1,true)
	draw_circle(at,d*.115,c,true,-1,true)

func poly(points:Array,ink:Color):
	draw_colored_polygon(PackedVector2Array(points),ink)

func icon(id:String,at:Vector2,width:float,c:Color):
	draw_set_transform(at,0,Vector2.ONE*width/40)
	match id:
		"play": poly([Vector2(-12,-19),Vector2(19,0),Vector2(-12,19)],c)
		"pause":
			for x in [-13,4]: box(Rect2(x,-16,10,32),c,3)
		"home":
			poly([Vector2(-22,-1),Vector2(0,-21),Vector2(22,-1),Vector2(14,-1),Vector2(14,17),Vector2(4,17),Vector2(4,4),Vector2(-4,4),Vector2(-4,17),Vector2(-14,17),Vector2(-14,-1)],c)
		"close","plus","minus":
			var v=Vector2(14,14) if id=="close" else Vector2(16,0)
			draw_line(-v,v,c,7,true)
			if id!="minus": draw_line(-v.orthogonal(),v.orthogonal(),c,7,true)
		"heart":
			for x in [-8,8]: draw_circle(Vector2(x,-6),11,c,true,-1,true)
			poly([Vector2(-17,0),Vector2(17,0),Vector2(0,19)],c)
		"undo","redo","again","rotate":
			var f=-1 if id in ["redo","rotate"] else 1
			draw_arc(Vector2.ZERO,14,-2.36 if f==1 else -3.72,0.6+PI if f==1 else 2.36,26,c,6,true)
			poly([Vector2(-19*f,-2),Vector2(-17*f,-21),Vector2(-1*f,-7)],c)
		"whistle":
			box(Rect2(-20,-6,16,12),c,3)
			poly([Vector2(-7,-6),Vector2(12,-16),Vector2(12,16),Vector2(-7,6)],c)
			draw_line(Vector2(13,-18),Vector2(13,18),c,4,true)
			draw_arc(Vector2(-9,8),8,-.4,3.8,14,c,4,true)
			draw_line(Vector2(18,-7),Vector2(23,-11),c,3,true)
			draw_line(Vector2(18,0),Vector2(25,0),c,3,true)
			draw_line(Vector2(18,7),Vector2(23,11),c,3,true)
		"sound","silent","horn":
			poly([Vector2(-21,-6),Vector2(-13,-6),Vector2(1,-17),Vector2(1,17),Vector2(-13,6),Vector2(-21,6)],c)
			if id=="silent": draw_line(Vector2(-14,19),Vector2(18,-19),RED,6,true)
			else:
				for radius in [10,18]: draw_arc(Vector2.ZERO,radius,-.78,.78,15,c,4,true)
		"flag":
			draw_line(Vector2(-13,-19),Vector2(-13,20),c,5,true)
			poly([Vector2(-11,-18),Vector2(18,-10),Vector2(-11,1)],RED)
		"folder":
			box(Rect2(-20,-14,18,16),c,4)
			box(Rect2(-20,-9,40,26),c,5)
		"erase":
			poly([Vector2(-21,6),Vector2(3,-18),Vector2(21,-2),Vector2(1,18),Vector2(-9,18)],Color("ee6f65"))
			poly([Vector2(-21,6),Vector2(-12,-3),Vector2(5,14),Vector2(1,18),Vector2(-9,18)],Color("487d9a"))
		"star":
			var pts=[]
			for i in 10: pts.append(Vector2.UP.rotated(i*PI/5)*(22 if i%2==0 else 10))
			poly(pts,c)
		"tool":
			draw_line(Vector2(-14,15),Vector2(8,-7),c,9,true)
			draw_arc(Vector2(8,-7),9,-.15,PI*1.54,24,c,7,true)
			draw_circle(Vector2(-13,14),6,c,true,-1,true)
		"branch":
			draw_line(Vector2(0,20),Vector2(0,-17),c,5,true)
			draw_line(Vector2(0,7),Vector2(18,-12),c,5,true)
			draw_circle(Vector2(0,-16),5,c)
			draw_circle(Vector2(17,-12),5,c)
		"train":
			box(Rect2(-16,-19,32,31),c,8)
			box(Rect2(-11,-12,22,10),TEAL,2)
			for x in [-9,9]:
				draw_circle(Vector2(x,5),3,GOLD)
				draw_line(Vector2(x,9),Vector2(x*1.65,19),c,4)
		"back":
			draw_line(Vector2(-16,0),Vector2(18,0),c,7)
			draw_polyline([Vector2(-1,-16),Vector2(-17,0),Vector2(-1,16)],c,7,true)
		_: panot(Vector2.ZERO,38,c)
	draw_set_transform(Vector2.ZERO)

func sprite(texture:Texture2D,source:Rect2,at:Vector2,width:float,angle:float=0,flip:=false,alpha:=1.0,height:=0.0):
	var size=Vector2(width,height if height>0 else width*source.size.y/source.size.x)
	draw_set_transform(at,angle,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(texture,Rect2(-size/2,size),source,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func prop(i:int,at:Vector2,w:float,ang:=0.0,opacity:=1.0):
	sprite(ITEMS,OBJECT[i],at,w,ang,false,opacity)

func station_sprite(id:int,at:Vector2,w:float):
	if id>=Rail.Stop.AVIS:
		sprite(LOCAL,HOMES[id-Rail.Stop.AVIS],at,w*.76)
	else: sprite(ITEMS if id==Rail.Stop.SANTS else CORNELLA,STATIONS[id],at,w)

# Atlas cells are 360 x 140 design units with artwork rendered at 3x.
func world_rect(id:int) -> Rect2:
	var width=[170,214,276,264,333,180,211,163,213,201,211,203][id]
	var top=[4,0,9,6,12,5,12,7,18,9,9,6][id]
	return Rect2(3*(8+360*(id%2)),3*(2+top+140*floori(id/2.0)),3*(width+4),3*(134-top))

func wagon(kind:int,at:Vector2,width:float,angle:=0.0,alpha:=1.0):
	sprite(WORLD,world_rect(6+kind),at,width,angle,false,alpha)

func loco_width() -> float:
	if train==0: return STEAM_WIDTH[steam]
	if train==MINE: return 78
	if train==TRAM: return 87
	return 106 if train in [3,4] else 98

func steam_vehicle(model:int,at:Vector2,width:float):
	if model==0: sprite(TRAINS,ENGINE[0],at,width)
	else: sprite(WORLD,world_rect(model-1),at,width)

func whistle(n:int,model:=-1) -> String:
	if n==0: return Sound.WHISTLES[steam if model<0 else model]
	if n==2: return Sound.ELECTRIC_HORNS[electric if model<0 else model]
	return "horn"+str(n)

func engine_name() -> String:
	if train==0: return STEAM_NAMES[steam]
	if train==ROSE: return pink_name
	return ELECTRICS[electric] if train==2 else NAMES[train]

func engine_button(rect:Rect2,size:int):
	var badge="heart" if train in [1,ROSE] else "star" if train==0 else "train"
	btn("depot",rect,engine_name(),RASPBERRY if train==ROSE else TEAL,badge,size)

func steam_heart(at:Vector2,width:float,alpha:=1.0,tilt:=0.0):
	sprite(PINK,VAPOR_HEART,at,width,tilt,false,alpha)

func engine_voice(n:int) -> String:
	if n==0: return PICK_VOICE.vapor[steam]
	return PICK_VOICE.electricos[electric] if n==2 else Sound.NAMES[n]

func engine_source(n:int) -> Rect2:
	if n==0 and steam>0: return world_rect(steam-1)
	if n==MINE: return world_rect(5)
	if n==ROSE: return PINK_ENGINE
	if n==TRAM: return TRAM_CAB
	return FAST_LOCO[electric] if n==2 and electric<2 else ENGINE[n]

func electric_vehicle(model:int,at:Vector2,w:float,coach:=false,ang:=0.0,flip:=false):
	if model==2:
		sprite(TRAINS,CARS[2] if coach else ENGINE[2],at,w,ang,flip)
	else:
		sprite(FAST,FAST_CAR[model] if coach else FAST_LOCO[model],at,w,ang,flip)

func vehicle(n:int,at:Vector2,w:float,i:=0,ang:=0.0,flip:=false):
	if n==MINE:
		if i==0: sprite(WORLD,world_rect(5),at,w,ang,flip)
		else: wagon(Rail.Wagon.COAL,at,w,ang)
	elif n==0 and steam>0:
		if i==0: sprite(WORLD,world_rect(steam-1),at,w,ang,flip)
		else: wagon(Rail.Wagon.COAL if steam>=4 else Rail.Wagon.PASSENGERS,at,w,ang)
	elif n==ROSE:
		sprite(PINK,PINK_ENGINE if i==0 else PINK_TENDER if i==1 else PINK_CAR,at,w,ang,flip)
	elif n==TRAM:
		if i==1:
			sprite(LOCAL,TRAM_MIDDLE,at+Vector2(0,-.074*w).rotated(ang),w,ang,flip)
		else: sprite(LOCAL,TRAM_CAB,at,w,ang,flip if i==0 else not flip)
	elif i>0 and n==1:
		# The diesel hauls containers from the port, never the steam tender.
		var j=(i-1)%4
		sprite(CARGO,Rect2(44+(j%2)*768,109+floori(j/2.0)*480,680,352),at,w,ang,flip)
	elif n==0 and i==1: sprite(TRAINS,CARS[1],at,w,ang,flip)
	elif n==0 and i>1: sprite(TRAINS,CARS[0],at,w,ang,flip)
	elif n==2: electric_vehicle(electric,at,w,i>0,ang,flip)
	else: sprite(TRAINS,ENGINE[n],at,w,ang,flip)
