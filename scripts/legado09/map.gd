extends Control
signal person_clicked(id:int)
signal building_clicked(id:int)
signal region_clicked(index:int)
signal tile_clicked(tile:Vector2i)
signal animal_clicked(id:int)
const S=preload("res://scripts/legado09/sim.gd")
const CELL=40.0
const WORLD=Vector2(2560,1920)
const BROWN=Color("#77563d")
const INK=Color("#2d302a")
const PAPER=Color("#ece1c2")
var sim
var phase:=0.45
var running:=false
var regional:=false
var interiors:=false
var selected_person:=-1
var selected_building:=-1
var selected_region:=0
var placement:=""
var over_tile:=Vector2i(-1,-1)
var zoom:=3.6
var pan:=Vector2.ZERO
var camera_center:=S.SQUARE
var selected_animal:=-1
var animal_visual:Dictionary={}
var ground:Texture2D
var view_rect:=Rect2()
var mini_rect:=Rect2()
var show_names:=true

var terrain_dots: Array=[]
var trees: Array=[]
var stones: Array=[]
var font:Font=ThemeDB.fallback_font
var display_font:Font=preload("res://assets/fonts/GenesisDisplay.ttf")

func _ready()->void:
	clip_contents=true;mouse_filter=Control.MOUSE_FILTER_STOP
	var random=RandomNumberGenerator.new();random.seed=67127
	# Original hand-coloured procedural terrain. Cached once, smooth noise layers with soil,
	# grass and small stone flecks rather than a uniform colour.
	var noise=FastNoiseLite.new();noise.seed=67127;noise.frequency=.038
	var detail=FastNoiseLite.new();detail.seed=187;detail.frequency=.24
	var img=Image.create(640,480,false,Image.FORMAT_RGB8)
	for y in range(480):
		for x in range(640):
			var v=noise.get_noise_2d(x,y)
			var d=detail.get_noise_2d(x,y)
			var col=Color("#778453").lerp(Color("#a49a71"),clampf((v+.26)*1.2,0,1))
			if v<-.12:col=Color("#546847").lerp(col,clampf((v+.7)*1.8,0,1))
			if v>.36:col=Color("#997f60").lerp(col,.3)
			col=col.lightened(maxf(0,d*.12)).darkened(maxf(0,-d*.10))
			img.set_pixel(x,y,col)
	ground=ImageTexture.create_from_image(img)
	for i in range(6500):
		var p=Vector2(random.randf_range(0,WORLD.x),random.randf_range(0,WORLD.y))
		terrain_dots.append([p,random.randf_range(1,3.3),random.randf()])
	resized.connect(queue_redraw)
func fit_scale()->float:return minf(size.x/WORLD.x,size.y/WORLD.y)
func map_scale()->float:return fit_scale()*zoom
func origin()->Vector2:return size*.5-camera_center*map_scale()+pan
func world_at(screen:Vector2)->Vector2:return (screen-origin())/map_scale()
func world_pos(tile:Vector2i)->Vector2:return Vector2(tile)*CELL
func reset_view():zoom=3.6;camera_center=S.SQUARE;pan=Vector2.ZERO;queue_redraw()
func focus_at(pos:Vector2):camera_center=pos;pan=Vector2.ZERO;queue_redraw()
func overview():zoom=1.0;focus_at(WORLD*.5)
func zoom_by(by:float,center:Vector2=Vector2(-1,-1)):
	if center.x<0:center=size*.5
	var anchor=world_at(center);zoom=clampf(zoom*by,0.95,9.0);pan=center-size*.5+(camera_center-anchor)*map_scale();queue_redraw()
var order_mode := ""
var visual_positions:Dictionary={}
func person_pos(p:Dictionary)->Vector2:
	return visual_positions.get(p.id,p.pos)
func _process(delta:float)->void:
	if sim==null:return
	for p in sim.living():
		if not running:visual_positions[p.id]=p.pos
		else:visual_positions[p.id]=person_pos(p).move_toward(p.pos,delta*280.0)
	for a in sim.animals:
		if a.alive:animal_visual[a.id]=a.pos if not running else animal_visual.get(a.id,a.pos).move_toward(a.pos,delta*160.0)
	if running and not regional:
		phase=fposmod(phase+delta*.075,1.0);queue_redraw()
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseMotion:
		if not regional:
			if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE):
				camera_center=(camera_center-e.relative/map_scale()).clamp(Vector2.ZERO,WORLD);pan=Vector2.ZERO
			over_tile=Vector2i((world_at(e.position)/CELL).floor());queue_redraw()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP and not regional:zoom_by(1.17,e.position);accept_event()
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN and not regional:zoom_by(1.0/1.17,e.position);accept_event()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if regional:
				for i in range(sim.realms.size()):
					if e.position.distance_to(sim.realms[i].pos*size)<95:region_clicked.emit(i);return
				return
			if mini_rect.has_point(e.position):
				focus_at(((e.position-mini_rect.position)/mini_rect.size)*WORLD);accept_event();return
			var p=world_at(e.position)
			if order_mode in ["Caçador","Pastor"]:
				var found_animal=animal_at(p)
				if found_animal>=0:animal_clicked.emit(found_animal);return
				return
			if order_mode in ["Lenhador","Pedreiro","Coletor"]:
				var best_node=34.0;var node_id=-1
				var kind={"Lenhador":"wood","Pedreiro":"stone","Coletor":"food"}[order_mode]
				for n in sim.nodes:
					if n.kind!=kind or n.amount<=0:continue
					var dist=p.distance_to(n.pos-Vector2(0,10 if n.kind=="wood" else 0))
					if dist<best_node:best_node=dist;node_id=n.id
				if node_id>=0:tile_clicked.emit(sim.node_by_id(node_id).tile)
				else:tile_clicked.emit(Vector2i((p/CELL).floor()))
				return
			if placement!="" or order_mode!="":tile_clicked.emit(Vector2i((p/CELL).floor()));return
			var best:=23.0;var found:=-1
			for citizen in sim.living():
				var dist=p.distance_to(person_pos(citizen)-Vector2(0,10))
				if dist<best:best=dist;found=citizen.id
			if found!=-1:person_clicked.emit(found);return
			var found_animal=animal_at(p)
			if found_animal>=0:animal_clicked.emit(found_animal);return
			for b in sim.buildings:
				if Rect2(world_pos(b.tile),Vector2(b.size)*CELL).has_point(p):building_clicked.emit(b.id);return
			tile_clicked.emit(Vector2i((p/CELL).floor()))
