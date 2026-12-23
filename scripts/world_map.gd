class_name WorldMap
extends Control
signal tile_clicked(pos:Vector2i)
signal realm_selected(id:int)
signal person_selected(id:int)
signal city_selected(id:int)
signal army_selected(id:int)
signal site_selected(key:String)
signal view_changed(zoom_level:float)
signal hover_changed(description:String)
const ART=preload("res://scripts/world_art.gd")
const FOG:=Color("#172c30")
const GOLD:=Color("#e5cb90")
var sim:WorldSim
var selected:=0
var selected_person:=0
var founding:=false
var granting:=false
var zoom:=1.0
var offset:=Vector2.ZERO
var dragging:=false
var previous:=Vector2.ZERO
var layer:="Política"
var fraction:=1.0
var show_people:=true
var show_armies:=true
var show_labels:=true
var frame_timer:=0.0
var last_fraction:=-1.0
var animating:=false
var routine_clock:=18.0
var last_clock:=0.0
var plan:Dictionary={}
var hit_sites:Dictionary={}
var visible_civilians:=0
var omitted_civilians:=0
var last_visual_positions:Dictionary={}
var last_layout_hash:=0
var hit_people:Dictionary={}
var hit_cities:Dictionary={}
var hit_armies:Dictionary={}
var city_blocks:Dictionary={}
var center_tiles:Dictionary={}
var map_tex:ImageTexture
var tex_signature:=0
var sprites:Dictionary={}
var hover_tile:=Vector2i(-1,-1)
var label_rects:Array[Rect2]=[]
var label_hits:Dictionary={}
var mini_rect:=Rect2()
var font:Font=ThemeDB.fallback_font

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(func():hover_tile=Vector2i(-1,-1);hover_changed.emit("Roda: aproximar  •  Arraste com botão direito  •  Clique para inspecionar");queue_redraw())
	resized.connect(queue_redraw)
	set_process(true)

func _process(delta:float)->void:
	if animating:routine_clock+=minf(delta,.12)
	frame_timer+=delta
	if frame_timer>=0.040:
		frame_timer=0.0
		if animating or not is_equal_approx(last_fraction,fraction):
			last_fraction=fraction
			queue_redraw()

func tile_size()->float:
	return clampf(minf(size.x/WorldSim.WIDTH,size.y/WorldSim.HEIGHT)*zoom,2.0,260.0)

func origin()->Vector2:
	return (size-Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size())*.5+offset

func center_at(tile:int)->void:
	if sim==null or tile<0 or tile>=sim.terrain.size():return
	center_world(Vector2(sim.pos(tile))+Vector2(.5,.5))

func center_world(point:Vector2)->void:
	offset=(Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*.5-point)*tile_size()
	_clamp_offset()
	view_changed.emit(zoom);queue_redraw()

func center_person(pid:int)->void:
	if not sim.people.has(pid) or not sim.people[pid].alive:return
	plan=sim.get_settlements()
	var r:=routine_for(pid)
	center_world(r.position)

func reset_camera()->void:
	zoom=1.0
	offset=Vector2.ZERO
	view_changed.emit(zoom)
	queue_redraw()

func _clamp_offset()->void:
	var span:=Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size()
	var limit:=span*.5+size*.27
	offset=offset.clamp(-limit,limit)

func zoom_at(value:float,at:Vector2)->void:
	var world:Vector2=(at-origin())/tile_size()
	zoom=clampf(value,.70,22.0)
	offset=at-(size-Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size())*.5-world*tile_size()
	_clamp_offset()
	view_changed.emit(zoom)
	queue_redraw()

func _terrain_texture()->void:
	if sim==null or sim.terrain.is_empty():return
	var sig:=hash([sim.seed_value,sim.terrain])
	if map_tex!=null and tex_signature==sig:return
	tex_signature=sig
	map_tex=ImageTexture.create_from_image(ART.terrain_image(sim.terrain,WorldSim.WIDTH,WorldSim.HEIGHT,sim.seed_value))

func _sprite(kind:String,col:Color,job:String="",step:int=0,skin:int=0,child:bool=false,gear:Dictionary={})->ImageTexture:
	var season:=_season() if kind=="Campos" else 1
	var key:="%s:%s:%s:%d:%d:%s:%d:%s:%s:%s"%[kind,col.to_html(),job,step,skin,child,season,gear.get("weapon",""),gear.get("shield",false),gear.get("armor",false)]
	if not sprites.has(key):
		var img:Image=ART.person(col,job,step,skin,child,gear) if kind=="pessoa" else ART.building(kind,col,season)
		sprites[key]=ImageTexture.create_from_image(img)
	return sprites[key]

