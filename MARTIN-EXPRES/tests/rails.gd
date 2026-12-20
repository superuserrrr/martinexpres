extends SceneTree
const Rail=preload("res://src/railway.gd")
var checks:=0

func verify(condition,message):
	if not condition:
		printerr("ERROR: ",message)
		quit(1)
		return false
	checks+=1
	return true

func _init():
	var b=Rail.new()
	var at=Vector2i(3,3)
	b.stamp(at,Rail.STATION,0,Rail.Stop.PRIMA)
	if not verify(b.tiles.is_empty() and not b.begin(),"standalone building creates no rails"):return
	b.stamp(at+Vector2i.DOWN,Rail.STRAIGHT)
	if not verify(b.stop_map().get(at+Vector2i.DOWN)==[Rail.Stop.PRIMA],"adjacent building connects"):return
	for kind in [Rail.STRAIGHT,Rail.CURVE,Rail.BRIDGE,Rail.TUNNEL,Rail.POINTS]:
		for angle in Rail.OPTIONS[kind]:
			b.preset(2)
			b.stamp(at,kind,angle)
			if kind==Rail.POINTS: b.toggle(at)
			var initial=b.encode()
			for id in 6:
				b.stamp(at,Rail.STATION,0,id)
				if not verify(b.encode().cells==initial.cells and b.stop_map()[at]==[id],"station alters track"):return
			b.stamp(at,Rail.ERASE)
			if not verify(b.encode()==initial,"remove stop without removing rails"):return
	for level in 3:
		var targets=b.challenge(level)
		var forks=[]
		for cell in b.tiles:
			if b.tiles[cell].x==Rail.POINTS: forks.append(cell)
		if not verify(forks.size()==2+level*2 and targets.size()==level+3,"level difficulty"):return
		for state in (1<<forks.size()):
			for j in forks.size():
				if b.tiles[forks[j]].z!=((state>>j)&1): b.toggle(forks[j])
			b.begin()
			b.advance(140.0)
			if not verify(not b.stopped and b.origin in b.visits,"continuous challenge loop"):return
	if not verify(Rail.W==18 and Rail.H==9,"board dimensions"):return
	for y in Rail.H:
		for x in Rail.W: b.stamp(Vector2i(x,y),Rail.STRAIGHT)
	if not verify(b.tiles.size()==162 and b.restore(b.encode()),"full mat"):return
	for p in [Vector2i(-1,0),Vector2i(0,-1),Vector2i(18,8),Vector2i(17,9)]:
		if not verify(not b.valid(p),"outside board"):return
	b.preset(2)
	# Go all the way around the new outermost row and column.
	for x in range(1,17):
		for y in [0,8]: b.tiles[Vector2i(x,y)]=Vector3i(Rail.STRAIGHT,0,0)
	for y in range(1,8):
		for x in [0,17]: b.tiles[Vector2i(x,y)]=Vector3i(Rail.STRAIGHT,1,0)
	var corners=[Vector2i(0,0),Vector2i(17,0),Vector2i(17,8),Vector2i(0,8)]
	for i in 4: b.tiles[corners[i]]=Vector3i(Rail.CURVE,i,0)
	b.origin=Vector2i(1,0)
	b.begin()
	b.advance(101.0)
	if not verify(not b.stopped and b.visits.has(b.origin) and b.visits.has(Vector2i(17,8)),"outermost track"):return
	for i in [0,1,2]:
		b.preset(i)
		var data=b.encode()
		var clone=Rail.new()
		if not verify(clone.restore(JSON.parse_string(JSON.stringify(data))) and clone.encode()==data,"save "+str(i)):return
		if i==2:
			if not verify(not b.begin(),"empty"):return
			continue
		for alt in [0,1]:
			b.toggle(Vector2i(5,Rail.H-2))
			if not verify(b.begin(),"start"):return
			var last=b.sample(0)
			for k in 3000:
				b.advance(.04)
				if not verify(not b.stopped,"track %s:%s at %s"%[i,alt,b.missing]):return
				var now=b.sample(0)
				if not verify(Vector2(now.x-last.x,now.y-last.y).length()<.0401,"gap"):return
				last=now
			if not verify(b.visits.has(b.origin),"full circle"):return
			if i==0 and not verify(b.visits.has(Vector2i(6,3))==(alt==0),"points"):return
	# All eight switch placements, approached from the trunk or either branch.
	for r in 8:
		b.preset(2)
		var centre=Vector2i(7,4)
		b.stamp(centre,Rail.POINTS,r)
		var ends=Rail.ports(b.tiles[centre])
		if not verify(b.tiles[centre].y==r and ends[2]==(r+(1 if r<4 else 3))%4,"hand"): return
		for d in ends:
			b.tiles[centre+Rail.STEP[d]]=Vector3i(Rail.STRAIGHT,d%2,0)
		for dir in [0,1]:
			for from in ends:
				b.origin=centre+Rail.STEP[from]
				b.forward=(from+2)%4
				b.begin()
				if not verify(b.next_points()==(centre if from==ends[0] else Rail.NONE),"next switch"): return
				b.advance(1.6)
				var dest=ends[dir+1] if from==ends[0] else ends[0]
				if not verify(not b.stopped and b.cell==centre+Rail.STEP[dest],"switch route"): return
			b.toggle(centre)
		for i in 4:
			b.rotate_piece(centre)
			if not verify((b.tiles[centre].y>=4)==(r>=4),"rotation preserves handedness"): return
		if not verify(b.tiles[centre].y==r,"full rotation"): return
	for invalid in [[1,1,Rail.STATION,0,3],[1,1,Rail.POINTS,0,2],[1,1,Rail.POINTS,8,0]]:
		if not verify(not b.restore({"cells":[invalid],"start":[1,1,0]}),"invalid tile"): return
	b.preset(0)
	b.stamp(Vector2i(4,Rail.H-2),Rail.ERASE)
	b.begin()
	b.advance(.7)
	if not verify(b.stopped and b.missing==Vector2i(4,Rail.H-2),"missing piece"):return
	b.stamp(b.missing,Rail.STRAIGHT)
	b.begin()
	b.advance(100)
	if not verify(not b.stopped,"repaired"):return
	for k in Rail.OPTIONS.size():
		for r in Rail.OPTIONS[k]:
			var t=Vector3i(k,r,0)
			for d in Rail.ports(t):
				if not verify(Rail.route(t,d) in Rail.ports(t),"routing"):return
	print(checks," rail checks OK")
	quit()
