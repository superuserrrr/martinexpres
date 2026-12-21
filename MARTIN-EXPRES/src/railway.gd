extends RefCounted
## Each cell connects edge midpoints. Orientation 0 starts east and increases clockwise.
const W = 18
const H = 9
const STEP = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const NONE = Vector2i(-100,-100)
enum { STRAIGHT, CURVE, POINTS, BRIDGE, TUNNEL, STATION, ERASE, START, WAGON }
enum Wagon { PASSENGERS, COAL, PORT, FREIGHT, LOGS, WATER }
const WAGON_LIMIT=8
enum Stop { SANTS, CORNELLA, ESCOLA, AVIS, YAYOS, PRIMA }
# For points the first four rotations are left-hand and the next four right-hand.
# Stations have their own layer. Legacy station tiles are converted on import.
const OPTIONS = [2, 4, 8, 1, 2, 2]
var tiles: Dictionary = {}
var stops: Dictionary = {}
# Parked rolling stock is independent of the rail and station at the same cell.
var wagons: Dictionary = {}
var origin := NONE
var forward := 0
var cell := NONE
var entry := 0
var out := 0
var distance := 0.0
var trail := []
var stopped := true
var missing := NONE
var visits := []

func valid(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < W and p.y >= 0 and p.y < H

static func ports(t: Vector3i) -> Array:
	var a = t.y % 4
	match t.x:
		CURVE: return [a, (a+1)%4]
		POINTS: return [a, (a+2)%4, (a+(1 if t.y<4 else 3))%4]
		BRIDGE: return [0,2,1,3]
		_: return [a,(a+2)%4]

static func route(t: Vector3i, side: int) -> int:
	var ends = ports(t)
	if not side in ends: return -1
	if t.x == BRIDGE: return (side+2)%4
	if side == ends[0]: return ends[2] if t.x == POINTS and t.z == 1 else ends[1]
	return ends[0]

func joins(p: Vector2i, d: int) -> bool:
	var n: Vector2i = p+STEP[d]
	return tiles.has(n) and (d+2)%4 in ports(tiles[n])

func suggest(p: Vector2i, k: int, preferred: int = 0) -> Vector3i:
	var best := -100
	var proposal := Vector3i(k,0,0)
	for j in OPTIONS[k]:
		var cand = Vector3i(k,(preferred+j)%OPTIONS[k],0)
		if k==POINTS and (cand.y>=4)!=(preferred>=4): continue
		var score = 0
		var dirs = ports(cand)
		for d in dirs:
			var dest: Vector2i = p+STEP[d]
			score += (12 if joins(p,d) else -4 if tiles.has(dest) else 0 if valid(dest) else -6)
		if k==POINTS and joins(p,dirs[0]): score+=1
		if score>best:
			proposal=cand
			best=score
	return proposal

func fit_start() -> void:
	if not tiles.has(origin): origin = tiles.keys()[0] if not tiles.is_empty() else NONE
	if tiles.has(origin):
		var ends=ports(tiles[origin])
		if not forward in ends:
			forward=ends[0]
			for d in ends:
				if joins(origin,d):
					forward=d
					break

static func rotated(k:int, r:int) -> int:
	if k==POINTS: return (r+1)%4+(4 if r>=4 else 0)
	return (r+1)%OPTIONS[k]

func rotate_piece(p:Vector2i) -> void:
	if not tiles.has(p): return
	var piece:Vector3i=tiles[p]
	piece.y=rotated(piece.x,piece.y)
	tiles[p]=piece
	fit_start()

func can_park(p:Vector2i) -> bool:
	return tiles.has(p) and tiles[p].x in [STRAIGHT,CURVE]

func stamp(p: Vector2i,k:int,r:int=0,stop_id:int=Stop.SANTS) -> void:
	if not valid(p): return
	if k==WAGON:
		if can_park(p) and r>=0 and r<Wagon.size() and (wagons.has(p) or wagons.size()<WAGON_LIMIT):
			wagons[p]=r
		return
	if k==STATION:
		if stop_id>=0 and stop_id<=Stop.PRIMA: stops[p]=stop_id
		return
	if k == ERASE:
		if wagons.erase(p) or stops.erase(p): return
		tiles.erase(p)
	elif k == START:
		if not tiles.has(p): return
		var ends=ports(tiles[p])
		if p==origin: forward=ends[(ends.find(forward)+1)%ends.size()]
		else:
			origin=p
			forward=-1
	elif tiles.has(p) and tiles[p].x==k:
		var old:Vector3i=tiles[p]
		if k==POINTS and (old.y>=4)!=(r>=4):
			tiles[p]=Vector3i(POINTS,(old.y+4)%8,old.z)
		else:
			rotate_piece(p)
	else:
		tiles[p]=suggest(p,k,r)
		if not can_park(p): wagons.erase(p)
	fit_start()

func linked_track(p:Vector2i) -> Vector2i:
	if tiles.has(p): return p
	var other=NONE
	for d in [1,3,0,2]:
		var rail=p+STEP[d]
		if not tiles.has(rail): continue
		var part=tiles[rail]
		if part.x==STRAIGHT and part.y!=d%2: return rail
		if other==NONE: other=rail
	return other

func stop_map() -> Dictionary:
	var by_track={}
	for p in stops:
		var track=linked_track(p)
		if track==NONE: continue
		if not by_track.has(track): by_track[track]=[]
		by_track[track].append(stops[p])
	return by_track

func unpack_platforms():
	for p in tiles:
		var t=tiles[p]
		if t.x==STATION:
			stops[p]=t.z
			tiles[p]=Vector3i(STRAIGHT,t.y,0)

func toggle(p: Vector2i) -> void:
	if tiles.has(p) and tiles[p].x==POINTS:
		var t:Vector3i=tiles[p]
		t.z=1-t.z
		tiles[p]=t

func next_points() -> Vector2i:
	if stopped: return NONE
	var pos=cell
	var side=out
	for i in W*H*2:
		pos+=STEP[side]
		if not tiles.has(pos): break
		var t=tiles[pos]
		if t.x==POINTS and t.y%4==(side+2)%4: return pos
		side=route(t,(side+2)%4)
		if side<0: break
	return NONE

func preset(which:int=0,version:int=3) -> void:
	tiles.clear()
	stops.clear()
	wagons.clear()
	origin=NONE
	forward=0
	stopped=true
	if which==2: return
	# Old dimensions are only used to recognize an untouched example on load.
	var right=14 if version<3 else W-2
	var bottom=6 if version<3 else H-2
	var center=7 if version<3 else 8
	var mid_y=3 if version<3 else 4
	for x in range(2,right):
		tiles[Vector2i(x,1)]=Vector3i(STRAIGHT,0,0)
		tiles[Vector2i(x,bottom)]=Vector3i(STRAIGHT,0,0)
	for y in range(2,bottom):
		for x in [1,right]: tiles[Vector2i(x,y)]=Vector3i(STRAIGHT,1,0)
	tiles[Vector2i(1,1)]=Vector3i(CURVE,0,0)
	tiles[Vector2i(right,1)]=Vector3i(CURVE,1,0)
	tiles[Vector2i(1,bottom)]=Vector3i(CURVE,3,0)
	tiles[Vector2i(right,bottom)]=Vector3i(CURVE,2,0)
	tiles[Vector2i(4,1)]=Vector3i(TUNNEL,0,0)
	tiles[Vector2i(right-3,1)]=Vector3i(STATION,0,Stop.SANTS)
	if version>=2:
		tiles[Vector2i(2,1)]=Vector3i(STATION,0,Stop.CORNELLA)
		tiles[Vector2i(center if which==0 else right-2,bottom)]=Vector3i(STATION,0,Stop.ESCOLA)
	if which==0:
		# Parallel line between two turnouts, usable in both directions.
		var far=right-4
		tiles[Vector2i(5,bottom)]=Vector3i(POINTS,2,0)
		tiles[Vector2i(far,bottom)]=Vector3i(POINTS,4,0)
		for x in [5,far]:
			for y in range(4,bottom): tiles[Vector2i(x,y)]=Vector3i(STRAIGHT,1,0)
		tiles[Vector2i(5,3)]=Vector3i(CURVE,0,0)
		tiles[Vector2i(far,3)]=Vector3i(CURVE,1,0)
		for x in range(6,far): tiles[Vector2i(x,3)]=Vector3i(STRAIGHT,0,0)
	else:
		# Complete figure eight with a grade-separated intersection.
		for x in range(center+1,right): tiles.erase(Vector2i(x,1))
		for x in range(2,center+1): tiles.erase(Vector2i(x,bottom))
		for y in range(2,mid_y+1): tiles.erase(Vector2i(right,y))
		for y in range(mid_y+1,bottom): tiles.erase(Vector2i(1,y))
		tiles.erase(Vector2i(right,1))
		tiles.erase(Vector2i(1,bottom))
		for y in range(2,bottom): tiles[Vector2i(center,y)]=Vector3i(STRAIGHT,1,0)
		tiles[Vector2i(center,1)]=Vector3i(CURVE,1,0)
		tiles[Vector2i(center,bottom)]=Vector3i(CURVE,3,0)
		tiles[Vector2i(1,mid_y)]=Vector3i(CURVE,3,0)
		tiles[Vector2i(right,mid_y)]=Vector3i(CURVE,1,0)
		for x in range(2,right): tiles[Vector2i(x,mid_y)]=Vector3i(STRAIGHT,0,0)
		tiles[Vector2i(center,mid_y)]=Vector3i(BRIDGE,0,0)
		tiles[Vector2i(right-3,mid_y)]=Vector3i(STATION,0,Stop.SANTS)
	origin=Vector2i(3 if which==0 else center+3,bottom)
	unpack_platforms()

func passing_loop(left:int,right:int,upper:bool):
	var y=1 if upper else H-2
	var inner=3 if upper else 5
	tiles[Vector2i(left,y)]=Vector3i(POINTS,6 if upper else 2,0)
	tiles[Vector2i(right,y)]=Vector3i(POINTS,0 if upper else 4,0)
	tiles[Vector2i(left,inner)]=Vector3i(CURVE,3 if upper else 0,0)
	tiles[Vector2i(right,inner)]=Vector3i(CURVE,2 if upper else 1,0)
	for x in [left,right]:
		tiles[Vector2i(x,2 if upper else 6)]=Vector3i(STRAIGHT,1,0)
	for x in range(left+1,right):
		tiles[Vector2i(x,inner)]=Vector3i(STRAIGHT,0,0)

func challenge(level:int) -> Array:
	preset(0)
	if level==0: return [Vector2i(14,7),Vector2i(9,1),Vector2i(9,3)]
	for p in tiles.keys():
		if p.x>1 and p.x<16 and p.y>1 and p.y<7: tiles.erase(p)
	tiles[Vector2i(5,7)]=Vector3i(STRAIGHT,0,0)
	tiles[Vector2i(12,7)]=Vector3i(STRAIGHT,0,0)
	passing_loop(4,7,false)
	passing_loop(10,14,false)
	origin=Vector2i(2,7)
	var goals=[Vector2i(5,7),Vector2i(5,5),Vector2i(12,5),Vector2i(9,1)]
	if level==2:
		passing_loop(7,12,true)
		goals.append(Vector2i(9,3))
	return goals

func encode() -> Dictionary:
	var cells=[]
	for p in tiles:
		var t=tiles[p]
		cells.append([p.x,p.y,t.x,t.y,t.z])
	var signs=[]
	for p in stops: signs.append([p.x,p.y,stops[p]])
	var parked=[]
	for p in wagons: parked.append([p.x,p.y,wagons[p]])
	return {"cells":cells,"stops":signs,"wagons":parked,"start":[origin.x,origin.y,forward]}

func restore(data:Dictionary) -> bool:
	if not (data.get("cells") is Array and data.get("start") is Array): return false
	if data.start.size()!=3 or data.cells.size()>W*H: return false
	var parsed={}
	for rec in data.cells:
		if not rec is Array or rec.size()!=5: return false
		for v in rec:
			if not v is int and not v is float: return false
		var p=Vector2i(int(rec[0]),int(rec[1]))
		var t=Vector3i(int(rec[2]),int(rec[3]),int(rec[4]))
		if not valid(p) or t.x<0 or t.x>=OPTIONS.size() or t.y<0 or t.y>=OPTIONS[t.x]: return false
		if t.z<0 or t.z>(Stop.ESCOLA if t.x==STATION else 1 if t.x==POINTS else 0): return false
		parsed[p]=t
	for v in data.start:
		if not v is int and not v is float: return false
	var signs=data.get("stops",[])
	if not signs is Array or signs.size()>W*H: return false
	var parsed_stops={}
	for rec in signs:
		if not rec is Array or rec.size()!=3: return false
		for v in rec:
			if not v is int and not v is float: return false
		var p=Vector2i(int(rec[0]),int(rec[1]))
		if not valid(p) or rec[2]<0 or rec[2]>Stop.PRIMA or parsed_stops.has(p): return false
		parsed_stops[p]=int(rec[2])
	var parked=data.get("wagons",[])
	if not parked is Array or parked.size()>WAGON_LIMIT: return false
	var parsed_wagons={}
	for rec in parked:
		if not rec is Array or rec.size()!=3: return false
		for v in rec:
			if not (v is int or v is float) or int(v)!=v: return false
		var p=Vector2i(int(rec[0]),int(rec[1]))
		if not parsed.has(p) or parsed[p].x not in [STRAIGHT,CURVE] or parsed_wagons.has(p): return false
		if rec[2]<0 or rec[2]>=Wagon.size(): return false
		parsed_wagons[p]=int(rec[2])
	wagons=parsed_wagons
	tiles=parsed
	stops=parsed_stops
	unpack_platforms()
	origin=Vector2i(int(data.start[0]),int(data.start[1]))
	forward=int(data.start[2])
	fit_start()
	stopped=true
	return true

static func length_of(a:int,b:int) -> float:
	return 1.0 if (a+2)%4==b else PI/4.0

## Return the actual position and tangent of a carriage at a given rail distance.
static func pose(p:Vector2i,a:int,b:int,s:float) -> Vector3:
	var d=Vector2(STEP[a])
	var e=Vector2(STEP[b])
	var start=Vector2(p)+Vector2(0.5,0.5)
	if (a+2)%4==b:
		start+=e*(s-0.5)
		return Vector3(start.x,start.y,e.angle())
	var turn=1 if (a+3)%4==b else -1
	var angle=turn*s*2.0
	var point=start+(d+e)*0.5-e.rotated(angle)*0.5
	return Vector3(point.x,point.y,(-d).angle()+angle)

func begin() -> bool:
	fit_start()
	if not tiles.has(origin): return false
	cell=origin
	out=forward
	entry=route(tiles[cell],out)
	distance=length_of(entry,out)/2
	trail.clear()
	stopped=false
	missing=NONE
	visits.clear()
	var p=cell
	var back=entry
	for i in 12:
		p+=STEP[back]
		if not tiles.has(p): break
		var toward=(back+2)%4
		back=route(tiles[p],toward)
		if back==-1: break
		trail.push_front([p,back,toward])
	return true

func sample(lag:float):
	var remain=distance-lag
	if remain>=0: return pose(cell,entry,out,remain)
	for i in range(trail.size()-1,-1,-1):
		var part=trail[i]
		remain+=length_of(part[1],part[2])
		if remain>=0: return pose(part[0],part[1],part[2],remain)
	return null

func advance(ds:float) -> void:
	if stopped: return
	distance+=ds
	while distance>=length_of(entry,out):
		var target=cell+STEP[out]
		var incoming=(out+2)%4
		var next=route(tiles[target],incoming) if tiles.has(target) else -1
		if next==-1:
			missing=target
			stopped=true
			distance=length_of(entry,out)
			return
		distance-=length_of(entry,out)
		trail.append([cell,entry,out])
		if trail.size()>16: trail.pop_front()
		cell=target
		entry=incoming
		out=next
		visits.append(target)