func _season()->int:
	if sim==null:return 1
	var m:=sim.month%12
	return 3 if m in [0,1,11] else 0 if m in [2,3,4] else 1 if m in [5,6,7] else 2

func _map_color(id:int)->Color:
	var r:Dictionary=sim.realms[id]
	match layer:
		"Religião":
			var ix:=WorldSim.FAITHS.find(r.religion)
			if ix<0:ix=absi(hash(r.religion))%WorldSim.COLORS.size()
			return Color(WorldSim.COLORS[(ix+2)%WorldSim.COLORS.size()])
		"Ideologia":
			var ix:=WorldSim.IDEOLOGIES.find(r.ideology)
			if ix<0:ix=absi(hash(r.ideology))%WorldSim.COLORS.size()
			return Color(WorldSim.COLORS[(ix+4)%WorldSim.COLORS.size()])
		"Estabilidade":return Color("#d86558").lerp(Color("#a5d889"),float(r.stability)/100.0)
		_:return Color(r.color)

func _visible(at:Vector2,margin:float=0.0)->bool:
	return Rect2(Vector2(-margin,-margin),size+Vector2.ONE*margin*2).has_point(at)

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#294a59"))
	for y in range(14,int(size.y),29):
		for x in range(13+int(y)%17,int(size.x),52):
			draw_line(Vector2(x,y),Vector2(x+8,y),Color("#44667444"),1)
	if sim==null or sim.terrain.is_empty():return
	_terrain_texture()
	var s:=tile_size()
	var o:=origin()
	var extent:=Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*s
	draw_rect(Rect2(o-Vector2(2,2),extent+Vector2(4,4)),Color("#102627"))
	draw_texture_rect(map_tex,Rect2(o,extent),false)
	hit_people.clear();hit_cities.clear();hit_armies.clear();label_rects.clear();label_hits.clear();city_blocks.clear();center_tiles.clear();hit_sites.clear()
	plan=sim.get_settlements()
	for cid in sim.cities:center_tiles[sim.cities[cid].tile]=cid
	if layer!="Terreno":_draw_territories(o,s)
	_draw_settlements(o,s)
	var capital_ids:Array=[]
	var city_ids:Array=[]
	for cid in sim.cities:
		var c:Dictionary=sim.cities[cid]
		if not sim.realms.has(c.realm):continue
		var p:=o+Vector2(sim.pos(c.tile))*s
		if not _visible(p,s):continue
		var capital:bool=c.tile==sim.realms[c.realm].capital
		hit_cities[cid]=p+Vector2.ONE*s*.5
		if s<17:_draw_pin(hit_cities[cid],s,Color(sim.realms[c.realm].color),capital)
		if capital:capital_ids.append(cid)
		else:city_ids.append(cid)
	if show_people and s>=13:_draw_people(o,s)
	else:visible_civilians=0;omitted_civilians=0
	if show_armies:_draw_armies(o,s)
	if show_labels:
		for cid in capital_ids+city_ids:
			var c:Dictionary=sim.cities[cid]
			var capital:bool=c.tile==sim.realms[c.realm].capital
			if capital or s>=23:_city_label(cid,s,capital)
	_draw_hover(o,s)
	_draw_hud(s)

func _draw_territories(o:Vector2,s:float)->void:
	for id in sim.realms:
		var r:Dictionary=sim.realms[id]
		var col:=_map_color(id)
		for i in r.tiles:
			var p:=o+Vector2(sim.pos(i))*s
			if not _visible(p,s):continue
			draw_rect(Rect2(p,Vector2(s+.2,s+.2)),Color(col,.065 if id!=selected else .11))
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var n:=sim.pos(i)+Vector2i(d)
				if sim.valid(n) and sim.owners[sim.index(n)]==id:continue
				var a:=p
				var b:=p
				if d==Vector2i.UP:b+=Vector2(s,0)
				elif d==Vector2i.DOWN:a+=Vector2(0,s);b+=Vector2(s,s)
				elif d==Vector2i.LEFT:b+=Vector2(0,s)
				else:a+=Vector2(s,0);b+=Vector2(s,s)
				var thickness:=clampf(s*.035,1.2,2.2)
				draw_line(a,b,Color("#233a36"),thickness+2)
				draw_line(a,b,col.lightened(.1) if id==selected else Color(col,.88),thickness)