func animal_at(p:Vector2)->int:
	var best:=25.0;var id:=-1
	for a in sim.animals:
		if not a.alive:continue
		var dist=p.distance_to(animal_visual.get(a.id,a.pos))
		if dist<best:best=dist;id=a.id
	return id
func polygon(vertices:Array,color:Color)->void:draw_colored_polygon(PackedVector2Array(vertices),color)
func line(a:Vector2,b:Vector2,c:Color,w:=1.0)->void:draw_line(a,b,c,w,true)
func oval(p:Vector2,rx:float,ry:float,c:Color)->void:
	var points=PackedVector2Array()
	for i in range(28):var angle=TAU*i/28.0;points.append(p+Vector2(cos(angle)*rx,sin(angle)*ry))
	draw_colored_polygon(points,c)
func label_at(p:Vector2,t:String,n:=16,c:=PAPER,face:Font=font)->void:draw_string(face,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func centered(p:Vector2,t:String,n:=16,c:=PAPER,face:Font=font)->void:
	var w=face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x;label_at(p-Vector2(w*.5,0),t,n,c,face)
func _draw()->void:
	if sim==null:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#1e2928"))
	if regional:draw_region();return
	view_rect=Rect2(world_at(Vector2.ZERO),size/map_scale()).grow(90)
	draw_set_transform(origin(),0,Vector2.ONE*map_scale())
	draw_land()
	for b in sim.buildings:
		if view_rect.intersects(Rect2(world_pos(b.tile),Vector2(b.size)*CELL)):draw_structure(b)
	var selected=sim.person(selected_person)
	if not selected.is_empty() and selected.alive and selected.pos.distance_to(selected.goal)>12.0:
		var trail=sim.nav_paths.get(selected.id,{})
		var previous:Vector2=person_pos(selected)
		if not trail.is_empty():
			for i in range(trail.index,trail.route.size()):
				var next:Vector2=trail.route[i];draw_dashed_line(previous,next,Color("#f5e1a17a"),1.5,8.0);previous=next
		draw_dashed_line(previous,selected.goal,Color("#f5e1a17a"),1.5,8.0)
	var ordered=sim.living();ordered.sort_custom(func(a,b):return person_pos(a).y<person_pos(b).y)
	var actors=[]
	for p in ordered:actors.append({"pos":person_pos(p),"obj":p,"human":true})
	for a in sim.animals:
		if a.alive:actors.append({"pos":animal_visual.get(a.id,a.pos),"obj":a,"human":false})
	actors.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for actor in actors:
		if not view_rect.has_point(actor.pos):continue
		if actor.human:draw_person(actor.obj,actor.pos)
		else:draw_animal(actor.obj,actor.pos)
	if not sim.frontier.raid.is_empty():draw_raid()
	if placement!="" and S.ITEMS.has(placement):
		var rect=Rect2(world_pos(over_tile),Vector2(S.ITEMS[placement].size)*CELL)
		var valid=not sim.blocked(over_tile,S.ITEMS[placement].size) and sim.can_afford(placement)
		draw_rect(rect,Color("#d8c98755") if valid else Color("#bd6a6355"));draw_rect(rect,Color("#f4daa2") if valid else Color("#f5a295"),false,3.0)
	draw_set_transform(Vector2.ZERO)
	if sim.season_weather=="Chuva":
		draw_rect(Rect2(Vector2.ZERO,size),Color("#647f9b16"))
		for i in range(45):
			var x=fposmod(i*137.2+phase*180,size.x)
			var y=fposmod(i*91.7+phase*820,size.y)
			line(Vector2(x,y),Vector2(x-4,y+13),Color("#becfd743"),1.1)
	draw_minimap()
	var rect=Rect2(14,14,242,58);draw_rect(rect,Color("#182722e8"));draw_rect(rect,Color("#c4a97980"),false,1)
	label_at(Vector2(26,37),"VALE DE AUREN",17,PAPER,display_font);label_at(Vector2(27,57),"%s · %s"%[sim.season(),sim.season_weather],12,Color("#c2c7b0"))
	if order_mode!="":
		label_at(Vector2(20,93),"ORDEM: "+order_mode+" · clique no alvo",15,Color("#f8df9e"))
	var maplabel="Roda: zoom · Botão direito: mover · Minimapa: navegar"
	var w=font.get_string_size(maplabel,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	draw_rect(Rect2(10,size.y-29,w+20,21),Color("#1b2923ca"));label_at(Vector2(20,size.y-14),maplabel,11)
func draw_land()->void:
	var tint:Color={"Primavera":Color.WHITE,"Verão":Color("#e8d4a5"),"Outono":Color("#d8b181"),"Inverno":Color("#bfcac1")}[sim.season()]
	draw_texture_rect(ground,Rect2(Vector2.ZERO,WORLD),false,tint)
	for dot in terrain_dots:
		var p:Vector2=dot[0];var r:float=dot[1];var tone:float=dot[2]
		if not view_rect.has_point(p):continue
		if tone<.45:
			draw_circle(p,r,Color("#a6a07755"))
		elif tone<.85:
			line(p,p+Vector2(-3,-7),Color("#536d428c"),1.2)
			line(p,p+Vector2(4,-5),Color("#a5b57397"),1.2)
		else:
			draw_circle(p,1.7,Color("#e4cc82"))
			draw_circle(p+Vector2(3,-2),1.4,Color("#e9dfb2"))
	# broad river with layered banks and water ripples at the eastern edge.
	var shore:Array=[];var water:Array=[]
	for y in range(-40,1961,40):
		var x=2400+sin(y*.006)*19+sin(y*.016)*11;shore.append(Vector2(x-23,y));water.append(Vector2(x,y))
	for y in range(1960,-41,-40):shore.append(Vector2(2600,y));water.append(Vector2(2600,y))
	polygon(shore,Color("#c0ae82"));polygon(water,Color("#476f76"))
	for y in range(0,1920,19):
		var x=2412+sin(y*.006)*20
		line(Vector2(x,y),Vector2(x+44+int(y)%45,y+3),Color("#7c9ea075"),2)
	var crossroads=S.SQUARE
	for b in sim.buildings:
		if b.kind=="Muralha":continue
		var door=world_pos(b.tile)+Vector2(b.size)*CELL*Vector2(.5,1.0)
		var elbow=Vector2(door.x,crossroads.y)
		line(door,elbow,Color("#8e7654"),19);line(elbow,crossroads,Color("#8e7654"),19)
		line(door,elbow,Color("#b39b70"),12);line(elbow,crossroads,Color("#b39b70"),12)
	oval(crossroads,96,38,Color("#ad956d"));oval(crossroads,80,32,Color("#c2ab7d"))
	# village gathering place: stone-ring hearth and benches.
	oval(crossroads,21,12,Color("#53564b"));oval(crossroads,15,8,Color("#564338"))
	for j in range(8):
		var t=j*TAU/8;draw_circle(crossroads+Vector2(cos(t)*18,sin(t)*10),4,Color("#aaa693"))
	draw_circle(crossroads,5,Color("#e4a44c"));draw_circle(crossroads-Vector2(0,3),3,Color("#f7d084"))
	for side in [-1,1]:
		draw_rect(Rect2(crossroads+Vector2(side*42-12,13),Vector2(25,7)),Color("#725037"))
	for n in sim.nodes:
		var p:Vector2=n.pos
		if not view_rect.has_point(p):continue
		if n.amount<=0:
			if n.kind=="wood":oval(p,8,4,Color("#866c49"))
			continue
		if n.kind=="food":
			oval(p,12,8,Color("#3d5b3b"));oval(p-Vector2(0,4),10,8,Color("#6c854b"))
			for j in range(5):draw_circle(p+Vector2(cos(j*1.9)*7,sin(j*1.9)*5-3),2.1,Color("#b95b4b"))
		elif n.kind=="stone":
			var r=13.0
			polygon([p+Vector2(-r,4),p+Vector2(-r*.5,-r*.5),p+Vector2(r*.3,-r),p+Vector2(r,3),p+Vector2(r*.6,9)],Color("#73796c"));line(p+Vector2(-r*.5,-r*.5),p+Vector2(r*.3,-r),Color("#a6a99a"),2)
		else:
			var r=18.0+float(n.id%4)*2
			oval(p+Vector2(8,8),r*1.1,r*.55,Color("#414b3b57"));line(p+Vector2(0,8),p-Vector2(0,r*.8),BROWN,7)
			var tc=Color("#536e45")
			if sim.season()=="Outono":tc=Color("#9a7841")
			if sim.season()=="Inverno":tc=Color("#758478")
			for q in range(5):
				var a=q*TAU/5.0;oval(p+Vector2(cos(a)*r*.36,sin(a)*r*.31-r*.35),r*.73,r*.63,tc.darkened(.13 if q%2==0 else 0))
			oval(p+Vector2(-r*.16,-r*.56),r*.59,r*.48,tc.lightened(.14))
		if order_mode=={"wood":"Lenhador","stone":"Pedreiro","food":"Coletor"}[n.kind]:
			draw_circle(p,17,Color("#ffdf7990"),false,2)
func draw_structure(b:Dictionary)->void:
	var p=world_pos(b.tile);var extent=Vector2(b.size)*CELL;var r=Rect2(p+Vector2(5,5),extent-Vector2(10,10));var center=r.get_center();var kind:String=b.kind
	if selected_building==b.id:draw_rect(Rect2(p+Vector2(1,1),extent-Vector2(2,2)),Color("#f1d38a"),false,3)
	if not b.built:
		draw_rect(r,Color("#75654a82"));draw_rect(r,Color("#debe87"),false,2)
		for x in range(0,int(r.size.x),17):line(r.position+Vector2(x,0),r.position+Vector2(x,r.size.y),Color("#bd9f6550"),1)
		for k in range(4):var pos=r.position+Vector2(12+k*17,14+k%2*16);draw_rect(Rect2(pos,Vector2(17,8)),Color("#97764c"));line(pos,pos+Vector2(15,0),Color("#ceb183"),2)
		draw_rect(Rect2(r.position+Vector2(8,r.size.y-15),Vector2(r.size.x-16,7)),Color("#2f352f"));draw_rect(Rect2(r.position+Vector2(8,r.size.y-15),Vector2((r.size.x-16)*b.progress/b.required,7)),Color("#dec284"));centered(center+Vector2(0,6),kind,17);return
	if kind=="Muralha":
		draw_rect(r,Color("#5c6057"));draw_rect(Rect2(r.position,Vector2(r.size.x,r.size.y*.72)),Color("#a7a79a"));for_bricks(r.position,r.size);return
	if kind=="Curral":
		draw_rect(r,Color("#8b9160"));draw_rect(r.grow(-6),Color("#9b9869"))
		for edge in [0,1]:
			var yy=r.position.y+edge*r.size.y
			line(Vector2(r.position.x,yy),Vector2(r.end.x,yy),Color("#563c29"),6)
			line(Vector2(r.position.x,yy-3),Vector2(r.end.x,yy-3),Color("#bc925c"),3)
			for x in range(0,int(r.size.x)+1,24):
				draw_rect(Rect2(r.position.x+x-3,yy-8,6,12),Color("#634733"))
			var xx=r.position.x+edge*r.size.x
			line(Vector2(xx,r.position.y),Vector2(xx,r.end.y),Color("#705339"),5)
			for y in range(0,int(r.size.y),22):draw_rect(Rect2(xx-3,r.position.y+y-4,6,10),Color("#9a754d"))
		draw_rect(Rect2(r.position+Vector2(9,10),Vector2(45,16)),Color("#5c452e"))
		draw_rect(Rect2(r.position+Vector2(12,12),Vector2(39,10)),Color("#d2bf75"))
		centered(r.get_center()+Vector2(0,r.size.y*.5+14),"Curral",13)
		return
	if kind=="Poço":
		oval(center,31,22,Color("#55564c"));oval(center-Vector2(0,5),26,17,Color("#c2baa0"));oval(center-Vector2(0,6),18,12,Color("#42666c"))
		line(center+Vector2(-24,0),center+Vector2(-24,-35),BROWN,5);line(center+Vector2(24,0),center+Vector2(24,-35),BROWN,5)
		polygon([center+Vector2(-34,-27),center+Vector2(0,-51),center+Vector2(34,-27)],Color("#795239"))
		return
	if kind in ["Lavoura","Horta"]:
		draw_rect(r,Color("#6c5a39"));draw_rect(r.grow(-5),Color("#8d7146"));
		var crop=Color("#b7b66b") if sim.season()!="Inverno" else Color("#85876e")
		if sim.season()=="Outono":crop=Color("#d2b467")
		for row in range(5):
			var y=r.position.y+12+row*(r.size.y-20)/5.0
			line(Vector2(r.position.x+8,y+6),Vector2(r.end.x-8,y+6),Color("#635033"),5)
			for x in range(12,int(r.size.x)-8,11):
				var s=r.position+Vector2(x,y-r.position.y)
				line(s+Vector2(0,5),s+Vector2(0,-5),crop.darkened(.16),2);line(s+Vector2(0,0),s+Vector2(-4,-3),crop,2);line(s,s+Vector2(4,-4),crop.lightened(.15),2)
				if (row+x)%3==0:draw_circle(s-Vector2(0,5),1.7,Color("#ddc687") if kind=="Lavoura" else Color("#8dbb69"))
		draw_rect(r,Color("#c5a374"),false,3);return
	if kind=="Pedreira":
		draw_rect(r,Color("#9b9279"));oval(center,r.size.x*.39,r.size.y*.36,Color("#696f65"))
		for i in range(9):var s=r.position+Vector2(15+(i*29)%int(r.size.x-20),20+(i*41)%int(r.size.y-32));polygon([s+Vector2(-10,6),s+Vector2(-5,-11),s+Vector2(6,-14),s+Vector2(14,7)],Color("#b3b2a1").darkened(i%3*.1))
		return
	# three-quarter view roof, masonry and exposed timber; interior toggles display furniture.
	var body=Rect2(r.position+Vector2(8,r.size.y*.23),r.size-Vector2(16,r.size.y*.24))
	var roof=Color("#77684f")
	if kind=="Solar":roof=Color("#665569")
	elif kind=="Igreja":roof=Color("#637a79")
	elif kind=="Quartel":roof=Color("#65594c")
	elif kind=="Ferraria":roof=Color("#554b43")
	elif kind=="Armazém":roof=Color("#907952")
	else:roof=Color("#89664f").lightened(float(b.id%3)*.055)
	oval(center+Vector2(7,r.size.y*.28),r.size.x*.5,r.size.y*.33,Color("#3f493951"))
	draw_rect(body.grow(2),INK);draw_rect(body,Color("#c9b98f"))
	if interiors:
		draw_rect(body.grow(-2),Color("#7b654a"))
		var floor=body.grow(-7);draw_rect(floor,Color("#ae916a"))
		for y in range(0,int(floor.size.y),9):
			line(floor.position+Vector2(0,y),floor.position+Vector2(floor.size.x,y),Color("#72583e82"),1)
			for x in range((y%18)*2,int(floor.size.x),27):line(floor.position+Vector2(x,y),floor.position+Vector2(x,minf(y+9,floor.size.y)),Color("#8b7151"),1)
		for j in range(2):
			var f=body.position+Vector2(10+j*body.size.x*.53,9)
			draw_rect(Rect2(f,Vector2(22,33)),Color("#654b37"));draw_rect(Rect2(f+Vector2(3,3),Vector2(16,10)),Color("#eee1c4"));draw_rect(Rect2(f+Vector2(3,15),Vector2(16,15)),Color("#788285"))
		draw_rect(Rect2(center-Vector2(15,3),Vector2(30,19)),Color("#6b4b34"));draw_circle(center+Vector2(-5,5),4,Color("#d7c790"))
		if kind=="Armazém":
			for j in range(8):
				var q=floor.position+Vector2(7+(j%4)*24,7+int(j/4.0)*27)
				var color=Color("#b18e59") if j<4 else Color("#959e91")
				draw_rect(Rect2(q,Vector2(18,18)),Color("#594633"));draw_rect(Rect2(q+Vector2(2,2),Vector2(14,14)),color)
				line(q+Vector2(2,2),q+Vector2(16,16),Color("#765a3e"),2)
		if kind=="Igreja":
			for j in range(3):
				draw_rect(Rect2(floor.position+Vector2(7,j*19+10),Vector2(floor.size.x*.34,8)),Color("#674631"))
				draw_rect(Rect2(floor.position+Vector2(floor.size.x*.60,j*19+10),Vector2(floor.size.x*.34,8)),Color("#674631"))
		draw_rect(body,Color("#624b36"),false,5)
		draw_rect(Rect2(body.get_center().x-8,body.end.y-4,16,7),Color("#b59b73"))
		
	else:
		var wall=Rect2(body.position+Vector2(0,body.size.y*.56),Vector2(body.size.x,body.size.y*.44))
		draw_rect(wall,Color("#c4b393"));for_bricks(wall.position,wall.size)
		for x in [10.0,body.size.x-10.0]:line(wall.position+Vector2(x,0),wall.position+Vector2(x,wall.size.y),BROWN,5)
		var door=Rect2(wall.get_center()-Vector2(9,wall.size.y*.19),Vector2(18,wall.size.y*.69));draw_rect(door,Color("#564530"));line(door.position+Vector2(3,0),door.position+Vector2(3,door.size.y),Color("#876744"),2)
		for w in [.23,.77]:
			var q=wall.position+Vector2(w*wall.size.x-6,7);draw_rect(Rect2(q,Vector2(12,15)),Color("#594f3e"));draw_rect(Rect2(q+Vector2(3,3),Vector2(6,8)),Color("#d3be83"));line(q+Vector2(6,0),q+Vector2(6,15),BROWN,1)
		var a=r.position+Vector2(0,r.size.y*.43);var z=r.position+Vector2(r.size.x,r.size.y*.43);var ridge=r.position+Vector2(r.size.x*.5,0);var low=r.position+Vector2(r.size.x*.5,r.size.y*.63)
		polygon([a,ridge,z,low],roof.darkened(.28));polygon([a,ridge,low],roof.lightened(.13));polygon([ridge,z,low],roof)
		for i in range(1,9):
			var v=i/9.0;line(ridge.lerp(a,v),ridge.lerp(low,v),roof.darkened(.10),1.3);line(ridge.lerp(low,v),ridge.lerp(z,v),roof.darkened(.18),1.3)
		for j in range(1,10):
			var frac=j/10.0
			line(ridge.lerp(a,frac),ridge.lerp(z,frac),roof.lightened(.1),1.3)
		line(a,ridge,roof.lightened(.24),2);line(ridge,z,INK,2);line(a,low,INK,2);line(z,low,INK,2)
		if kind=="Igreja":
			var tower=r.position+Vector2(r.size.x*.38,r.size.y*.10);draw_rect(Rect2(tower,Vector2(r.size.x*.24,r.size.y*.60)),Color("#bfbfac"));polygon([tower-Vector2(5,0),tower+Vector2(r.size.x*.12,-24),tower+Vector2(r.size.x*.24+5,0)],Color("#50686c"));line(tower+Vector2(r.size.x*.12,-35),tower+Vector2(r.size.x*.12,-17),Color("#e5d3a1"),3);line(tower+Vector2(r.size.x*.12-7,-29),tower+Vector2(r.size.x*.12+7,-29),Color("#e5d3a1"),3)
		elif kind=="Solar" or kind=="Quartel":
			var flag=r.position+Vector2(r.size.x*.76,5);line(flag,flag-Vector2(0,23),BROWN,3);polygon([flag-Vector2(0,23),flag+Vector2(22,-19),flag+Vector2(0,-9)],Color("#a75b43"))
		elif kind=="Serraria":
			for i in range(5):var logp=r.position+Vector2(8+i*10,r.size.y+5);line(logp,logp+Vector2(19,-6),Color("#6b4d31"),7);draw_circle(logp,3,Color("#d5ae79"))
	if kind=="Armazém":
		var q=r.position+Vector2(8,r.size.y+10)
		for i in range(mini(6,int(sim.stock.wood/22))):
			line(q+Vector2(i*11,0),q+Vector2(i*11+6,-8),Color("#725035"),7)
			draw_circle(q+Vector2(i*11,0),3,Color("#d1b17d"))
		for i in range(mini(5,int(sim.stock.stone/25))):
			var rock=q+Vector2(82+i*8,0)
			polygon([rock+Vector2(-5,2),rock+Vector2(-2,-6),rock+Vector2(6,-5),rock+Vector2(8,3)],Color("#a8a697"))
	if selected_building==b.id or kind in ["Solar","Igreja","Quartel","Armazém","Ferraria","Mercado"]:
		var tx=kind;var width=font.get_string_size(tx,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		draw_rect(Rect2(center.x-width*.5-5,r.end.y-3,width+10,20),Color("#25352bd5"));centered(Vector2(center.x,r.end.y+12),tx,15)
func for_bricks(pos:Vector2,sz:Vector2)->void:
	for y in range(7,int(sz.y),10):
		line(pos+Vector2(0,y),pos+Vector2(sz.x,y),Color("#827a6770"),1)
		for x in range(12+(y%2)*7,int(sz.x),22):line(pos+Vector2(x,y),pos+Vector2(x,minf(y+10,sz.y)),Color("#827a6770"),1)
func draw_person(p:Dictionary,at:Vector2)->void:
	var scale_person=0.83 if p.age<18 else 1.35
	var c:Color={"Governante":Color("#853f44"),"Consorte":Color("#795f83"),"Criança":Color("#b29258"),"Agricultor":Color("#b6a474"),"Lenhador":Color("#805c43"),"Pedreiro":Color("#8c9489"),"Construtor":Color("#b57647"),"Artesão":Color("#627f80"),"Soldado":Color("#506572"),"Servo":Color("#aa936c"),"Clérigo":Color("#524f50")}.get(p.role,Color("#a78b65"))
	var skin:Color=[Color("#e0b78d"),Color("#bf8d66"),Color("#a77350"),Color("#e5c8a5")][p.skin]
	var hair:Color=[Color("#564334"),Color("#a17b45"),Color("#3a3431"),Color("#af805d"),Color("#91867b")][p.hair]
	oval(at+Vector2(2,2),11*scale_person,4*scale_person,Color("#29372f88"))
	if p.id==selected_person:oval(at,15,8,Color("#f5d78b"));oval(at,12,6,Color("#657a4c"))
	var origin_p=at-Vector2(0,11*scale_person)
	var foot=sin(phase*TAU*14+p.id)*2 if running and at.distance_to(p.goal)>1 else 0.0
	line(origin_p+Vector2(-3,5),origin_p+Vector2(-4,11+foot)*scale_person,Color("#403a30"),4);line(origin_p+Vector2(3,5),origin_p+Vector2(4,11-foot)*scale_person,Color("#403a30"),4)
	polygon([origin_p+Vector2(-7,-5)*scale_person,origin_p+Vector2(7,-5)*scale_person,origin_p+Vector2(9,7)*scale_person,origin_p+Vector2(-9,7)*scale_person],INK)
	polygon([origin_p+Vector2(-6,-4)*scale_person,origin_p+Vector2(6,-4)*scale_person,origin_p+Vector2(7,6)*scale_person,origin_p+Vector2(-7,6)*scale_person],c)
	line(origin_p+Vector2(-4,3)*scale_person,origin_p+Vector2(5,3)*scale_person,Color("#514431"),2)
	line(origin_p+Vector2(-7,-2)*scale_person,origin_p+Vector2(-9,5)*scale_person,c.darkened(.18),4);line(origin_p+Vector2(7,-2)*scale_person,origin_p+Vector2(9,5)*scale_person,c.lightened(.1),4)
	draw_circle(origin_p+Vector2(0,-10)*scale_person,6.6*scale_person,INK);draw_circle(origin_p+Vector2(0,-10)*scale_person,5.8*scale_person,skin);oval(origin_p+Vector2(-1,-13)*scale_person,5.8*scale_person,3.4*scale_person,hair)
	draw_circle(origin_p+Vector2(-2,-9)*scale_person,0.85,INK);draw_circle(origin_p+Vector2(2,-9)*scale_person,0.85,INK)
	if p.role=="Lenhador":line(origin_p+Vector2(9,-5),origin_p+Vector2(15,7),BROWN,3);draw_rect(Rect2(origin_p+Vector2(6,-8),Vector2(9,5)),Color("#a7b1aa"))
	if p.role=="Soldado":oval(origin_p+Vector2(0,-13),6.8,3.8,Color("#a4aca7"));line(origin_p+Vector2(10,-13),origin_p+Vector2(10,11),Color("#55412e"),2);polygon([origin_p+Vector2(10,-17),origin_p+Vector2(13,-9),origin_p+Vector2(7,-9)],Color("#d1d5c5"))
	elif p.role=="Governante":polygon([origin_p+Vector2(-6,-14),origin_p+Vector2(-7,-20),origin_p+Vector2(-2,-17),origin_p+Vector2(0,-21),origin_p+Vector2(3,-17),origin_p+Vector2(7,-20),origin_p+Vector2(6,-14)],Color("#efcc75"))
	elif p.role=="Agricultor":line(origin_p+Vector2(-7,-12),origin_p+Vector2(7,-12),Color("#d4b67b"),3);oval(origin_p+Vector2(0,-15),5,3,Color("#bfa36f"))
	if p.sex=="F" and p.role!="Soldado":oval(origin_p+Vector2(0,-13)*scale_person,6.0*scale_person,3.5*scale_person,hair);line(origin_p+Vector2(5,-12),origin_p+Vector2(6,-5),hair,4)
	if p.state in ["Cortando madeira","Extraindo pedra","Cultivando","Construindo","Colhendo frutos"]:
		var spark=sin(phase*75+p.id)*3
		line(at+Vector2(11,-12),at+Vector2(17,-18+spark),Color("#eee0a4"),1.4)
	if p.cargo>0:
		var cc=Color("#b38a58") if p.cargo_kind=="wood" else (Color("#a6ada0") if p.cargo_kind=="stone" else Color("#ccb66c"))
		draw_rect(Rect2(at+Vector2(7,-17),Vector2(13,11)),INK);draw_rect(Rect2(at+Vector2(8,-16),Vector2(11,9)),cc)
	if p.id==selected_person or p.id==sim.ruler or (show_names and map_scale()>.95):
		var first:String=p.name.get_slice(" ",0);var w=font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		draw_rect(Rect2(at.x-w*.5-5,at.y-46,w+10,18),Color("#26342dcd"));centered(at-Vector2(0,32),first,14,Color("#f3da9a") if p.id==selected_person else PAPER)
func draw_region()->void:
	var base=Color("#9eae88");draw_rect(Rect2(Vector2.ZERO,size),base)
	var coastline=PackedVector2Array([Vector2(0,0),Vector2(size.x*.18,0),Vector2(size.x*.1,size.y*.3),Vector2(size.x*.18,size.y*.48),Vector2(size.x*.10,size.y*.64),Vector2(size.x*.2,size.y),Vector2(0,size.y)])
	draw_colored_polygon(coastline,Color("#52777d"));
	var land_polys=[[[.54,.06],[.96,.04],[.97,.47],[.69,.49],[.58,.35]],[[.18,.06],[.52,.05],[.59,.35],[.39,.46],[.14,.38]],[[.68,.52],[.97,.47],[.98,.95],[.48,.94],[.48,.68]],[[.14,.45],[.39,.48],[.46,.72],[.37,.95],[.2,.95]],[[.4,.39],[.58,.37],[.68,.5],[.48,.68],[.4,.53]]]
	for idx in range(land_polys.size()):
		var poly=[];for q in land_polys[idx]:poly.append(Vector2(q[0],q[1])*size)
		var col=Color(sim.realms[idx].color) if idx<4 else Color("#d6be77")
		polygon(poly,col.lightened(.12));var border=PackedVector2Array(poly);border.append(poly[0]);draw_polyline(border,col.darkened(.32),2.8,true)
	for i in range(110):
		var p=Vector2(float((i*129+57)%1000)/1000.0,float((i*191+71)%1000)/1000.0)*size
		if p.x>size.x*.20:oval(p,2+i%4,2,Color("#334a3924"))
	var cp=size*Vector2(.50,.51)
	for i in range(sim.realms.size()):
		var r=sim.realms[i];var q=r.pos*size
		line(cp,q,Color("#e2d1a1"),3.2)
		if selected_region==i:draw_circle(q,24,Color("#f4ddb0"))
		draw_circle(q,17,Color("#37463e"));draw_circle(q,13,Color(r.color));draw_rect(Rect2(q-Vector2(8,7),Vector2(16,14)),Color("#e8d9b3"));polygon([q-Vector2(12,7),q-Vector2(0,16),q+Vector2(12,-7)],Color("#594b3c"))
		centered(q+Vector2(0,37),r.name,22,Color("#25332b"),display_font);centered(q+Vector2(0,55),"%d habitantes · %s"%[r.pop,r.treaty],13,Color("#29372e"))
	draw_circle(cp,21,Color("#f3dc98"));draw_circle(cp,17,Color("#594e34"));draw_circle(cp,12,Color("#d6af57"));centered(cp+Vector2(0,37),"Seu domínio",21,Color("#25332b"),display_font);centered(cp+Vector2(0,55),"Vale de Auren · %d terras"%sim.expanse,13,Color("#29372e"))
	if sim.expanse>1:draw_circle(cp+Vector2(24,32),8,Color("#e3b96a"))
	if sim.expanse>2:draw_circle(cp+Vector2(-24,32),8,Color("#e3b96a"))
	draw_rect(Rect2(12,12,235,47),Color("#26372dee"));label_at(Vector2(22,34),"REINOS DO VALE",16,PAPER,display_font);label_at(Vector2(22,50),"Selecione um território para negociar",11)
	centered(Vector2(size.x*.065,size.y*.50),"MAR",15,Color("#e2d7b0"),display_font)


func draw_animal(a:Dictionary,at:Vector2):
	var kind:String=a.kind
	var z=1.0 if kind in ["Vaca","Cervo","Javali"] else (.62 if kind in ["Galinha","Lebre"] else .85)
	var dir=1.0 if a.goal.x>=a.pos.x else -1.0
	var body=Color("#d9c9a8")
	match kind:
		"Vaca":body=Color("#956d48")
		"Cervo":body=Color("#a7794d")
		"Javali":body=Color("#63564b")
		"Lebre":body=Color("#bcaa91")
		"Galinha":body=Color("#e7d7b4")
	oval(at+Vector2(2,6),18*z,7*z,Color("#24352466"))
	if a.id==selected_animal or (order_mode in ["Caçador","Pastor"] and not a.domestic and (order_mode=="Caçador" or S.ANIMAL_TYPES[kind].tame)):
		draw_circle(at,23*z,Color("#f5d48a"),false,2.5)
	var step=sin(phase*80+a.id)*2 if running else 0.0
	for x in [-9,8]:
		line(at+Vector2(x*z,3*z),at+Vector2(x*z,12*z+step),body.darkened(.38),3*z)
		line(at+Vector2((x+4)*z,3*z),at+Vector2((x+4)*z,11*z-step),body.darkened(.25),3*z)
	oval(at,17*z,10*z,INK);oval(at-Vector2(0,1),15.3*z,8.8*z,body)
	if kind=="Ovelha":
		for i in range(8):
			var x=-10+(i%4)*7;var y=-5+int(i/4.0)*7
			oval(at+Vector2(x,y)*z,6*z,4.8*z,body.lightened(.13 if i%2==0 else .02))
	if kind=="Vaca":
		oval(at-Vector2(7,1)*z,5*z,5*z,Color("#ddd1b5"));oval(at+Vector2(5,3)*z,4*z,3*z,Color("#4c3c30"))
	var head=at+Vector2(dir*15,-6)*z
	oval(head,7*z,6*z,body.darkened(.22));oval(head+Vector2(dir*4,1)*z,4*z,3*z,body.lightened(.09))
	draw_circle(head+Vector2(dir*2,-2)*z,1.2*z,INK)
	if kind=="Cervo":
		for i in [-1,1]:
			line(head,head+Vector2(i*6,-15)*z,Color("#d7bb82"),2*z)
			line(head+Vector2(i*4,-9)*z,head+Vector2(i*10,-13)*z,Color("#d7bb82"),1.5*z)
	elif kind=="Vaca":
		line(head-Vector2(3,2)*z,head-Vector2(7,9)*z,Color("#f0dfba"),2*z);line(head+Vector2(3,-2)*z,head+Vector2(7,-9)*z,Color("#f0dfba"),2*z)
	elif kind=="Lebre":
		oval(head-Vector2(2,8)*z,2.5*z,8*z,body);oval(head+Vector2(3,-8)*z,2.5*z,7*z,body)
	elif kind=="Galinha":
		draw_circle(head-Vector2(0,6)*z,3*z,Color("#a33d36"));polygon([head+Vector2(dir*5,-1)*z,head+Vector2(dir*10,1)*z,head+Vector2(dir*5,3)*z],Color("#e0a44e"))
	elif kind=="Javali":line(head+Vector2(dir*4,2)*z,head+Vector2(dir*7,-2)*z,Color("#e3d0aa"),2*z)
	if a.domestic:draw_circle(at+Vector2(-dir*6,-9)*z,2.5*z,Color("#cbbd78"))
	if a.id==selected_animal:centered(at-Vector2(0,24),kind+(" · dócil" if a.domestic else " · selvagem"),14)

func draw_minimap():
	mini_rect=Rect2(size.x-159,12,146,110)
	draw_rect(mini_rect.grow(2),Color("#252d25"));draw_texture_rect(ground,mini_rect,false)
	draw_rect(Rect2(mini_rect.position+Vector2(mini_rect.size.x*.936,0),Vector2(mini_rect.size.x*.064,mini_rect.size.y)),Color("#537981"))
	for b in sim.buildings:
		draw_rect(Rect2(mini_rect.position+Vector2(b.tile)*CELL/WORLD*mini_rect.size,Vector2(b.size)*CELL/WORLD*mini_rect.size),Color("#e3c69c"))
	for a in sim.animals:
		if a.alive:draw_circle(mini_rect.position+a.pos/WORLD*mini_rect.size,1.3,Color("#e9e2cf") if a.domestic else Color("#745b45"))
	var r=Rect2(mini_rect.position+world_at(Vector2.ZERO)/WORLD*mini_rect.size,size/map_scale()/WORLD*mini_rect.size).intersection(mini_rect)
	if r.has_area():draw_rect(r,Color("#fff0b4"),false,1.5)
	draw_rect(mini_rect,Color("#d4bd88"),false,1)
	if not sim.frontier.raid.is_empty():
		draw_circle(mini_rect.position+sim.raid_pos()/WORLD*mini_rect.size,4,Color("#ff533b"))

func draw_raid():
	var at=sim.raid_pos()
	draw_dashed_line(at,sim.depot(),Color("#fd795fbb"),3,11)
	for offset in [Vector2(-21,9),Vector2(21,9),Vector2(0,-6)]:
		var p=at+offset
		oval(p,13,5,Color("#261c2099"))
		oval(p-Vector2(0,11),9,13,Color("#9a322e"))
		draw_circle(p-Vector2(0,23),9,Color("#38292b"))
		draw_rect(Rect2(p-Vector2(6,25),Vector2(12,4)),Color("#ffc389"))
		line(p+Vector2(9,-10),p+Vector2(15,-32),Color("#f9ebd8"),3)
	draw_rect(Rect2(at-Vector2(85,64),Vector2(170,21)),Color("#602521"))
	centered(at-Vector2(0,48),sim.frontier.raid.title,14)
