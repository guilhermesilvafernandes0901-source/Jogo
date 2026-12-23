class_name WorldMap
extends Control
signal tile_clicked(pos:Vector2i)
signal realm_selected(id:int)
signal person_selected(id:int)
signal city_selected(id:int)
signal army_selected(id:int)
signal view_changed(zoom_level:float)
signal hover_changed(description:String)
const ART=preload("res://scripts/world_art.gd")
const FOG:=Color("#172c30")
const GOLD:=Color("#e5cb90")
var sim:WorldSim
var selected:=0
var selected_person:=0
var founding:=false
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
	frame_timer+=delta
	if frame_timer>=0.045:
		frame_timer=0.0
		if not is_equal_approx(last_fraction,fraction):
			last_fraction=fraction
			queue_redraw()

func tile_size()->float:
	return clampf(minf(size.x/WorldSim.WIDTH,size.y/WorldSim.HEIGHT)*zoom,2.0,154.0)

func origin()->Vector2:
	return (size-Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size())*.5+offset

func center_at(tile:int)->void:
	if sim==null or tile<0 or tile>=sim.terrain.size():return
	offset=(Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*.5-Vector2(sim.pos(tile))-Vector2(.5,.5))*tile_size()
	_clamp_offset()
	view_changed.emit(zoom)
	queue_redraw()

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
	zoom=clampf(value,.70,16.0)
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

func _sprite(kind:String,col:Color,job:String="",step:int=0,skin:int=0,child:bool=false)->ImageTexture:
	var key:="%s:%s:%s:%d:%d:%s"%[kind,col.to_html(),job,step,skin,child]
	if not sprites.has(key):
		var img:Image=ART.person(col,job,step,skin,child) if kind=="pessoa" else ART.building(kind,col)
		sprites[key]=ImageTexture.create_from_image(img)
	return sprites[key]

func _map_color(id:int)->Color:
	var r:Dictionary=sim.realms[id]
	match layer:
		"Religião":
			var ix:=WorldSim.FAITHS.find(r.religion)
			return Color(WorldSim.COLORS[(ix+2)%WorldSim.COLORS.size()])
		"Ideologia":
			var ix:=WorldSim.IDEOLOGIES.find(r.ideology)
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
	hit_people.clear();hit_cities.clear();hit_armies.clear();label_rects.clear();label_hits.clear();city_blocks.clear();center_tiles.clear()
	for cid in sim.cities:center_tiles[sim.cities[cid].tile]=cid
	if layer!="Terreno":_draw_territories(o,s)
	var capital_ids:Array=[]
	var city_ids:Array=[]
	for cid in sim.cities:
		var c:Dictionary=sim.cities[cid]
		if not sim.realms.has(c.realm):continue
		var p:=o+Vector2(sim.pos(c.tile))*s
		if not _visible(p,s):continue
		var capital:bool=c.tile==sim.realms[c.realm].capital
		hit_cities[cid]=p+Vector2.ONE*s*.5
		_draw_city(p,s,c,Color(sim.realms[c.realm].color),capital)
		if capital:capital_ids.append(cid)
		else:city_ids.append(cid)
	if show_people and s>=7:_draw_people(o,s)
	if show_armies:_draw_armies(o,s)
	if show_labels:
		for cid in capital_ids+city_ids:
			var c:Dictionary=sim.cities[cid]
			var capital:bool=c.tile==sim.realms[c.realm].capital
			if capital or s>=22:_city_label(cid,s,capital)
	_draw_hover(o,s)
	_draw_hud(s)

func _draw_territories(o:Vector2,s:float)->void:
	for id in sim.realms:
		var r:Dictionary=sim.realms[id]
		var col:=_map_color(id)
		for i in r.tiles:
			var p:=o+Vector2(sim.pos(i))*s
			if not _visible(p,s):continue
			draw_rect(Rect2(p,Vector2(s+.2,s+.2)),Color(col,.13 if id!=selected else .23))
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var n:=sim.pos(i)+Vector2i(d)
				if sim.valid(n) and sim.owners[sim.index(n)]==id:continue
				var a:=p
				var b:=p
				if d==Vector2i.UP:b+=Vector2(s,0)
				elif d==Vector2i.DOWN:a+=Vector2(0,s);b+=Vector2(s,s)
				elif d==Vector2i.LEFT:b+=Vector2(0,s)
				else:a+=Vector2(s,0);b+=Vector2(s,s)
				var thickness:=clampf(s*.065,1.5,3.0)
				draw_line(a,b,Color("#233a36"),thickness+2)
				draw_line(a,b,col.lightened(.1) if id==selected else Color(col,.88),thickness)

