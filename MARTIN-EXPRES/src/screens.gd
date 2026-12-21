extends "res://src/table.gd"

var depot_choice:=0
var challenge_choice:=0
var result:=""
var elapsed:=0.0
var flight:=0.0
var charging:=false
var power:=0.0
var launched:=false
var hill_x:=160.0
var goal:=1230.0
var crash_length:=4.85
var crash_clock:=0.0
var crash_tick:=0
var crash_direction:=0
var stage:=0
var roll_clock:=0.0
var music_status:=""

func welcome():
	draw_texture_rect(COVER,AREA,false)
	# Non-interactive maker's plate, clear of the main play button.
	box(Rect2(24,926,324,54),Color("003f3ef5"),21,CREAM,2)
	panot(Vector2(55,953),29,GOLD)
	label("Creado por superuser1",Vector2(204,953),24,CREAM,254)
	register("play",Rect2(366,770,869,207))
	register("sound",Rect2(1325,12,119,119))
	register("settings",Rect2(1461,12,119,119))
	if save_warning!="": plaque(Rect2(164,638,1272,85),save_warning,30,false)
	if hot=="play" or held=="play":
		box(Rect2(376,770,847,199),Color(1,1,1,.12),95,Color("ffffbc"),5)
	if muted:
		draw_line(Vector2(1343,109),Vector2(1410,41),RED,10,true)
	for j in 3:
		var sz=1.5+max(0,sin(age*2.7+j*2.1))*10
		var point=[Vector2(1053,511),Vector2(1140,101),Vector2(387,809)][j]
		icon("star",point,sz,Color.WHITE)
	if not calm:
		for i in 12:
			var frac=fmod(age*.32+i*.217,1.0)
			var pos=Vector2(977-392*frac,358-90*sqrt(frac)+sin(age+i)*10)
			draw_circle(pos,9+frac*21,Color(1,1,1,sin(frac*PI)*.21),true,-1,true)

func depot():
	draw_texture_rect(SKY,AREA,false)
	draw_rect(AREA,Color("00383b38"))
	btn("back",Rect2(25,18,88,84),"",CREAM,"back")
	plaque(Rect2(520,14,560,91),"MI COCHERA",50)
	btn("challenges",Rect2(1114,16,334,86),"RETOS",GOLD,"star",37)
	btn("sound",Rect2(1480,18,90,84),"",CREAM,"silent" if muted else "sound")
	var descriptions=["6 MÁQUINAS","DIÉSEL  ·  GASOIL","AVE  ·  IRYO  ·  RODALIES","LEVITACIÓN MAGNÉTICA","CÁPSULA EN UN TUBO","TRAMBAIX  ·  CORNELLÀ","CORAZONES DE VAPOR","VAGONETAS DE CARBÓN"]
	for i in NAMES.size():
		var rect=Rect2(44+(i%2)*765,124+floori(i/2.0)*214,746,196)
		var focus=depot_choice==i or hot=="train"+str(i)
		var tone=Color("ffe2ee") if i==ROSE else Color("fff3d4")
		if focus: tone=Color("fff0a0")
		btn("train"+str(i),rect,"",tone,"",30,focus)
		var mid=rect.get_center()
		var tint=RASPBERRY if i==ROSE else TEAL
		var title="VAPOR DEL MUNDO" if i==0 else pink_name if i==ROSE else NAMES[i]
		label(title,mid+Vector2(-61,-58),36,tint,503)
		label(descriptions[i],mid+Vector2(-61,65),21,Color("884720"),496)
		if i==0: icon("star",mid-Vector2(306,59),36,Color("ed9500"))
		if i in [1,ROSE]: icon("heart",mid-Vector2(332 if i==ROSE else 306,59),32,RED if i==1 else RASPBERRY)
		var x=mid.x-61
		var rail=mid.y+42
		if i==4:
			box(Rect2(x-219,rail-77,438,83),Color("a5e2e8"),40,Color("358696"),3)
		else:
			draw_line(Vector2(x-221,rail+2),Vector2(x+221,rail+2),Color("88502c") if i!=3 else TEAL,6,true)
			draw_line(Vector2(x-221,rail-1),Vector2(x+221,rail-1),Color("edb05d") if i!=3 else BLUE,3,true)
		if i==0:
			for j in 3:
				var model=[1,0,5][j]
				var w=[94,140,183][j]
				var h=[70,70,68][j]
				steam_vehicle(model,Vector2(x+[-165,-39,128][j],rail-h*.5),w)
		elif i in [3,4]:
			var shift=0.0 if calm else sin(age*2)*8
			vehicle(i,Vector2(x+shift,rail-37),233 if i==3 else 255)
		else:
			var w=[0,180,162,0,0,139,122,98][i]
			var source=engine_source(i)
			var cw=[0,125,179,0,0,139,110,97][i]
			var count=1 if i==2 else 3 if i==MINE else 2
			var nose=x+(w+cw*count)*.5
			vehicle(i,Vector2(nose-w*.5,rail-w*source.size.y/source.size.x*.5+2),w)
			for j in count:
				var ch=cw*[0,.51,.38,0,0,.415,.61,.76][i]
				vehicle(i,Vector2(nose-w-cw*(.5+j)+2,rail-ch*.5+2),cw,j+1)
			if i==ROSE:
				for j in 2:
					steam_heart(Vector2(nose+10+j*35,rail-48-j*17),28+j*10,1.0,.16*j)
		btn("listen"+str(i),Rect2(mid.x+190,mid.y-38,77,77),"",GOLD,"whistle")
		draw_circle(mid+Vector2(312,4),38,Color("27602b"),true,-1,true)
		draw_circle(mid+Vector2(312,0),37,GREEN,true,-1,true)
		icon("play",mid+Vector2(315,0),36,CREAM)