func _draw_pin(center:Vector2,s:float,col:Color,capital:bool)->void:
	var radius:=clampf(s*.43,4.0,9.0)
	draw_circle(center+Vector2(0,2),radius+1.5,Color("#1c302ecc"))
	draw_circle(center,radius+1,GOLD if capital else Color("#c5c5ae"))
	draw_circle(center,radius,col.darkened(.42))
	var w:=radius*.67
	draw_colored_polygon(PackedVector2Array([center+Vector2(-w,-1),center+Vector2(0,-w-1),center+Vector2(w,-1),center+Vector2(w,w),center+Vector2(-w,w)]),Color("#efe0bb"))

func _draw_settlements(o:Vector2,s:float)->void:
	if plan.is_empty():return
	# Soft, irregular clearings around each individual building preserve the surrounding landscape.
	for tile in plan.used_tiles:
		var p:=o+Vector2(sim.pos(tile))*s
		if _visible(p,s):city_blocks[tile]=plan.used_tiles[tile]
	if s>=18:
		for site in plan.sites.values():
			var base:=o+Vector2(sim.pos(site.tile))*s
			var center:=base+Vector2(site.point)*s
			if not _visible(center,s):continue
			var radius:float=site.size*s*.59
			var land:=Color("#91a66a") if sim.terrain[site.tile]==2 else Color("#8da767")
			var points:=PackedVector2Array()
			for k in range(12):
				var angle:=TAU*k/12.0
				var variegation:=.87+float((site.tile*17+k*19)%13)*.015
				var v:=center+Vector2(cos(angle),sin(angle))*radius*variegation
				points.append(v.clamp(base+Vector2.ONE*s*.025,base+Vector2.ONE*s*.975))
			draw_colored_polygon(points,Color(land,.96))
	# Thin dirt paths follow the stored connected route. No rectangular grid covering every tile.
	for road in plan.roads:
		var a:=o+(Vector2(sim.pos(road[0]))+Vector2(.5,.5))*s
		var b:=o+(Vector2(sim.pos(road[1]))+Vector2(.5,.5))*s
		if not _visible(a,s) and not _visible(b,s):continue
		draw_line(a,b,Color("#776947"),maxf(1.1,s*.065))
		draw_line(a,b,Color("#b9a071"),maxf(1.0,s*.046))
	var ordered:Array=plan.sites.values()
	ordered.sort_custom(func(a,b):return (Vector2(sim.pos(a.tile))+Vector2(a.point)).y<(Vector2(sim.pos(b.tile))+Vector2(b.point)).y)
	for site in ordered:
		var c:Dictionary=sim.cities[site.cid]
		if not sim.realms.has(c.realm):continue
		var base:=o+Vector2(sim.pos(site.tile))*s
		var at:=base+Vector2(site.point)*s
		if not _visible(at,s):continue
		var unit:float=site.size*s
		var rr:=Rect2(at-Vector2.ONE*unit*.5,Vector2.ONE*unit)
		if s>=15:
			var entrance:=base+Vector2(site.entry)*s
			var center:=base+Vector2(.5,.5)*s
			draw_line(center,entrance,Color("#aa9366"),maxf(1.0,s*.038))
		draw_texture_rect(_sprite(site.kind,Color(sim.realms[c.realm].color)),rr,false)
		hit_sites[site.id]=rr
	# Existing fortifications become walls with open entrances, not extra accounting plots.
	for cid in sim.cities:
		var c:Dictionary=sim.cities[cid]
		if c.buildings.get("Muralhas",0)>0 and s>=22:
			var base:=o+Vector2(sim.pos(c.tile))*s
			if _visible(base,s):
				for edge in [Vector2(.05,.05),Vector2(.05,.95)]:
					draw_line(base+edge*s,base+(edge+Vector2(.34,0))*s,Color("#b6b5a1"),maxf(2,s*.045))
					draw_line(base+(edge+Vector2(.56,0))*s,base+(edge+Vector2(.9,0))*s,Color("#b6b5a1"),maxf(2,s*.045))
				for edge in [Vector2(.05,.05),Vector2(.95,.05)]:
					draw_line(base+edge*s,base+(edge+Vector2(0,.34))*s,Color("#a4a795"),maxf(2,s*.045))
					draw_line(base+(edge+Vector2(0,.56))*s,base+(edge+Vector2(0,.9))*s,Color("#a4a795"),maxf(2,s*.045))
				for corner in [Vector2(.05,.05),Vector2(.95,.05),Vector2(.05,.95),Vector2(.95,.95)]:
					draw_rect(Rect2(base+corner*s-Vector2.ONE*s*.035,Vector2.ONE*s*.07),Color("#69776d"))
	# Capital banners stay small compared to the buildings.
	for cid in sim.cities:
		var c:Dictionary=sim.cities[cid]
		if not sim.realms.has(c.realm) or c.tile!=sim.realms[c.realm].capital or s<24:continue
		var a:=o+(Vector2(sim.pos(c.tile))+Vector2(.87,.10))*s
		if not _visible(a,s):continue
		var col:=Color(sim.realms[c.realm].color)
		draw_line(a,a+Vector2(0,s*.18),Color("#725939"),maxf(1,s*.016))
		draw_colored_polygon(PackedVector2Array([a,a+Vector2(s*.14,s*.01),a+Vector2(s*.10,s*.07),a+Vector2(0,s*.09)]),col.lightened(.12))

