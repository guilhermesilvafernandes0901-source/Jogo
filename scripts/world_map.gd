class_name WorldMap
extends Control
signal tile_clicked(pos:Vector2i)
signal realm_selected(id:int)
var sim: WorldSim
var selected := 0
var founding := false
var zoom := 1.0
var offset := Vector2.ZERO
var dragging := false
var previous := Vector2.ZERO
var layers := true
var terrain_colors := [Color("#285a78"),Color("#789852"),Color("#426f4a"),Color("#7d8582")]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func tile_size() -> float:
	return clampf(minf(size.x / WorldSim.WIDTH, size.y / WorldSim.HEIGHT) * zoom, 2.0, 54.0)

func origin() -> Vector2:
	return (size - Vector2(WorldSim.WIDTH,WorldSim.HEIGHT)*tile_size()) * 0.5 + offset

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142a38"))
	if sim == null or sim.terrain.is_empty():return
	var s:float = tile_size()
	var o:Vector2 = origin()
	for y in range(WorldSim.HEIGHT):
		for x in range(WorldSim.WIDTH):
			var i:= y*WorldSim.WIDTH+x
			var p := o+Vector2(x,y)*s
			if p.x+s < 0 or p.y+s < 0 or p.x > size.x or p.y > size.y: continue
			var t:int=sim.terrain[i]
			var color:Color=terrain_colors[t]
			color=color.lightened(float((x*19+y*37)%7)/130.0-0.018)
			draw_rect(Rect2(p,Vector2(s+0.5,s+0.5)),color)
			if t == 2 and s >= 7:
				draw_rect(Rect2(p+Vector2(s*.39,s*.45),Vector2(s*.19,s*.43)),Color("#63533b"))
				draw_rect(Rect2(p+Vector2(s*.18,s*.14),Vector2(s*.66,s*.55)),Color("#2f5940"))
				draw_rect(Rect2(p+Vector2(s*.30,s*.03),Vector2(s*.41,s*.45)),Color("#598053"))
			if t == 3 and s>=5:
				draw_colored_polygon(PackedVector2Array([p+Vector2(s*.08,s*.85),p+Vector2(s*.51,s*.12),p+Vector2(s*.94,s*.85)]),Color("#a5ada7"))
			var id:int=sim.owners[i]
			if layers and id > 0 and sim.realms.has(id):
				var rc:=Color(sim.realms[id].color)
				draw_rect(Rect2(p,Vector2(s,s)),Color(rc,0.24 if id != selected else 0.42))
				for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var n:=Vector2i(x,y)+Vector2i(d)
					if not sim.valid(n) or sim.owners[sim.index(n)] != id:
						var a:=p
						var b:=p
						if d==Vector2i.UP: b+=Vector2(s,0)
						elif d==Vector2i.DOWN: a+=Vector2(0,s);b+=Vector2(s,s)
						elif d==Vector2i.LEFT: b+=Vector2(0,s)
						else: a+=Vector2(s,0);b+=Vector2(s,s)
						draw_line(a,b,rc,1.4)
	for id in sim.realms:
		var r:Dictionary=sim.realms[id]
		var col:=Color(r.color)
		var tiles:Array=r.tiles
		for k in range(mini(r.houses,tiles.size())):
			var i:int=tiles[k]
			var p:=o+Vector2(i%WorldSim.WIDTH,int(i/float(WorldSim.WIDTH)))*s
			draw_rect(Rect2(p+Vector2(s*.25,s*.40),Vector2(s*.5,s*.44)),Color("#c5ad82"))
			draw_colored_polygon(PackedVector2Array([p+Vector2(s*.12,s*.44),p+Vector2(s*.50,s*.09),p+Vector2(s*.88,s*.44)]),col.darkened(0.16))
			draw_rect(Rect2(p+Vector2(s*.44,s*.59),Vector2(s*.15,s*.25)),Color("#584736"))
		var c:int=r.capital
		var cp:=o+Vector2(c%WorldSim.WIDTH,int(c/float(WorldSim.WIDTH)))*s
		var font:=ThemeDB.fallback_font
		var label: String = "%s · %d" % [r.name,r.population]
		var left:=cp+Vector2(s/2.0-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x/2,-5)
		draw_rect(Rect2(left-Vector2(4,14),Vector2(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+8,18)),Color("#14202bdd"))
		draw_string(font,left,label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,col.lightened(.23))
	if founding:
		draw_string(ThemeDB.fallback_font,Vector2(15,25),"Clique em terra livre para fundar",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom=clampf(zoom*1.18,0.6,5.0)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom=clampf(zoom/1.18,0.6,5.0)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging=event.pressed
			previous=event.position
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var p:=Vector2i(((event.position-origin())/tile_size()).floor())
			if sim != null and sim.valid(p):
				if founding:tile_clicked.emit(p)
				else:realm_selected.emit(sim.owners[sim.index(p)])
	elif event is InputEventMouseMotion and dragging:
		offset+=event.position-previous
		previous=event.position
		queue_redraw()
