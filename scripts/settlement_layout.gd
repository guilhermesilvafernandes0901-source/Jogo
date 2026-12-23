class_name SettlementLayout
extends RefCounted
## Shared deterministic town plan. Every displayed plot is a real count from a city's ledger.
## The simulation and the renderer use the same plan for residence and employment.
const JOB_SITE:={"Agricultor":"Campos","Lenhador":"Serraria","Mineiro":"Mina","Artesão":"Oficina","Construtor":"Oficina","Comerciante":"Mercado","Sacerdote":"Templo","Soldado":"Quartel","Ferreiro":"Ferraria"}
const ORDER:=["Campos","Serraria","Mina","Moradias","Mercado","Templo","Oficina","Quartel","Ferraria"]
const OFFSETS:=[Vector2(.24,.24),Vector2(.76,.24),Vector2(.24,.76),Vector2(.76,.76)]
const CIVIL_CAPACITY:=6

static func build(w)->Dictionary:
	var result:Dictionary={"sites":{},"by_city":{},"tile_city":{},"used_tiles":{},"roads":[],"assignments":{},"parents":{}}
	# Partition connected, controlled, habitable land from each actual city center.
	# Flood-fill ties are stable (city IDs); a plot can never belong to two cities.
	var queue:Array[int]=[]
	var ids:Array=w.cities.keys()
	ids.sort()
	for cid in ids:
		var c:Dictionary=w.cities[cid]
		if not w.realms.has(c.realm):continue
		result.by_city[cid]={"tiles":[],"sites":[],"roads":[],"kinds":{},"unplaced":0}
		var tile:int=c.tile
		if result.tile_city.has(tile):continue
		result.tile_city[tile]=cid
		result.parents[tile]=-1
		queue.append(tile)
	while not queue.is_empty():
		var tile:int=queue.pop_front()
		var cid:int=result.tile_city[tile]
		var c:Dictionary=w.cities[cid]
		result.by_city[cid].tiles.append(tile)
		for next in w.adjacent(tile):
			if result.tile_city.has(next) or not w.habitable(next) or w.owners[next]!=c.realm:continue
			result.tile_city[next]=cid
			result.parents[next]=tile
			queue.append(next)
	var reserved:Dictionary={}
	for cid in ids:
		if not result.by_city.has(cid):continue
		var c:Dictionary=w.cities[cid]
		var plan:Dictionary=result.by_city[cid]
		var available:Array=plan.tiles
		if available.is_empty():continue
		reserved.clear()
		# Existing buildings retain their real location until land is lost or a city changes.
		# Old v2/v3 saves simply have no plot memory and receive their first plan.
		reserved[c.tile]=[]
		var remembered:Dictionary=c.get("plot_memory",{})
		var chosen:Dictionary={}
		for kind in ORDER:
			for n in range(int(c.buildings.get(kind,0))):
				var key:="%s/%s/%d"%[cid,kind,n]
				var tile:int=remembered.get(key,-1)
				if tile<0 or result.tile_city.get(tile,0)!=cid:continue
				if not reserved.has(tile):reserved[tile]=[]
				if reserved[tile].size()>=4:continue
				reserved[tile].append(key)
				chosen[key]=tile
		for kind in ORDER:
			var count:int=c.buildings.get(kind,0)
			for n in range(count):
				var key:="%s/%s/%d"%[cid,kind,n]
				var tile:int=chosen.get(key,-1)
				if tile<0:
					tile=_choose(w,available,c.tile,kind,reserved)
					if tile<0:
						plan.unplaced+=1
						continue
					if not reserved.has(tile):reserved[tile]=[]
					reserved[tile].append(key)
					chosen[key]=tile
				var site:Dictionary={"id":key,"cid":cid,"kind":kind,"tile":tile,"ordinal":n,"point":Vector2(.5,.5),"size":.45,"entry":Vector2(.5,.5)}
				result.sites[key]=site
				plan.sites.append(key)
				if not plan.kinds.has(kind):plan.kinds[kind]=[]
				plan.kinds[kind].append(key)
		c.plot_memory=chosen
		# Sorting by site id keeps a shared plot's building offsets stable after a save.
		for tile in reserved:reserved[tile].sort()
		# Actual buildings occupy clearings. Dedicated farms are deliberately larger.
		for tile in reserved:
			var keys:Array=reserved[tile]
			if keys.is_empty():continue
			result.used_tiles[tile]=cid
			for n in range(keys.size()):
				var site:Dictionary=result.sites[keys[n]]
				if keys.size()==1:
					if site.kind=="Campos":
						site.point=Vector2(.50,.49);site.size=.86;site.entry=Vector2(.50,.94)
					else:
						site.point=Vector2(.49,.45);site.size=.62;site.entry=Vector2(.49,.79)
				else:
					var slot:Vector2=OFFSETS[n%OFFSETS.size()]
					# Small offset variations retain a readable street network, not a perfect grid.
					var jitter:=Vector2(float((tile*17+n*13)%9-4),float((tile*19+n*7)%9-4))*.006
					site.point=slot+jitter
					site.size=.43 if site.kind=="Campos" else .39
					site.entry=site.point+Vector2(0,site.size*.44)
		# Route along real same-realm tiles from the city center to every occupied plot.
		var edges:Dictionary={}
		var road_tiles:Array=reserved.keys()
		road_tiles.sort()
		for tile in road_tiles:
			if reserved[tile].is_empty():continue
			var cur:int=tile
			while result.parents.has(cur) and result.parents[cur]>=0:
				var prev:int=result.parents[cur]
				var edge:="%d:%d"%[mini(cur,prev),maxi(cur,prev)]
				if not edges.has(edge):
					edges[edge]=true
					var segment:=[cur,prev]
					plan.roads.append(segment)
					result.roads.append(segment)
				cur=prev
		_assign(w,c,plan,result)
	return result