func _route_point(route:PackedVector2Array,distance:float)->Vector2:
	if route.is_empty():return Vector2.ZERO
	var remain:=maxf(0,distance)
	for i in range(1,route.size()):
		var step:=route[i-1].distance_to(route[i])
		if step<.001:continue
		if remain<=step:return route[i-1].lerp(route[i],remain/step)
		remain-=step
	return route[-1]

func routine_for(pid:int)->Dictionary:
	if sim==null or not sim.people.has(pid):return {"position":Vector2.ZERO,"activity":"—","phase":"—","frame":0}
	var person:Dictionary=sim.people[pid]
	if plan.is_empty():plan=sim.get_settlements()
	var ass:Dictionary=plan.get("assignments",{}).get(pid,{})
	if ass.is_empty() or person.army>0:
		return {"position":Vector2(sim.pos(person.tile))+Vector2(.5,.5),"activity":person.activity,"phase":"—","frame":0}
	var home:=Vector2(sim.pos(ass.home_tile))+Vector2(ass.home_local)
	var work:=Vector2(sim.pos(ass.work_tile))+Vector2(ass.work_local)
	var distance:float=ass.distance
	var commute:=maxf(3.8,distance/.37)
	var home_time:=8.0
	var work_time:=22.0
	var cycle:=home_time+commute*2+work_time
	# Each person has a staggered timetable; walking speed does not scale with world fast-forward.
	var phase:=fposmod(routine_clock+float((pid*17)%13)*.51,cycle)
	var position:=home
	var activity:="Em casa"
	var state:="Casa"
	var frame:=0
	if person.job in ["Criança","Ancião"]:
		position=home+Vector2(sin(routine_clock*.42+pid)*.035,cos(routine_clock*.33+pid)*.025)
		activity="Brincando perto de casa" if person.job=="Criança" else "Convivendo com a família"
		state="Casa"
	elif phase<home_time:
		position=home
	elif phase<home_time+commute:
		position=_route_point(ass.route,distance*(phase-home_time)/commute)
		activity="Indo trabalhar";state="Caminho";frame=1+int(routine_clock*3.5)%2
	elif phase<home_time+commute+work_time:
		var amp:float=ass.site_size*.10 if ass.kind=="Campos" else .024
		position=work+Vector2(sin(routine_clock*.54+pid)*amp,cos(routine_clock*.42+pid)*amp*.65)
		activity=person.activity
		if ass.kind=="Campos" and person.job=="Agricultor":activity="Cultivando a lavoura"
		elif person.job=="Lenhador":activity="Cortando e preparando madeira"
		elif person.job=="Mineiro":activity="Extraindo pedra"
		elif person.job=="Comerciante":activity="Trabalhando no comércio"
		elif person.job=="Sacerdote":activity="Cuidando da comunidade"
		elif person.job=="Soldado":activity="Vigiando o povoado"
		elif person.job in ["Artesão","Construtor"]:activity="Trabalhando na oficina"
		if ass.kind=="Moradias" and person.job not in ["Criança","Ancião"]:activity="Ofício no povoado (sem instalação própria)"
		state="Trabalho";frame=3+int(routine_clock*1.7+pid)%2 if animating else 3
	else:
		var progress:float=(phase-home_time-commute-work_time)/commute
		position=_route_point(ass.route,distance*(1.0-progress))
		activity="Voltando para casa";state="Caminho";frame=1+int(routine_clock*3.5)%2
	return {"position":position,"activity":activity,"phase":state,"frame":frame,"assignment":ass}