func _draw_city(p:Vector2,s:float,c:Dictionary,col:Color,capital:bool)->void:
	var center:=p+Vector2.ONE*s*.5
	var b:Dictionary=c.buildings
	var blocks:Array[int]=[c.tile]
	city_blocks[c.tile]=c.id
	# Only display extensions on habitable territory actually owned by this city’s kingdom.
	var desired:=clampi(ceili((b["Moradias"]+b["Campos"])/7.0),1,5)
	var neighbors:=sim.adjacent(c.tile)
	for i in neighbors:
		if blocks.size()>=desired:break
		if sim.habitable(i) and sim.owners[i]==c.realm and not center_tiles.has(i) and not city_blocks.has(i):
			blocks.append(i);city_blocks[i]=c.id
	# Suburban blocks visually represent existing buildings, not additional buildings.
	var homes:=clampi(b["Moradias"],1,18)
	var fields_count:=clampi(b["Campos"],0,8)
	var special:Array[String]=[]
	for k in ["Templo","Mercado","Quartel","Oficina","Mina","Serraria"]:
		if b[k]>0:special.append(k)
	for block_idx in range(blocks.size()):
		var q:=origin()+Vector2(sim.pos(blocks[block_idx]))*s
		if not _visible(q,s):continue
		var contents:Array[String]=[]
		if block_idx==0:
			contents.append_array(special)
			for n in range(mini(homes,5 if blocks.size()>1 else 10)):contents.append("Moradias")
			homes=maxi(0,homes-(5 if blocks.size()>1 else 10))
			if blocks.size()==1 and fields_count>0:contents.append("Campos")
		elif block_idx==1 and fields_count>0:
			for n in range(mini(4,fields_count)):contents.append("Campos")
			fields_count=maxi(0,fields_count-4)
			for n in range(mini(2,homes)):contents.append("Moradias")
			homes=maxi(0,homes-2)
		else:
			for n in range(mini(6,homes)):contents.append("Moradias")
			homes=maxi(0,homes-6)
			if fields_count>0:contents.append("Campos");fields_count-=1
		_draw_block(q,s,contents,col,block_idx==0,b["Muralhas"]>0 and block_idx==0)
		if block_idx!=0:
			var start:=q+Vector2.ONE*s*.5
			var direction:=(center-start).normalized()
			var boundary:=start+direction*s*.5
			draw_line(boundary-direction*s*.12,boundary+direction*s*.12,Color("#ad9873"),maxf(1,s*.11))
	if s<20:
		# Atlas pin overlays the tiny rooftops.
		var radius:=clampf(s*.43,4.0,9.0)
		draw_circle(center+Vector2(0,2),radius+1.5,Color("#1c302ecc"))
		draw_circle(center,radius+1,GOLD if capital else Color("#c5c5ae"))
		draw_circle(center,radius,col.darkened(.42))
		var w:=radius*.67
		draw_colored_polygon(PackedVector2Array([center+Vector2(-w,-1),center+Vector2(0,-w-1),center+Vector2(w,-1),center+Vector2(w,w),center+Vector2(-w,w)]),Color("#efe0bb"))
	elif capital:
		var a:=center+Vector2(s*.31,-s*.32)
		draw_line(a,a+Vector2(0,s*.30),Color("#58452f"),maxf(1,s*.017))
		draw_colored_polygon(PackedVector2Array([a,a+Vector2(s*.22,s*.05),a+Vector2(s*.10,s*.12),a+Vector2(0,s*.15)]),col.lightened(.13))

