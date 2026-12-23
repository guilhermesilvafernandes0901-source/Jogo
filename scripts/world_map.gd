class_name WorldMap
extends Control
signal tile_clicked(pos:Vector2i)
signal realm_selected(id:int)
signal person_selected(id:int)
signal city_selected(id:int)
signal army_selected(id:int)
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
var frame_timer:=0.0
var terrain_colors:=[Color("#2b5e7d"),Color("#83a651"),Color("#4f8050"),Color("#88938c")]
var hit_people:Dictionary={}
var hit_cities:Dictionary={}
var hit_armies:Dictionary={}
var map_tex:ImageTexture
var tex_seed:=-1

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(true)
func _process(delta:float)->void:
	frame_timer+=delta
	if frame_timer>=0.075:
		frame_timer=0.0
		queue_redraw()
func tile_size()->float:return clampf(minf(size.x/WorldSim.WIDTH,size.y/WorldSim.HEIGHT)*zoom,1.7,70.0)
func origin()->Vector2:return (size-Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size())*0.5+offset
func center_at(tile:int)->void:
	offset=(Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*0.5-Vector2(sim.pos(tile))-Vector2(.5,.5))*tile_size()
	queue_redraw()
func zoom_at(value:float,at:Vector2)->void:
	var world:Vector2=(at-origin())/tile_size()
	zoom=clampf(value,0.65,7.0)
	offset=at-(size-Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size())*0.5-world*tile_size()
	queue_redraw()

func _terrain_texture()->void:
	if sim==null or sim.terrain.is_empty():return
	if map_tex!=null and tex_seed==sim.seed_value:return
	tex_seed=sim.seed_value
	var img:=Image.create_empty(WorldSim.WIDTH*4,WorldSim.HEIGHT*4,false,Image.FORMAT_RGBA8)
	for y in range(WorldSim.HEIGHT):
		for x in range(WorldSim.WIDTH):
			var t:int=sim.terrain[y*WorldSim.WIDTH+x]
			var base:Color=terrain_colors[t]
			var variation:float=((x*19+y*37)%7-3)*0.017
			for yy in range(4):
				for xx in range(4):
					var pixel:=base.lightened(variation+((x*41+y*13+yy*3+xx*17)%5)*0.007)
					if t==2 and (yy in [0,1,2] and xx in [1,2]):pixel=Color("#386148")
					if t==2 and yy==3 and xx==1:pixel=Color("#6d5a3e")
					if t==3 and yy>=xx and xx<2:pixel=Color("#b1b4a1")
					if t==0 and yy==1 and xx==2 and (x+y)%9==0:pixel=base.lightened(.10)
					img.set_pixel(x*4+xx,y*4+yy,pixel)
	map_tex=ImageTexture.create_from_image(img)