func _draw_people(o:Vector2,s:float)->void:
	visible_civilians=0;omitted_civilians=0
	var entries:Array=[]
	var used:Dictionary={}
	var nearby:Dictionary={}
	var unit:=clampf(s*.17,7.0,44.0)
	var max_density:=2 if s<25 else 5 if s<55 else 9
	var min_dist:=maxf(3.0,unit*.58)
	# The selected citizen is always visible even when a crowded legacy save is opened.
	var ids:Array=sim.people.keys()
	if selected_person in ids:ids.erase(selected_person);ids.push_front(selected_person)
	for pid in ids:
		var p:Dictionary=sim.people[pid]
		if not p.alive or p.army!=0 or not sim.realms.has(p.realm):continue
		var state:=routine_for(pid)
		var world_pos:Vector2=state.position
		var at:=o+world_pos*s
		if not _visible(at):continue
		var tile:=Vector2i(world_pos.floor())
		var cell:=Vector2i((at/min_dist).floor())
		var blocked:=false
		for dx in range(-1,2):
			for dy in range(-1,2):
				var k:=cell+Vector2i(dx,dy)
				if nearby.has(k) and nearby[k].distance_to(at)<min_dist:blocked=true
		if pid!=selected_person and (used.get(tile,0)>=max_density or blocked):
			omitted_civilians+=1
			continue
		used[tile]=int(used.get(tile,0))+1;nearby[cell]=at
		entries.append({"pid":pid,"at":at,"person":p,"frame":state.frame})
	entries.sort_custom(func(a,b):return a.at.y<b.at.y)
	for e in entries:
		var pid:int=e.pid;var p:Dictionary=e.person;var at:Vector2=e.at
		var c:=Color(sim.realms[p.realm].color)
		if s<22:
			draw_circle(at+Vector2(0,1),1.8,Color("#334232"))
			draw_circle(at,1.25,c.lightened(.20))
		else:
			var tex:=_sprite("pessoa",c,p.job,e.frame,pid%4,p.age<15*12)
			draw_texture_rect(tex,Rect2(at-Vector2(unit*.5,unit*.87),Vector2.ONE*unit),false)
			if pid==selected_person:draw_arc(at-Vector2(0,unit*.30),unit*.53,0,TAU,28,GOLD,1.7,true)
		hit_people[pid]=at;visible_civilians+=1