func _draw_block(p:Vector2,s:float,kinds:Array[String],col:Color,central:bool,walls:bool)->void:
	if kinds.is_empty():return
	var clearing:=Rect2(p+Vector2.ONE*s*.045,Vector2.ONE*s*.91)
	draw_rect(clearing,Color("#81955b"))
	if central or kinds.size()>4:
		draw_rect(Rect2(p+Vector2(s*.43,s*.04),Vector2(s*.14,s*.92)),Color("#b19d77"))
		draw_rect(Rect2(p+Vector2(s*.04,s*.43),Vector2(s*.92,s*.14)),Color("#b19d77"))
	var slots:=[Vector2(.25,.25),Vector2(.73,.25),Vector2(.25,.73),Vector2(.73,.73),Vector2(.49,.14),Vector2(.49,.86),Vector2(.13,.49),Vector2(.85,.49),Vector2(.28,.46),Vector2(.71,.46),Vector2(.12,.14),Vector2(.85,.85)]
	var unit:=s*.45 if kinds.size()<=4 else s*.30
	if kinds.size()>=9:unit=s*.255
	var n:=mini(slots.size(),kinds.size())
	for index in range(n):
		var at:Vector2=p+slots[index]*s
		draw_texture_rect(_sprite(kinds[index],col),Rect2(at-Vector2.ONE*unit*.5,Vector2.ONE*unit),false)
	if walls:
		draw_rect(clearing,Color("#4e5550"),false,maxf(1.5,s*.07))
		draw_rect(clearing.grow(-s*.025),Color("#c0bda0"),false,maxf(1,s*.026))

func _draw_people(o:Vector2,s:float)->void:
	var rendered:=0
	var step:=int(fraction*6.0)%2
	for pid in sim.people:
		var p:Dictionary=sim.people[pid]
		if not p.alive or p.army!=0 or not sim.realms.has(p.realm):continue
		if s<16 and pid%5!=0 and pid!=selected_person:continue
		if s<25 and pid%2!=0 and pid!=selected_person:continue
		var shift:=Vector2(((pid*37)%83)/100.0+.08,((pid*61)%83)/100.0+.08)
		var pos:=Vector2(sim.pos(p.previous)).lerp(Vector2(sim.pos(p.tile)),fraction)
		var at:=o+(pos+shift)*s
		if not _visible(at):continue
		if rendered>1800 and pid!=selected_person:continue
		rendered+=1
		var c:=Color(sim.realms[p.realm].color)
		if s<18:
			draw_circle(at+Vector2(0,1),1.55,Color("#23352f"))
			draw_circle(at,1.1,c.lightened(.25))
		else:
			var unit:=clampf(s*.23,6.0,29.0)
			var phase:=step if p.previous!=p.tile and fraction<.99 else 0
			var tex:=_sprite("pessoa",c,p.job,phase,pid%4,p.age<15*12)
			draw_texture_rect(tex,Rect2(at-Vector2(unit*.5,unit*.82),Vector2.ONE*unit),false)
			if pid==selected_person:
				draw_arc(at-Vector2(0,unit*.26),unit*.57,0,TAU,24,GOLD,1.7,true)
		hit_people[pid]=at

func _draw_armies(o:Vector2,s:float)->void:
	for aid in sim.armies:
		var a:Dictionary=sim.armies[aid]
		if not sim.realms.has(a.realm):continue
		var at:=o+(Vector2(sim.pos(a.previous)).lerp(Vector2(sim.pos(a.tile)),fraction)+Vector2(.5,.5))*s
		if not _visible(at):continue
		var c:=Color(sim.realms[a.realm].color)
		var radius:=clampf(s*.43,8,19)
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
	if founding:color=Color("#b8e0a2") if sim.habitable(i) and sim.owners[i]==0 else Color("#e48f7c")
	draw_rect(Rect2(p,Vector2.ONE*s),Color(color,.20))
	draw_rect(Rect2(p,Vector2.ONE*s),color,false,1.6)

func _draw_hud(s:float)->void:
	var tag:="MODO FUNDAÇÃO" if founding else layer.to_upper()
	var txt:="%s   ·   %.0f%%"%[tag,zoom*100]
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
	if p==hover_tile:return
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
	if founding:extra+="  •  Clique para fundar"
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
			if c>0:city_selected.emit(c);return
			var owner:int=sim.owners[sim.index(p)]
			if owner>0:realm_selected.emit(owner)
	elif event is InputEventMouseMotion:
		if dragging:
			offset+=event.position-previous;previous=event.position
			_clamp_offset();queue_redraw()
		_hover(event.position)