static func _choose(w,tiles:Array,center:int,kind:String,reserved:Dictionary)->int:
	var best:=-1
	var best_score:=-INF
	for i in tiles:
		var used:Array=reserved.get(i,[])
		if used.size()>=4:continue
		var distance:float=w.pos(i).distance_to(w.pos(center))
		var score:float=-distance*2.4-used.size()*8.0
		var t:int=w.terrain[i]
		if kind=="Campos":
			if i==center:score-=24
			if t==1:score+=8
			if used.is_empty():score+=13
			elif used.size()>0:score-=20
		elif kind=="Serraria":
			if t==2:score+=11
			if i==center:score-=15
			if used.is_empty():score+=5
		elif kind=="Mina":
			var near_rock:=false
			for j in w.adjacent(i):
				if w.terrain[j]==3:near_rock=true;break
			if near_rock:score+=13
			if i==center:score-=12
			if used.is_empty():score+=4
		elif kind=="Moradias":
			if i==center:score+=4
			if used.size()<=1 and t==1:score+=2
		else:
			if i==center:score+=5
			if t==1:score+=2
		for key in used:
			if "/Campos/" in str(key):score-=20
		score+=float((i*37+kind.length()*13)%11)*.012
		if score>best_score:best_score=score;best=i
	return best

static func _least_loaded(keys:Array,loads:Dictionary,clan_sites:Dictionary={},clan:int=0)->String:
	if keys.is_empty():return ""
	var preferred:String=clan_sites.get(clan,"")
	if preferred in keys and int(loads.get(preferred,0))<4:return preferred
	var best:String=keys[0]
	for key in keys:
		if int(loads.get(key,0))<int(loads.get(best,0)):best=key
	return best