func country(id:int,at:Vector2):
	draw_set_transform(at)
	box(Rect2(-27,-18,54,36),Color.WHITE,4,TEAL,2)
	match id:
		0: panot(Vector2.ZERO,29,TEAL)
		1,2:
			var c=RED if id==2 else Color("ff9228")
			draw_rect(Rect2(-25,-16,50,10),c)
			draw_rect(Rect2(-25,6,50,10),RED if id==2 else GREEN)
			if id==1: draw_circle(Vector2.ZERO,4,BLUE)
			else: draw_rect(Rect2(-25,-6,50,12),GOLD)
		3:
			draw_rect(Rect2(-25,-16,50,32),Color("183970"))
			for j in [-1,1]:
				draw_line(Vector2(-24,j*15),Vector2(24,-j*15),Color.WHITE,6)
				draw_line(Vector2(-24,j*15),Vector2(24,-j*15),RED,3)
			for j in [Vector2(25,0),Vector2(0,16)]:
				draw_line(-j,j,Color.WHITE,11)
				draw_line(-j,j,RED,6)
		4: draw_circle(Vector2.ZERO,10,Color("c81b3d"),true,-1,true)
		5:
			for j in 7: draw_rect(Rect2(-25,-16+j*5,50,2.4),RED)
			draw_rect(Rect2(-25,-16,23,17),Color("183970"))
			icon("star",Vector2(-14,-8),12,Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func world_picker():
	var steam_menu=popup=="vapor"
	box(Rect2(90,63,1420,875),CREAM,53,TEAL,8)
	plaque(Rect2(361,88,878,93),"VAPOR DEL MUNDO" if steam_menu else "ELIGE UN VAGÓN",48)
	btn("cancel",Rect2(1384,91,85,84),"",CREAM,"close")
	for i in 6:
		var r=Rect2(132+450*(i%3),204+320*floori(i/3.0),435,300)
		var mid=r.get_center()
		btn("pick"+str(i),r,"",Color("fff1a7") if i==choice else Color("fff9e6"),"",30,i==choice)
		var rail=mid.y+59
		var w=[284,169,215,320,301,386][i] if steam_menu else [259,207,268,248,255,248][i]
		var source=(ENGINE[0] if i==0 else world_rect(i-1)) if steam_menu else world_rect(i+6)
		var h=w*source.size.y/source.size.x
		var at=Vector2(mid.x,rail-h*.5+2)
		draw_line(Vector2(mid.x-191,rail+3),Vector2(mid.x+191,rail+3),Color("85512c"),7)
		draw_line(Vector2(mid.x-191,rail),Vector2(mid.x+191,rail),Color("e9ab59"),4)
		if steam_menu:
			country(i,mid+Vector2(-155,-109))
			label(PLACES[i],mid+Vector2(28,-109),27,TEAL,284)
			steam_vehicle(i,at,w)
			var title="FAVORITO DE MARTÍN" if i==0 else STEAM_NAMES[i]
			label(title,mid+Vector2(-38,104),32,TEAL,296)
			btn("listen"+str(i),Rect2(mid.x+114,mid.y+70,73,71),"",GOLD,"whistle")
		else:
			label(WAGON_NAMES[i],mid-Vector2(0,109),35)
			wagon(i,at,w)
			label(["Para viajar","De la mina","Con contenedores","Con cajas","Del bosque","Con agua"][i],mid+Vector2(-18,104),26,TEAL,300)
			icon("play",mid+Vector2(161,104),32,GREEN)
	label("Prueba el silbato amarillo o toca una máquina para conducirla." if steam_menu else "Ponlo en una recta o una curva. ¡El tren lo enganchará al pasar!",Vector2(800,878),31,TEAL,1320)

func picker():
	if popup=="electricos":
		for i in 3:
			var r=Rect2(335,307+162*i,930,142)
			var mid=r.get_center()
			btn("pick"+str(i),r,"",Color("fff0a8") if choice==i else CREAM,"",30,i==choice)
			label(ELECTRICS[i],mid-Vector2(317,0),43,TEAL,218)
			var rail=mid.y+50
			draw_line(Vector2(629,rail),Vector2(1131,rail),Color("925126"),8)
			draw_line(Vector2(629,rail-3),Vector2(1131,rail-3),Color("ffbb60"),4)
			electric_vehicle(i,Vector2(770,rail-39),222,true)
			electric_vehicle(i,Vector2(995,rail-51),229)
			btn("listen"+str(i),Rect2(mid.x+328,mid.y-42,86,85),"",GOLD,"whistle")
	elif popup=="paradas":
		for i in STOPS.size():
			var r=Rect2(323+323*(i%3),307+223*floori(i/3.0),308,208)
			var mid=r.get_center()
			btn("pick"+str(i),r,"",Color("fff0a8") if choice==i else CREAM,"",30,i==choice)
			station_sprite(i,mid-Vector2(0,29),146)
			if i==Rail.Stop.ESCOLA:
				label("ESCOLA",mid+Vector2(0,44),23,TEAL,260)
				label("SAGRADA FAMÍLIA",mid+Vector2(0,67),24,TEAL,265)
			else: label(STOPS[i],mid+Vector2(0,57),31,TEAL,267)
		label("Pon la parada sobre una vía o a su lado.",Vector2(800,779),28)
	else:
		for i in 2:
			var r=Rect2(349+465*i,318,437,410)
			var mid=r.get_center()
			btn("pick"+str(i),r,"",Color("fff0a8") if choice==i else CREAM,"",30,i==choice)
			var at=mid-Vector2(0,44)
			tracks(at,Vector3i(Rail.POINTS,1+4*i,1),214,0,true)
			var d=2*i-1
			var arrow=at+Vector2(d*135,0)
			draw_set_transform(arrow,0,Vector2(d,1))
			poly([Vector2(-19,-24),Vector2(18,0),Vector2(-19,24)],TEAL)
			draw_set_transform(Vector2.ZERO)
			label("IZQUIERDA" if i==0 else "DERECHA",mid+Vector2(0,127),43,TEAL,364)
		label("Toca la palanca roja para cambiar de vía.",Vector2(800,773),29)

func over_menu():
	hits.clear()
	draw_rect(AREA,Color("002f39a9"))
	if popup in ["vapor","vagones"]:
		world_picker()
		return
	var titles={"settings":"AJUSTES","saves":"MIS MAQUETAS","challenges":"RETOS","confirm":"¿EMPEZAR DE NUEVO?","help":"CÓMO JUGAR","quit":"¿SALIR DEL JUEGO?","win":"¡MUY BIEN, MARTÍN!"}
	titles.merge({"electricos":"TREN ELÉCTRICO","paradas":"ELIGE UNA PARADA","vias":"DESVÍOS","music":"MÚSICA DE INICIO"})
	var small=popup in ["confirm","quit","win"]
	var h=406 if small else 671
	var y=500-h/2.0
	box(Rect2(272,y+9,1056,h),SHADOW,52)
	box(Rect2(272,y,1056,h),CREAM,52,TEAL,8)
	plaque(Rect2(445,y+26,710,90),titles[popup],47)
	if popup!="win": btn("cancel",Rect2(1201,y+24,89,87),"",CREAM,"close")
	match popup:
		"electricos","paradas","vias": picker()
		"settings":
			btn("sound",Rect2(423,300,750,80),"SONIDO   ·   "+("NO" if muted else "SÍ"),CREAM,"silent" if muted else "sound",34)
			btn("voices",Rect2(423,393,750,80),"VOCES   ·   "+("SÍ" if snd.speech else "NO"),CREAM,"horn",34)
			btn("calm",Rect2(423,486,750,80),"MOVIMIENTO SUAVE   ·   "+("SÍ" if calm else "NO"),CREAM,"heart",32)
			btn("music",Rect2(423,579,750,80),"MÚSICA DE INICIO",GOLD,"play",33)
			btn("screen",Rect2(423,672,373,80),"PANTALLA",BLUE,"",32)
			btn("quit",Rect2(810,672,363,80),"SALIR",RED,"",32)
			label("MARTIN EXPRES   ·   "+ProjectSettings.get_setting("application/config/version"),Vector2(800,789),24)
		"music":
			label("Solo suena una vez al abrir el juego.",Vector2(800,344),35)
			label("MP3, WAV u OGG  ·  Se guarda en este equipo.",Vector2(800,405),27)
			btn("choose_music",Rect2(408,461,784,104),"ELEGIR ARCHIVO",GREEN,"folder",38)
			btn("default_music",Rect2(408,590,784,98),"USAR MELODÍA ORIGINAL",CREAM,"undo",32)
			var status="Melodía original" if snd.intro_format=="" else "Música personalizada"
			label(music_status if music_status!="" else status,Vector2(800,754),29,TEAL,904)
		"saves":
			for i in 3:
				var pos=Vector2(355+i*303,345)
				var rect=Rect2(pos,Vector2(287,246))
				btn("slot"+str(i),rect,"",GOLD if i==slot else CREAM,"",30,i==slot)
				var data=layouts[i]
				box(Rect2(pos+Vector2(11,28),Vector2(265,136)),Color("94da6d"),14)
				for rec in data.cells:
					var v=Vector2(rec[0],rec[1])*14+pos+Vector2(24,40)
					var dirs=Rail.ports(Vector3i(rec[2],rec[3],rec[4]))
					for d in dirs: draw_line(v,v+Vector2(Rail.STEP[d])*7.5,Color("714622"),6)
				for car in data.get("wagons",[]):
					draw_circle(Vector2(car[0],car[1])*14+pos+Vector2(24,40),6,GOLD,true,-1,true)
				if data.cells.is_empty(): icon("plus",pos+Vector2(143,93),50,TEAL)
				label(["SANTS","EL OCHO","LIBRE"][i],pos+Vector2(144,201),33)
			label(save_warning if save_warning!="" else "Cada maqueta guarda tus cambios automáticamente.",Vector2(800,638),29,TEAL,946)
			btn("restore",Rect2(365,690,430,89),"RECUPERAR MODELO",BLUE,"again",27)
			btn("empty",Rect2(820,690,415,89),"VACIAR MESA",CREAM,"erase",30)
		"challenges":
			for i in 4:
				var rect=Rect2(347,299+i*127,902,111)
				btn(["free","collect","hill","future"][i],rect,"",CREAM,"",32,challenge_choice==i)
				var mid=rect.get_center()
				if i==0: prop(3,mid-Vector2(312,3),107)
				if i==1: vehicle(1 if train in [3,4] else train,mid-Vector2(312,4),153,1)
				if i==2:
					var peak=mid-Vector2(315,4)
					draw_arc(peak+Vector2(0,38),64,PI*1.03,PI*1.97,24,GREEN,11,true)
					icon("flag",peak-Vector2(0,33),32,TEAL)
				if i==3: vehicle(4,mid-Vector2(312,4),161)
				label(["MI MAQUETA","A POR LOS VAGONES","SUBE AL TIBIDABO","BARCELONA DEL FUTURO"][i],mid+Vector2(32,-21),39)
				label(["Construye y conduce","Tres niveles con cada vez más desvíos","Mantén pulsado y suelta para llegar","Junta las luces del Maglev y del Hyperloop"][i],mid+Vector2(32,23),26,TEAL,601)
				icon("play",mid+Vector2(382,0),42,GREEN)
		"help":
			var steps=["Elige VAGONES y pon uno en la vía para recogerlo.","Usa GIRAR para orientar la vía o el desvío.","Pon la bandera donde quieras empezar.","Pulsa INICIAR. Pulsa una palanca para cambiar de vía.","Si falta una pieza, REPARAR te enseña dónde."]
			for i in 5:
				var yy=344+82*i
				draw_circle(Vector2(374,yy),30,TEAL)
				icon(["plus","rotate","flag","branch","tool"][i],Vector2(374,yy),32,CREAM)
				label(steps[i],Vector2(834,yy),31,TEAL,817)
			btn("cancel",Rect2(579,731,442,78),"¡ENTENDIDO!",GREEN,"play")
		"confirm","quit":
			label("Se guardará tu maqueta." if popup=="quit" else "Se cambiará la maqueta de esta mesa.",Vector2(800,489),35)
			btn("cancel",Rect2(366,563,403,99),"VOLVER",CREAM,"back",34)
			btn("accept",Rect2(831,563,403,99),"SALIR" if popup=="quit" else "ACEPTAR",GREEN,"play",34)
		"win":
			for j in 3: icon("star",Vector2(685+j*115,484),78 if j==1 else 60,GOLD)
			btn("challenges",Rect2(361,562,413,97),"RETOS",CREAM,"star",33)
			var more=page==RUN and duel and level<2
			btn("next",Rect2(820,562,422,97),"SIGUIENTE" if more else "OTRA VEZ",GREEN,"play" if more else "again",33)

func side_nav():
	draw_texture_rect(SKY,AREA,false)
	btn("edit",Rect2(24,22,93,92),"",CREAM,"back")
	engine_button(Rect2(133,22,415,91),34)

func slope(x:float) -> float:
	var a=clampf((x-244)/774.0,0.0,1.0)*PI
	return 678-152*sin(a)*sin(a)

func hill_view():
	side_nav()
	plaque(Rect2(615,28,345,76),"TIBIDABO",37)
	btn("reset_run",Rect2(1470,22,96,92),"",CREAM,"again")
	prop(0,Vector2(goal,545),320)
	plaque(Rect2(goal-123,500,246,58),"TIBIDABO",30,false)
	var path=PackedVector2Array()
	var body=PackedVector2Array()
	for x in range(-10,1621,12):
		path.append(Vector2(x,slope(x)))
		body.append(Vector2(x,slope(x)))
	body.append(Vector2(1620,725))
	body.append(Vector2(-10,725))
	draw_colored_polygon(body,Color("d79558"))
	for x in [453,620,787]:
		var y=slope(x)+84
		var opening=PackedVector2Array([Vector2(x-62,724)])
		for j in 17:
			opening.append(Vector2(x,y+21)+Vector2(62,0).rotated(PI+j*PI/16))
		opening.append(Vector2(x+62,724))
		draw_colored_polygon(opening,Color("844524"))
		draw_polyline(opening,Color("efbb77"),10,true)
		for j in 7:
			var a=PI+(j+1)*PI/8
			var u=Vector2(cos(a),sin(a))
			draw_line(Vector2(x,y+21)+u*58,Vector2(x,y+21)+u*67,Color("9d5a35"),2,true)
	for x in range(-10,1621,36):
		var y=slope(x)
		draw_line(Vector2(x,y),Vector2(x-2,y+22),Color("773621"),13,true)
	draw_polyline(path,Color("452a1e"),15,true)
	draw_polyline(path,Color("f7dbad"),7,true)
	var zone=119 if stage==0 else 97
	draw_line(Vector2(goal-zone,672),Vector2(goal+zone,672),GOLD,16,true)
	for j in [-1,1]:
		var p=Vector2(goal+j*zone,671)
		draw_line(p,p-Vector2(0,102),Color("bb5815"),9,true)
		draw_circle(p-Vector2(0,102),8,GOLD)
		for a in 4:
			for b in 3:
				draw_rect(Rect2(p+Vector2(a*13,-93+b*13),Vector2(13,13)),TEAL if (a+b)%2==0 else Color.WHITE)
	var heading=atan2(slope(hill_x+30)-slope(hill_x-30),60)
	var w=307 if train in [3,4] else minf(328,loco_width()*2.46) if train in [0,MINE] else 242
	var h=w*engine_source(train).size.y/engine_source(train).size.x
	var at=Vector2(hill_x,slope(hill_x))+Vector2(0,-.48*h-4).rotated(heading)
	vehicle(train,at,w,0,heading)
	if train==4: box(Rect2(0,543,1600,164),Color("9effff21"),22,Color("d3faffaa"),4)
	for i in 3:
		var x=385+i*68
		icon("play",Vector2(x,slope(x)-49),33,GOLD)
	if not launched:
		box(Rect2(289,743,1022,85),CREAM,35,TEAL,5)
		for i in 30:
			var b=(i+.5)/30.0
			var c=GREEN if absf((goal-160)*(.065+1.40*b-1.0))<=zone else Color("4cbbea") if i<19 else Color("f99631")
			draw_rect(Rect2(319+i*32,758,30,54),c)
		var xx=319+power*960
		poly([Vector2(xx,765),Vector2(xx-23,727),Vector2(xx+23,727)],TEAL)
		poly([Vector2(xx,805),Vector2(xx-23,842),Vector2(xx+23,842)],TEAL)
		btn("power",Rect2(417,851,765,126),"¡SUELTA!" if charging else "MANTÉN PULSADO",GOLD if charging else GREEN,"play",49)
		label("ESPACIO",Vector2(1330,909),28,CREAM,200,7)
	else:
		if result!="":
			plaque(Rect2(310,779,576,116),result,39,false)
			btn("reset_run",Rect2(916,779,384,116),"REPETIR",GREEN,"again",40)

func broken_track():
	draw_rect(Rect2(0,657,665,49),Color("ae632b"))
	draw_rect(Rect2(932,657,670,49),Color("ae632b"))
	for pair in [[0,667],[932,670]]:
		box(Rect2(pair[0]-3,636,pair[1],54),Color("ffce81"),12,Color("824821"),4)
		for x in range(pair[0]+22,pair[0]+pair[1]-15,45):
			draw_line(Vector2(x,640),Vector2(x-11,683),Color("bd7841"),14,true)
		for y in [641,685]: draw_line(Vector2(pair[0],y),Vector2(pair[0]+pair[1],y),Color("fff3cc"),6)
		draw_circle(Vector2(665,663),21,Color("ffce81"))
		draw_circle(Vector2(932,663),21,Color("ffce81"))

func spring(at:Vector2,ang:float):
	draw_set_transform(at,ang)
	for i in 5:
		draw_set_transform(at+Vector2(0,13*i-26).rotated(ang),ang+.27,Vector2(1,.38))
		draw_circle(Vector2.ZERO,23,NAVY,false,10,true)
		draw_circle(Vector2.ZERO,23,Color("e2d6c6"),false,5,true)
	draw_set_transform(Vector2.ZERO)

func toy_puff():
	# A brief pair of candy-coloured flames at the end of the broken track.
	var t=elapsed
	if t>3.1: return
	for i in 8:
		var u=(t-.14*i)/1.9
		if u<0 or u>1: continue
		var p=Vector2(693+51*sin(2.4*i)+u*32,617-156*u)
		var size=8+u*24
		if train==ROSE:
			steam_heart(p,size*2.7,1-u*u,.18*sin(i+u*5))
			continue
		draw_circle(p,size,Color(.29,.37,.45,.6*(1-u)),true,-1,true)
		draw_circle(p-Vector2(5,6),size*.75,Color(.88,.94,.98,.85*(1-u)),true,-1,true)
	for i in 3:
		var u=clampf((t-.05*i)/1.62,0,1)
		var scale_flame=sin(PI*u)*(.81+.09*sin(t*12+i*2))
		if scale_flame<.02: continue
		var base=Vector2(665+30*i,635-6*(i%2))
		draw_set_transform(base,.12*sin(t*8+i),Vector2.ONE*scale_flame*(1.22 if i==1 else .86))
		draw_circle(Vector2(0,-14),18,Color("ff812f"),true,-1,true)
		poly([Vector2(-17,-18),Vector2(-11,-33),Vector2(0,-56),Vector2(6,-35),Vector2(14,-40),Vector2(17,-15)],Color("ff812f"))
		draw_circle(Vector2(0,-11),11,Color("ffdf54"),true,-1,true)
		poly([Vector2(-11,-12),Vector2(2,-35),Vector2(10,-10)],Color("ffdf54"))
		draw_set_transform(Vector2.ZERO)

func crash_view():
	side_nav()
	var done=elapsed>=crash_length
	if not done:
		plaque(Rect2(1256,29,312,77),"0,25 ×",39,false)
		draw_circle(Vector2(1300,63),21,GOLD,true,-1,true)
		draw_arc(Vector2(1300,63),11,0,PI*1.65,18,TEAL,4,true)
		draw_line(Vector2(1280,83),Vector2(1331,83),GOLD,7,true)
		draw_circle(Vector2(1331,69),10,GOLD)
		draw_line(Vector2(1330,69),Vector2(1331,83),GOLD,7)
		draw_circle(Vector2(1335,67),2,NAVY)
	prop(0,Vector2(1384,517),340)
	plaque(Rect2(1256,467,255,66),"TIBIDABO",30,false)
	broken_track()
	if not done and not calm: toy_puff()
	# Stretched middle of a ballistic trajectory, then real-time bounces.
	var t=crash_clock
	var airborne=sin(clampf(t/1.53,0.0,1.0)*PI)
	var rise=maxf(0,1.0-pow(2*clampf(t/1.52,0,1)-1,2))
	var start_x=590.0
	var loco_at=Vector2(start_x+218*airborne-186*minf(1,t/1.55),555-302*rise)
	var tilt=-.21*airborne
	if calm: tilt=0
	if not done and not calm and train!=ROSE:
		for i in 8:
			var p=loco_at+Vector2(55-i*14,-81-12*i)
			draw_circle(p,12+i*3,Color(1,1,1,.62*airborne))
		panot(loco_at+Vector2(-55,-147),96,Color(1,1,1,.9*airborne))
	# Body and running gear separate as independent rigid toy parts.
	var rect=engine_source(train)
	var sheet=WORLD if train==MINE or (train==0 and steam>0) else PINK if train==ROSE else LOCAL if train==TRAM else FAST if train==2 and electric<2 else TRAINS
	var whole_width=448.0 if train not in [3,4] else 507.0
	var scale_part=whole_width/rect.size.x
	var loose=clampf(t*5,0,1)
	var body_height=rect.size.y*scale_part
	var ybase=636-body_height/2
	loco_at.y+=ybase-555
	var axle_height=rect.size.y*.30 if sheet==WORLD else 66 if sheet==FAST else [81,57,51,43,33,42,138][train]
	var top=rect
	top.size.y-=axle_height
	var bottom=Rect2(rect.position+Vector2(0,top.size.y),Vector2(rect.size.x,axle_height))
	var part_offset=Vector2(0,-axle_height*scale_part*.5)
	var chassis=loco_at+Vector2(0,top.size.y*scale_part*.5).rotated(tilt)
	var roll=sin(minf(PI,t*3.1))
	chassis+=Vector2(-65*roll,105*rise+roll*37)*loose
	sprite(sheet,bottom,chassis,whole_width,tilt+roll*.17)
	sprite(sheet,top,loco_at+part_offset.rotated(tilt),whole_width,tilt)
	if train==ROSE and not done and not calm:
		var funnel=loco_at+Vector2(114,-130).rotated(tilt)
		for i in 5:
			var u=fposmod(elapsed*.8+i*.2,1.0)
			steam_heart(funnel+Vector2(-164*u,-108*u-23),44+47*u,airborne*(1-u*u),.22*sin(i+u*4))
	for i in 14:
		var speed_y=470+(i*79)%372
		var gravity=1030.0
		var start_y=573+i%3*12
		var floor_y=747.0+(i%3)*15.0
		var root=(speed_y+sqrt(speed_y*speed_y+2*gravity*(floor_y-start_y)))/gravity
		var time=minf(t,root)
		var y=start_y-speed_y*time+.5*gravity*time*time
		if t>root:
			var drift=t-root
			var velocity=.32*(gravity*root-speed_y)
			for n in 3:
				var duration=2*velocity/gravity
				if drift<duration:
					y=floor_y-velocity*drift+.5*gravity*drift*drift
					break
				drift-=duration
				velocity*=.45
		var end_x=105+i*105
		var x=lerpf(600+(i%3)*24,end_x,minf(1,t/(root+.37)))
		if t<1.6 and x>loco_at.x-227 and x<loco_at.x+227 and y<loco_at.y+108:
			y=loco_at.y+111+(i%3)*51
		var p=Vector2(x,y)
		var spin=(1 if i%2 else -1)*minf(t,root+.5)*(3+i%5)
		if calm: spin=0
		match i%5:
			0:
				if train in [0,ROSE]: prop(6,p,95 if i==0 else 84,spin)
				elif train not in [3,4]:
					draw_circle(p,42,NAVY,true,-1,true)
					draw_circle(p,37,Color("707981"),true,-1,true)
					draw_circle(p,29,Color("303a40"),true,-1,true)
					draw_circle(p,15,Color("bfc7bd"),true,-1,true)
					draw_arc(p,33,spin,spin+1.9,14,CREAM,4,true)
				else: prop(7,p,79,spin)
			1: prop(7,p,65,spin)
			2: spring(p,spin)
			3:
				draw_set_transform(p,spin)
				box(Rect2(-8,-24,16,60),Color("bfb49c"),4,NAVY,2)
				box(Rect2(-18,-31,36,17),Color("e1dabe"),3,NAVY,2)
				draw_set_transform(Vector2.ZERO)
			4: prop(7,p,43,spin)
	if done:
		box(Rect2(678,635,241,59),Color("ffc232ad"),12,Color("fff9a0"),5)
		var point=Vector2(798,559+6*sin(5*age))
		draw_set_transform(point)
		box(Rect2(-14,-42,28,61),GOLD,4)
		poly([Vector2(-43,0),Vector2(43,0),Vector2(0,46)],GOLD)
		draw_set_transform(Vector2.ZERO)
		btn("fix",Rect2(238,845,552,126),"REPARAR",GREEN,"tool",55)
		btn("replay",Rect2(816,845,552,126),"REPETIR",BLUE,"again",55)
		register("fix",Rect2(648,487,300,224))
	else: btn("skip",Rect2(1268,856,292,108),"REPARAR",GREEN,"tool",32)

func draw_fx():
	for flake in flashy:
		var age_s=flake[2]
		var point=flake[0]+flake[1]*age_s+Vector2(0,622*age_s*age_s)
		draw_set_transform(point,flake[3]+age_s*5)
		draw_rect(Rect2(-6,-9,12,18),flake[4])
	draw_set_transform(Vector2.ZERO)
	if page not in [EDIT,RUN]: particle_effects()
	if note_time>0 and popup=="" and page!=RUN:
		plaque(Rect2(416,115,609,66),note,29,false)

var lead_x:=830.0
var pod_x:=362.0
var aligned:=0.0
var pairs:=0
var paired:=false

func lights_view():
	draw_texture_rect(CITY,AREA,false)
	btn("edit",Rect2(20,18,84,82),"",CREAM,"back")
	plaque(Rect2(119,20,529,77),"BARCELONA DEL FUTURO",34)
	box(Rect2(1168,21,278,75),TEAL,32,CREAM,4)
	for i in 3: panot(Vector2(1227+i*80,58),46,GOLD if pairs>i else Color("60877e"))
	btn("sound",Rect2(1465,18,93,82),"",CREAM,"silent" if muted else "sound")
	for i in 7:
		var x=fposmod(i*268-elapsed*85,1876)-120
		box(Rect2(x-4,478,54,324),Color("7eafbc"),8,TEAL,4)
		box(Rect2(x,478,30,324),Color("eef1dd"),5)
		panot(Vector2(x+22,750),31,TEAL)
	box(Rect2(-25,448,1650,54),NAVY,6)
	box(Rect2(-25,450,1650,43),Color("b5dded"),6)
	box(Rect2(-25,452,1650,11),Color("f1fbff"),4)
	for i in 12:
		var x=fposmod(i*162-elapsed*197,1944)-115
		box(Rect2(x,474,80,11),Color("0edfee"),4)
	vehicle(3,Vector2(lead_x,373+(0 if calm else sin(age*5)*3)),535)
	box(Rect2(-28,565,1656,146),Color("75deeab4"),15,NAVY,6)
	vehicle(4,Vector2(pod_x,640),441)
	box(Rect2(-28,579,1656,20),Color("ffffff90"),7)
	box(Rect2(-28,688,1656,8),Color("99e4eb"),4)
	for x in [171,1423]:
		box(Rect2(x,561,39,156),Color("b8ced5"),14,NAVY,3)
		box(Rect2(x+4,569,18,138),Color("f8ede3"),7)
		for y in [582,692]: draw_circle(Vector2(x+17,y),6,TEAL)
	plaque(Rect2(23,465,200,60),"MAGLEV",30,false)
	plaque(Rect2(21,699,252,60),"HYPERLOOP",29,false)
	var glowing=absf(pod_x-lead_x)<81
	var ink=Color("a4ff32") if glowing else GOLD
	draw_line(Vector2(lead_x,465),Vector2(lead_x,582),Color("fff589bb"),9,true)
	if glowing: draw_line(Vector2(lead_x,475),Vector2(pod_x,576),ink,18,true)
	for pt in [Vector2(lead_x,475),Vector2(pod_x,576)]:
		draw_circle(pt,38,TEAL,true,-1,true)
		draw_circle(pt,33,ink,true,-1,true)
		panot(pt,43,Color.WHITE)
	btn("power",Rect2(394,842,811,127),"¡JUNTAS!" if glowing else "MANTÉN PULSADO",GREEN if glowing else GOLD,"play",47)
	btn("horn",Rect2(1258,855,142,107),"",CREAM,"horn")