func _draw_armies(o:Vector2,s:float)->void:
	for aid in sim.armies:
		var a:Dictionary=sim.armies[aid]
		if not sim.realms.has(a.realm):continue
		var at:=o+(Vector2(sim.pos(a.previous)).lerp(Vector2(sim.pos(a.tile)),fraction)+Vector2(.5,.5))*s
		if not _visible(at):continue
		var c:=Color(sim.realms[a.realm].color)
		var radius:=clampf(s*.43,8,19)
		if s>=28 and not a.soldiers.is_empty():
			var target:=o+(Vector2(sim.pos(a.target))+Vector2(.5,.5))*s
			if _visible(target,s) and at.distance_to(target)>s*.5:
				draw_dashed_line(at,target,Color(c,.65),maxf(1.0,s*.022),6.0)
			var unit:=clampf(s*.24,14,31)
			var shown:=mini(9,a.soldiers.size())
			for n in range(shown):
				var p:Dictionary=sim.people[a.soldiers[n]]
				var pt:=at+Vector2((n%3-1)*unit*.80,(int(n/3.0)-1)*unit*.63)
				var step:=1+int(routine_clock*3+n)%2 if animating else 0
				var key:="mil:%s:%s:%s:%d:%d"%[c.to_html(),p.gear.weapon,str([p.gear.shield,p.gear.armor]),step,p.id%4]
				if not sprites.has(key):sprites[key]=ImageTexture.create_from_image(ART.person(c,"Soldado",step,p.id%4,false,p.gear))
				draw_texture_rect(sprites[key],Rect2(pt-Vector2.ONE*unit*.5,Vector2.ONE*unit),false)
			var caption:="⚑ "+str(a.soldiers.size())
			var width:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
			var plaque:=Rect2(at+Vector2(-width*.5-5,unit*1.0),Vector2(width+10,18))
			draw_rect(plaque,Color("#172825e8"));draw_rect(plaque,c,false,1)
			draw_string(font,plaque.position+Vector2(5,13),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
			hit_armies[aid]=at
			continue
		var r:=Rect2(at-Vector2(radius,radius),Vector2.ONE*radius*2)
		draw_rect(r.grow(2),Color("#192826"))
		draw_rect(r,c.darkened(.58))
		draw_rect(r,c.lightened(.20),false,2)
		draw_line(at-Vector2(radius*.47,radius*.5),at+Vector2(radius*.47,radius*.5),Color("#f1e2bf"),2.2)
		draw_line(at+Vector2(-radius*.47,radius*.5),at+Vector2(radius*.47,-radius*.5),Color("#f1e2bf"),2.2)
		var txt:=str(a.soldiers.size())
		var w:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		draw_rect(Rect2(at+Vector2(radius+4,-9),Vector2(w+10,18)),Color("#172825e8"))
		draw_string(font,at+Vector2(radius+9,4),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		hit_armies[aid]=at

func _city_label(cid:int,s:float,capital:bool)->void:
	var c:Dictionary=sim.cities[cid]
	var realm:Dictionary=sim.realms[c.realm]
	var col:=Color(realm.color)
	var at:Vector2=hit_cities[cid]
	var label:="%s  ·  %d"%[realm.name if capital else c.name,realm.population if capital else c.population]
	if label.length()>41:label=label.left(38)+"…"
	var fsize:=12 if s<24 else 14
	var w:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize).x
	var rr:=Rect2(at+Vector2(-w*.5-10,-s*.52-26),Vector2(w+20,23))
	if not _visible(rr.position) or not _visible(rr.end):return
	var intersects:=false
	for other in label_rects:
		if rr.intersects(other):intersects=true;break
	if intersects:
		rr.position.y=at.y+s*.55+3
		for other in label_rects:
			if rr.intersects(other):return
	if not _visible(rr.position) or not _visible(rr.end):return
	label_rects.append(rr)
	label_hits[cid]=rr
	draw_rect(rr,Color("#172d2be8"))
	draw_rect(rr,Color("#b8b59d") if c.realm==selected else Color("#52675f"),false,1)
	draw_rect(Rect2(rr.position,Vector2(3,rr.size.y)),col)
	draw_string(font,rr.position+Vector2(9,16),label,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize,Color("#f4ead5"))

func _draw_hover(o:Vector2,s:float)->void:
	if not sim.valid(hover_tile):return
	var i:=sim.index(hover_tile)
	var p:=o+Vector2(hover_tile)*s
	var color:=Color("#e8e3bf")
	if founding:color=Color("#b8e0a2") if (i in sim.free_frontier(selected) if granting else sim.habitable(i) and sim.owners[i]==0) else Color("#e48f7c")
	draw_rect(Rect2(p,Vector2.ONE*s),Color(color,.20))
	draw_rect(Rect2(p,Vector2.ONE*s),color,false,1.6)

func _draw_hud(s:float)->void:
	var tag:="EXPANDIR FRONTEIRA" if granting else "MODO FUNDAÇÃO" if founding else layer.to_upper()
	var txt:="%s   ·   %.0f%%"%[tag,zoom*100]
	if show_people and s<13:txt+="   ·   Aproxime para ver moradores"
	elif show_people and omitted_civilians>0:txt+="   ·   %d visíveis, %d ocultos por lotação"%[visible_civilians,omitted_civilians]
	var w:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	draw_rect(Rect2(10,10,w+18,27),Color("#172b29e8"))
	draw_rect(Rect2(10,10,w+18,27),Color("#66766a"),false,1)
	draw_string(font,Vector2(19,28),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD if founding else Color("#d7ddcb"))
	if zoom>=1.55 and size.x>260 and size.y>210:
		var ms:=Vector2(144,92)
		mini_rect=Rect2(size-ms-Vector2(12,12),ms)
		draw_rect(mini_rect.grow(4),Color("#192d2beb"))
		draw_texture_rect(map_tex,mini_rect,false)
		if layer!="Terreno":
			var scale:=ms/Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)
			for id in sim.realms:
				for tile in sim.realms[id].tiles:
					draw_rect(Rect2(mini_rect.position+Vector2(sim.pos(tile))*scale,scale),Color(_map_color(id),.6))
		var start:=(-origin()/s).clamp(Vector2.ZERO,Vector2(WorldSim.WIDTH,WorldSim.HEIGHT))
		var end:=((size-origin())/s).clamp(Vector2.ZERO,Vector2(WorldSim.WIDTH,WorldSim.HEIGHT))
		var mscale:=ms/Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)
		draw_rect(Rect2(mini_rect.position+start*mscale,(end-start)*mscale),GOLD,false,1.5)
		draw_rect(mini_rect,Color("#c0bca2"),false,1)
	else:mini_rect=Rect2()