static func _assign(w,c:Dictionary,plan:Dictionary,result:Dictionary)->void:
	var home_load:Dictionary={}
	var work_load:Dictionary={}
	var clan_sites:Dictionary={}
	var family_homes:Dictionary={}
	var homes:Array=plan.kinds.get("Moradias",[])
	var citizens:Array=c.people.duplicate();citizens.sort()
	for pid in citizens:
		if not w.people.has(pid) or not w.people[pid].alive:continue
		var person:Dictionary=w.people[pid]
		var previous_home:String=person.get("home_site","")
		var home:=previous_home if previous_home in homes and int(home_load.get(previous_home,0))<4 else _least_loaded(homes,home_load,clan_sites,person.clan)
		var relatives:Array=[person.spouse]
		if person.age<18*12:relatives.append_array(person.parents)
		for relative in relatives:
			var shared:String=family_homes.get(relative,"")
			if shared in homes and int(home_load.get(shared,0))<5:
				home=shared;break
		family_homes[pid]=home
		var home_slot:int=home_load.get(home,0)
		home_load[home]=home_slot+1
		clan_sites[person.clan]=home
		var home_tile:int=c.tile
		var home_point:=Vector2(.50,.56)
		if result.sites.has(home):
			var hs:Dictionary=result.sites[home]
			home_tile=hs.tile
			home_point=hs.entry
		# Housing and employment use different occupancy counters.
		var kind:String=JOB_SITE.get(person.job,"Moradias")
		var keys:Array=plan.kinds.get(kind,[])
		# Until a shop or workshop is built, a worker uses the local residential plaza.
		if keys.is_empty():
			if kind=="Moradias" and not home.is_empty():keys=[home]
			elif not homes.is_empty():keys=homes
		var previous_work:String=person.get("work_site","")
		var max_workers:=5 if kind=="Campos" else 4
		var work:=previous_work if previous_work in keys and int(work_load.get(previous_work,0))<max_workers else _least_loaded(keys,work_load)
		var work_slot:int=work_load.get(work,0)
		work_load[work]=work_slot+1
		var work_tile:=home_tile
		var work_point:=home_point
		var assigned_kind:=kind
		var site_size:=.36
		if result.sites.has(work):
			var ws:Dictionary=result.sites[work]
			work_tile=ws.tile
			work_point=ws.point if ws.kind=="Campos" else ws.entry
			assigned_kind=ws.kind
			site_size=ws.size
		if person.job in ["Criança","Ancião"]:
			work_tile=home_tile;work_point=home_point;work=home;work_slot=home_slot;assigned_kind="Moradias"
		# Different individual standing points, centered on actual home/work plots.
		var home_jitter:=Vector2(float(home_slot%3-1)*.075,float(int(home_slot/3.0)%3)*.065+.02)
		var work_jitter:=Vector2(float(work_slot%4-1.5)*.15,float((work_slot*3+int(work_slot/4.0))%4-1.5)*.15)
		if assigned_kind=="Campos":
			work_jitter*=site_size/.86
		else:
			work_jitter=Vector2(float(work_slot%3-1)*.07,float(int(work_slot/3.0)%3)*.065+.02)
		var home_local:Vector2=(home_point+home_jitter).clamp(Vector2(.07,.07),Vector2(.93,.93))
		var work_local:Vector2=(work_point+work_jitter).clamp(Vector2(.07,.07),Vector2(.93,.93))
		person.home_site=home
		person.work_site=work
		var route:=_route(w,result.parents,home_tile,work_tile,home_local,work_local)
		var length:=0.0
		for k in range(1,route.size()):length+=route[k-1].distance_to(route[k])
		result.assignments[pid]={"home":home,"work":work,"home_tile":home_tile,"work_tile":work_tile,"home_local":home_local,"work_local":work_local,"kind":assigned_kind,"site_size":site_size,"home_slot":home_slot,"work_slot":work_slot,"route":route,"distance":length}



static func _route(w,parents:Dictionary,start:int,finish:int,local_start:Vector2,local_end:Vector2)->PackedVector2Array:
	var a:=Vector2(w.pos(start))+local_start
	var b:=Vector2(w.pos(finish))+local_end
	var route:=PackedVector2Array([a])
	if start==finish:
		route.append(b)
		return route
	var ancestors:Array[int]=[start]
	var cur:=start
	while parents.has(cur) and parents[cur]>=0:
		cur=parents[cur];ancestors.append(cur)
	var other:Array[int]=[finish]
	cur=finish
	while not ancestors.has(cur) and parents.has(cur) and parents[cur]>=0:
		cur=parents[cur];other.append(cur)
	if not ancestors.has(cur):
		route.append(b);return route
	for tile in ancestors:
		route.append(Vector2(w.pos(tile))+Vector2(.5,.5))
		if tile==cur:break
	other.reverse()
	for tile in other:
		if tile!=cur:route.append(Vector2(w.pos(tile))+Vector2(.5,.5))
	route.append(b)
	return route