func _map_color(id:int)->Color:
	var r:Dictionary=sim.realms[id]
	match layer:
		"Religião":
			var ix:=WorldSim.FAITHS.find(r.religion)
			return Color(WorldSim.COLORS[(ix+2)%WorldSim.COLORS.size()])
		"Ideologia":
			var ix:=WorldSim.IDEOLOGIES.find(r.ideology)
			return Color(WorldSim.COLORS[(ix+4)%WorldSim.COLORS.size()])
		"Estabilidade":return Color("#cf5c55").lerp(Color("#7ac788"),float(r.stability)/100)
		_:return Color(r.color)

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142b39"))
	if sim==null or sim.terrain.is_empty():return
	_terrain_texture()
	var s:=tile_size();var o:=origin()
	draw_texture_rect(map_tex,Rect2(o,Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*s),false)
	hit_people.clear();hit_cities.clear();hit_armies.clear()
	if layer!="Terreno":
		for id in sim.realms:
			var r:Dictionary=sim.realms[id]
			var col:=_map_color(id)
			for i in r.tiles:
				var p:=o+Vector2(sim.pos(i))*s
				if not Rect2(Vector2(-s,-s),size+Vector2(s*2,s*2)).has_point(p):continue
				draw_rect(Rect2(p,Vector2(s+.15,s+.15)),Color(col,0.22 if id!=selected else 0.42))
				for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var n:=sim.pos(i)+Vector2i(d)
					if sim.valid(n) and sim.owners[sim.index(n)]==id:continue
					var a:=p;var b:=p
					if d==Vector2i.UP:b+=Vector2(s,0)
					elif d==Vector2i.DOWN:a+=Vector2(0,s);b+=Vector2(s,s)
					elif d==Vector2i.LEFT:b+=Vector2(0,s)
					else:a+=Vector2(s,0);b+=Vector2(s,s)
					draw_line(a,b,col,clampf(s*0.14,1,2.5))
	# Roads between nearby settlements: visual hints, not teleport routes.
	for id in sim.realms:
		var r:Dictionary=sim.realms[id]
		for cid in r.cities:
			var c:Dictionary=sim.cities[cid]
			if c.tile!=r.capital and s>=7:
				draw_line(o+(Vector2(sim.pos(r.capital))+.5*Vector2.ONE)*s,o+(Vector2(sim.pos(c.tile))+.5*Vector2.ONE)*s,Color("#bca67a88"),maxf(1,s*.10))
	for cid in sim.cities:
		var c:Dictionary=sim.cities[cid]
		if not sim.realms.has(c.realm):continue
		var p:=o+Vector2(sim.pos(c.tile))*s
		var center:=p+Vector2(s,s)*.5
		var col:=Color(sim.realms[c.realm].color)
		if not Rect2(Vector2(-s,-s),size+Vector2(s*2,s*2)).has_point(p):continue
		hit_cities[cid]=center
		_draw_city(p,s,c,col)
		if c.tile==sim.realms[c.realm].capital or s>17:
			var label:String="%s · %d"%[sim.realms[c.realm].name if c.tile==sim.realms[c.realm].capital else c.name,c.population]
			var fs:=11 if s<16 else 13
			var w:=ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
			var at:=center+Vector2(-w*.5,-s*.8-2)
			draw_rect(Rect2(at-Vector2(3,fs),Vector2(w+6,fs+5)),Color("#15262edd"))
			draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col.lightened(.2))
	if show_people and s>=8:
		var rendered:=0
		for pid in sim.people:
			var p:Dictionary=sim.people[pid]
			if not p.alive or p.army!=0:continue
			if s<14 and pid%3!=0 and pid!=selected_person:continue
			var shift:=Vector2(((pid*37)%89)/100.0+0.07,((pid*61)%87)/100.0+0.06)
			var at:=o+(Vector2(sim.pos(p.previous)).lerp(Vector2(sim.pos(p.tile)),fraction)+shift)*s
			if not Rect2(Vector2.ZERO,size).has_point(at):continue
			if rendered>1800 and pid!=selected_person:continue
			rendered+=1
			var c:=Color(sim.realms[p.realm].color)
			var u:=clampf(s*.09,1.4,5.0)
			# Original tiny sprites: two feet, tunic, head and job accent.
			var walk:float=sin(fraction*TAU*3+pid)*u*.28 if p.previous!=p.tile else 0.0
			draw_rect(Rect2(at+Vector2(-u*.75,-u*.05),Vector2(u*.6,u*.95+walk)),Color("#283137"))
			draw_rect(Rect2(at+Vector2(u*.15,-u*.05),Vector2(u*.6,u*.95-walk)),Color("#283137"))
			draw_rect(Rect2(at+Vector2(-u,-u*1.4),Vector2(u*2,u*1.7)),c.lightened(.2))
			draw_rect(Rect2(at+Vector2(-u*.61,-u*2.25),Vector2(u*1.22,u*.95)),Color("#e6ba88"))
			if p.job=="Agricultor":draw_rect(Rect2(at+Vector2(u*.8,-u*.9),Vector2(u*.45,u*.95)),Color("#e4cb72"))
			elif p.job=="Soldado":draw_rect(Rect2(at+Vector2(u*.8,-u*1.4),Vector2(u*.45,u*1.9)),Color("#e4e4cf"))
			if pid==selected_person:draw_arc(at-Vector2(0,u*.6),u*2.3,0,TAU,20,Color.WHITE,1.3)
			hit_people[pid]=at
	if show_armies:
		for aid in sim.armies:
			var a:Dictionary=sim.armies[aid]
			var at:=o+(Vector2(sim.pos(a.previous)).lerp(Vector2(sim.pos(a.tile)),fraction)+Vector2(.5,.5))*s
			if not Rect2(Vector2.ZERO,size).has_point(at):continue
			var c:=Color(sim.realms[a.realm].color)
			var radius:=clampf(s*.42,4,17)
			draw_rect(Rect2(at-Vector2(radius,radius),Vector2(radius*2,radius*2)),Color("#202b35"))
			draw_rect(Rect2(at-Vector2(radius,radius),Vector2(radius*2,radius*2)),c,false,2)
			draw_line(at-Vector2(radius*.5,radius*.55),at+Vector2(radius*.5,radius*.55),Color.WHITE,2)
			draw_line(at+Vector2(-radius*.5,radius*.55),at+Vector2(radius*.5,-radius*.55),Color.WHITE,2)
			draw_string(ThemeDB.fallback_font,at+Vector2(radius+2,3),str(a.soldiers.size()),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
			hit_armies[aid]=at
	if founding:
		draw_rect(Rect2(Vector2(8,8),Vector2(280,32)),Color("#10252ddd"))
		draw_string(ThemeDB.fallback_font,Vector2(16,29),"Clique em terra livre para fundar",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)

func _draw_city(p:Vector2,s:float,c:Dictionary,col:Color)->void:
	var b:Dictionary=c.buildings
	# Buildings are increasingly dense at higher town levels.
	var scale:=clampf(s/12.0,0.7,5.0)
	var n:=mini(6,maxi(1,ceili(b["Moradias"]/2.0)))
	if s<9:n=1
	for i in range(n):
		var at:=p+Vector2((i%3)*s*.30+.05*s,int(i/3.0)*s*.32+.12*s)
		var w:=maxf(2,s*.26)
		draw_rect(Rect2(at+Vector2(0,s*.11),Vector2(w,s*.18)),Color("#c9b58d"))
		draw_colored_polygon(PackedVector2Array([at,at+Vector2(w,0),at+Vector2(w*.5,-s*.16)]),col.darkened(.12))
		draw_rect(Rect2(at+Vector2(w*.42,s*.18),Vector2(maxf(1,w*.20),maxf(1,s*.11))),Color("#604a37"))
	if b["Campos"]>0 and s>=10:
		var at:=p+Vector2(s*.6,s*.69)
		draw_rect(Rect2(at,Vector2(s*.35,s*.24)),Color("#b89e47"))
		for i in range(3):draw_line(at+Vector2(i*s*.12,0),at+Vector2(i*s*.12,s*.24),Color("#dbc875"),scale*.6)
	if b["Templo"]>0:
		var at:=p+Vector2(s*.16,s*.58)
		draw_rect(Rect2(at,Vector2(s*.25,s*.34)),Color("#d6cbbb"))
		draw_rect(Rect2(at+Vector2(s*.08,-s*.10),Vector2(s*.09,s*.22)),Color("#5a6264"))
	if b["Mercado"]>0:
		var at:=p+Vector2(s*.42,s*.64)
		draw_rect(Rect2(at,Vector2(s*.18,s*.23)),Color("#ad6544"))
		draw_line(at,at+Vector2(s*.18,0),Color("#efd097"),maxf(1,s*.07))
	if b["Muralhas"]>0:draw_rect(Rect2(p+Vector2(s*.03,s*.03),Vector2(s*.94,s*.94)),Color("#d0cbbb"),false,maxf(1,s*.06))

func _nearest(points:Dictionary,at:Vector2,limit:float)->int:
	var best:=0
	var d:=limit
	for id in points:
		var v:float=points[id].distance_to(at)
		if v<d:d=v;best=id
	return best
func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:zoom_at(zoom*1.2,event.position)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:zoom_at(zoom/1.2,event.position)
		elif event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			dragging=event.pressed;previous=event.position
		elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			var p:=Vector2i(((event.position-origin())/tile_size()).floor())
			if sim==null or not sim.valid(p):return
			if founding:tile_clicked.emit(p);return
			var a:=_nearest(hit_armies,event.position,maxf(7,tile_size()*.40))
			if a>0:army_selected.emit(a);return
			if tile_size()>=15 and not event.shift_pressed:
				var pid:=_nearest(hit_people,event.position,maxf(4,tile_size()*.16))
				if pid>0:person_selected.emit(pid);return
			var c:=_nearest(hit_cities,event.position,maxf(4,tile_size()*.30))
			if c>0 and event.ctrl_pressed:city_selected.emit(c);return
			realm_selected.emit(sim.owners[sim.index(p)])
	elif event is InputEventMouseMotion and dragging:
		offset+=event.position-previous;previous=event.position;queue_redraw()