func _nearest(points:Dictionary,at:Vector2,limit:float)->int:
	var best:=0
	var d:=limit
	for id in points:
		var v:float=points[id].distance_to(at)
		if v<d:d=v;best=id
	return best

func _hover(at:Vector2)->void:
	if sim==null:return
	var p:=Vector2i(((at-origin())/tile_size()).floor())
	if p==hover_tile and tile_size()<25:return
	hover_tile=p
	if not sim.valid(p):
		hover_changed.emit("Roda: aproximar  •  Botão direito: mover  •  Clique: inspecionar")
		return
	var i:=sim.index(p)
	var terrain_name:String=["Mar","Planície","Floresta","Montanha"][sim.terrain[i]]
	var id:int=sim.owners[i]
	var name:String=sim.realms[id].name if sim.realms.has(id) else "Terra livre" if sim.habitable(i) else "Inabitável"
	var extra:=""
	if sim.realms.has(id):
		var r:Dictionary=sim.realms[id]
		match layer:
			"Religião":extra="  •  "+str(r.religion)
			"Ideologia":extra="  •  "+str(r.ideology)
			"Estabilidade":extra="  •  %.0f/100"%r.stability
	if city_blocks.has(i):
		var cid:int=city_blocks[i]
		if sim.cities.has(cid):extra+="  •  "+str(sim.cities[cid].name)
	for key in hit_sites:
		if hit_sites[key].has_point(at) and plan.sites.has(key):
			var site:Dictionary=plan.sites[key]
			extra+="  •  "+("Lavoura" if site.kind=="Campos" else str(site.kind))
			break
	if founding:extra+="  •  Clique em terra fronteiriça" if granting else "  •  Clique para fundar"
	hover_changed.emit("%s  •  %s  •  %d, %d%s"%[name,terrain_name,p.x,p.y,extra])
	queue_redraw()

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:zoom_at(zoom*1.22,event.position)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:zoom_at(zoom/1.22,event.position)
		elif event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			dragging=event.pressed
			previous=event.position
		elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			if sim==null:return
			if mini_rect.has_area() and mini_rect.has_point(event.position):
				var relative:Vector2=(event.position-mini_rect.position)/mini_rect.size
				var dest:=Vector2i(relative*Vector2(WorldSim.WIDTH,WorldSim.HEIGHT))
				if sim.valid(dest):center_at(sim.index(dest))
				return
			if not founding:
				for cid in label_hits:
					if label_hits[cid].has_point(event.position) and sim.cities.has(cid):
						var city:Dictionary=sim.cities[cid]
						if city.tile==sim.realms[city.realm].capital:realm_selected.emit(city.realm)
						else:city_selected.emit(cid)
						return
			var p:=Vector2i(((event.position-origin())/tile_size()).floor())
			if not sim.valid(p):return
			if founding:tile_clicked.emit(p);return
			var a:=_nearest(hit_armies,event.position,maxf(8,tile_size()*.40))
			if a>0:army_selected.emit(a);return
			var c:=_nearest(hit_cities,event.position,maxf(7,tile_size()*.43))
			if event.ctrl_pressed:
				var block_id:int=city_blocks.get(sim.index(p),c)
				if block_id>0:city_selected.emit(block_id);return
			if tile_size()>=18 and not event.shift_pressed:
				var pid:=_nearest(hit_people,event.position,maxf(4,tile_size()*.12))
				if pid>0:person_selected.emit(pid);return
			for key in hit_sites:
				if hit_sites[key].has_point(event.position):
					site_selected.emit(key);return
			if c>0:city_selected.emit(c);return
			var owner:int=sim.owners[sim.index(p)]
			if owner>0:realm_selected.emit(owner)
	elif event is InputEventMouseMotion:
		if dragging:
			offset+=event.position-previous;previous=event.position
			_clamp_offset();queue_redraw()
		_hover(event.position)
