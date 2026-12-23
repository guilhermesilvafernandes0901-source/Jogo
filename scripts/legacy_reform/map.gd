extends Control
signal person_clicked(id:int)
signal building_clicked(id:int)
signal region_clicked(index:int)
signal tile_clicked(tile:Vector2i)
const S=preload("res://scripts/legacy_reform/sim.gd")
const CELL=40.0
const WORLD=Vector2(1280,1000)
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
var zoom:=1.40
var pan:=Vector2.ZERO
var terrain_dots: Array=[]
var trees: Array=[]
var stones: Array=[]
var font:Font=ThemeDB.fallback_font
var display_font:Font=preload("res://assets/fonts/GenesisDisplay.ttf")

func _ready()->void:
	clip_contents=true;mouse_filter=Control.MOUSE_FILTER_STOP
	var random=RandomNumberGenerator.new();random.seed=67127
	for i in range(2400):
		var p=Vector2(random.randf_range(0,WORLD.x),random.randf_range(0,WORLD.y)); terrain_dots.append([p,random.randf_range(1,4),random.randf()])
	for i in range(225):
		var p=Vector2(random.randf_range(10,1100),random.randf_range(10,980))
		if p.x<130 or p.y<110 or p.y>850 or p.x>1000:trees.append([p,random.randf_range(13,28),random.randf()])
	for i in range(45):stones.append([Vector2(random.randf_range(930,1100),random.randf_range(660,940)),random.randf_range(5,15)])
	resized.connect(queue_redraw)
func fit_scale()->float:return minf(size.x/WORLD.x,size.y/WORLD.y)
func map_scale()->float:return fit_scale()*zoom
func origin()->Vector2:return (size-WORLD*map_scale())*.5+pan
func world_at(screen:Vector2)->Vector2:return (screen-origin())/map_scale()
func world_pos(tile:Vector2i)->Vector2:return Vector2(tile)*CELL
func reset_view():zoom=1.40;pan=Vector2.ZERO;queue_redraw()
func zoom_by(by:float,center:Vector2=Vector2(-1,-1)):
	if center.x<0:center=size*.5
	var anchor=world_at(center);zoom=clampf(zoom*by,0.95,3.0);pan=center-(size-WORLD*map_scale())*.5-anchor*map_scale();queue_redraw()
func person_pos(p:Dictionary)->Vector2:
	var home:Dictionary=sim.building(p.home);var work:Dictionary=sim.work_target(p)
	if home.is_empty():home=sim.buildings[0]
	if work.is_empty():work=home
	var offset=Vector2(float((p.id%4)-1.5)*27.0,float((int(p.id/4.0)%2)-.5)*15.0)
	var a=world_pos(home.tile)+Vector2(home.size)*CELL*Vector2(.5,.90)+Vector2(0,13)+offset
	var b=world_pos(work.tile)+Vector2(work.size)*CELL*Vector2(.5,.85)+Vector2(0,14)+offset*1.35
	if work.kind=="Lavoura":b=world_pos(work.tile)+Vector2(22+float(p.id%5)*29,24+float(int(p.id/5.0)%3)*30)
	if not work.built:b=world_pos(work.tile)+Vector2(work.size)*CELL*.5+offset
	if p.role=="Governante":b=world_pos(work.tile)+Vector2(work.size)*CELL*Vector2(.5,1.0)+Vector2(0,25)
	if p.role=="Soldado":b=world_pos(work.tile)+Vector2(work.size)*CELL*Vector2(.5,1.0)+Vector2(25+float(p.id%4)*17,32)
	var t=phase
	var travel=0.0
	if t<.24:travel=smoothstep(.06,.24,t)
	elif t<.76:travel=1.0
	else:travel=1.0-smoothstep(.76,.96,t)
	var result=a.lerp(b,travel)
	# caminhadas legíveis com diferença de horários e lateralidade por indivíduo
	if travel>.01 and travel<.99:result+=Vector2(0,sin(phase*38+p.id)*2.0)
	return result
func _process(delta:float)->void:
	if running and not regional:phase=fposmod(phase+delta*.075,1.0); queue_redraw()
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseMotion:
		if not regional:
			if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE):pan+=e.relative
			over_tile=Vector2i((world_at(e.position)/CELL).floor());queue_redraw()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP and not regional:zoom_by(1.17,e.position);accept_event()
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN and not regional:zoom_by(1.0/1.17,e.position);accept_event()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if regional:
				for i in range(sim.realms.size()):
					if e.position.distance_to(sim.realms[i].pos*size)<95:region_clicked.emit(i);return
				return
			var p=world_at(e.position)
			if placement!="":tile_clicked.emit(Vector2i((p/CELL).floor()));return
			var best:=23.0;var found:=-1
			for citizen in sim.living():
				var dist=p.distance_to(person_pos(citizen)-Vector2(0,10))
				if dist<best:best=dist;found=citizen.id
			if found!=-1:person_clicked.emit(found);return
			for b in sim.buildings:
				if Rect2(world_pos(b.tile),Vector2(b.size)*CELL).has_point(p):building_clicked.emit(b.id);return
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
	draw_set_transform(origin(),0,Vector2.ONE*map_scale())
	draw_land()
	for b in sim.buildings:draw_structure(b)
	var ordered=sim.living();ordered.sort_custom(func(a,b):return person_pos(a).y<person_pos(b).y)
	for p in ordered:draw_person(p,person_pos(p))
	if placement!="" and S.ITEMS.has(placement):
		var rect=Rect2(world_pos(over_tile),Vector2(S.ITEMS[placement].size)*CELL)
		var valid=not sim.blocked(over_tile,S.ITEMS[placement].size) and sim.can_afford(placement)
		draw_rect(rect,Color("#d8c98755") if valid else Color("#bd6a6355"));draw_rect(rect,Color("#f4daa2") if valid else Color("#f5a295"),false,3.0)
	draw_set_transform(Vector2.ZERO)
	var rect=Rect2(14,14,242,58);draw_rect(rect,Color("#182722e8"));draw_rect(rect,Color("#c4a97980"),false,1)
	label_at(Vector2(26,37),"VALE DE AUREN",17,PAPER,display_font);label_at(Vector2(27,57),"Domínio do seu governante · %s"%sim.season(),12,Color("#c2c7b0"))
	var maplabel="Roda: zoom  ·  Arraste com botão direito  ·  Clique em pessoas e edifícios"
	var w=font.get_string_size(maplabel,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	draw_rect(Rect2(10,size.y-29,w+20,21),Color("#1b2923ca"));label_at(Vector2(20,size.y-14),maplabel,11)
func draw_land()->void:
	var grass:Color={"Primavera":Color("#788b58"),"Verão":Color("#8a925a"),"Outono":Color("#9b8a58"),"Inverno":Color("#a5ad98")}[sim.season()]
	draw_rect(Rect2(Vector2.ZERO,WORLD),grass)
	# irregular meadows and field texture
	for i in range(12):
		var p=Vector2(80+(i*233)%1170,60+(i*157)%920);oval(p,90+i%4*27,42+i%3*18,grass.lightened(.035 if i%2==0 else -.036))
	for dot in terrain_dots:
		var p:Vector2=dot[0];var r:float=dot[1];var tone:float=dot[2]
		draw_circle(p,r,grass.lightened(.055 if tone>.52 else -.045))
		if tone>.93:line(p,p+Vector2(-2,-5),grass.darkened(.22),1)
	# river and bank curve
	var shore:Array=[];var water:Array=[]
	for y in range(-40,1041,40):
		var x=1150+sin(y*.008)*22+sin(y*.016)*13; shore.append(Vector2(x-18,y));water.append(Vector2(x,y))
	for y in range(1040,-41,-40):shore.append(Vector2(1330,y));water.append(Vector2(1330,y))
	polygon(shore,Color("#b5aa76"));polygon(water,Color("#486e73"))
	for y in range(0,1000,21):var x=1170+sin(y*.008)*22;line(Vector2(x,y),Vector2(x+45+int(y)%45,y+3),Color("#78989a"),2)
	# paths link farms, homes and square
	var crossroads=Vector2(640,565)
	for b in sim.buildings:
		if b.kind=="Muralha":continue
		var door=world_pos(b.tile)+Vector2(b.size)*CELL*Vector2(.5,1.0)
		var elbow=Vector2(door.x,565)
		for path_color in [Color("#8b7952"),Color("#b7a077")]:
			var width=19.0 if path_color.r<.6 else 12.0
			line(door,elbow,path_color,width);line(elbow,crossroads,path_color,width)
	oval(crossroads,100,42,Color("#bba87c"));oval(crossroads+Vector2(-4,-2),22,13,Color("#4a4c40"));oval(crossroads+Vector2(-4,-4),18,10,Color("#b4ac94"));oval(crossroads+Vector2(-4,-4),12,6,Color("#435c62"))
	for rock in stones:
		var p:Vector2=rock[0];var r:float=rock[1]
		polygon([p+Vector2(-r,4),p+Vector2(-r*.5,-r*.5),p+Vector2(r*.3,-r),p+Vector2(r,3),p+Vector2(r*.6,9)],Color("#73796c"));line(p+Vector2(-r*.5,-r*.5),p+Vector2(r*.3,-r),Color("#a6a99a"),2)
	for t in trees:
		var p:Vector2=t[0];var r:float=t[1];var shade:float=t[2]
		if sim.blocked(Vector2i((p/CELL).floor()),Vector2i(1,1)) and p.x>40 and p.x<1110 and p.y>40 and p.y<960:continue
		oval(p+Vector2(8,8),r*1.1,r*.55,Color("#414b3b57"));line(p+Vector2(0,8),p-Vector2(0,r*.8),BROWN,7)
		var tc=Color("#536e45").lightened((shade-.5)*.23)
		if sim.season()=="Outono":tc=Color("#9a7841").lightened((shade-.5)*.25)
		if sim.season()=="Inverno":tc=Color("#758478")
		for q in range(5):
			var a=q*TAU/5.0;oval(p+Vector2(cos(a)*r*.36,sin(a)*r*.31-r*.35),r*.73,r*.63,tc.darkened(.13 if q%2==0 else 0))
		oval(p+Vector2(-r*.16,-r*.56),r*.59,r*.48,tc.lightened(.14));oval(p+Vector2(-r*.25,-r*.7),r*.29,r*.23,tc.lightened(.2))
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
	if kind=="Lavoura":
		draw_rect(r,Color("#6c5a39"));draw_rect(r.grow(-5),Color("#8d7146"));
		var crop=Color("#b7b66b") if sim.season()!="Inverno" else Color("#85876e")
		if sim.season()=="Outono":crop=Color("#d2b467")
		for row in range(5):
			var y=r.position.y+12+row*(r.size.y-20)/5.0
			line(Vector2(r.position.x+8,y+6),Vector2(r.end.x-8,y+6),Color("#635033"),5)
			for x in range(12,int(r.size.x)-8,11):
				var s=r.position+Vector2(x,y-r.position.y)
				line(s+Vector2(0,5),s+Vector2(0,-5),crop.darkened(.16),2);line(s+Vector2(0,0),s+Vector2(-4,-3),crop,2);line(s,s+Vector2(4,-4),crop.lightened(.15),2)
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
		draw_rect(body.grow(-6),Color("#ad9874"));for_bricks(body.position+Vector2(6,6),body.size-Vector2(12,12))
		for j in range(2):
			var f=body.position+Vector2(10+j*body.size.x*.53,9)
			draw_rect(Rect2(f,Vector2(22,33)),Color("#654b37"));draw_rect(Rect2(f+Vector2(3,3),Vector2(16,10)),Color("#eee1c4"));draw_rect(Rect2(f+Vector2(3,15),Vector2(16,15)),Color("#788285"))
		draw_rect(Rect2(center-Vector2(15,3),Vector2(30,19)),Color("#6b4b34"));draw_circle(center+Vector2(-5,5),4,Color("#d7c790"))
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
		line(a,ridge,roof.lightened(.24),2);line(ridge,z,INK,2);line(a,low,INK,2);line(z,low,INK,2)
		if kind=="Igreja":
			var tower=r.position+Vector2(r.size.x*.38,r.size.y*.10);draw_rect(Rect2(tower,Vector2(r.size.x*.24,r.size.y*.60)),Color("#bfbfac"));polygon([tower-Vector2(5,0),tower+Vector2(r.size.x*.12,-24),tower+Vector2(r.size.x*.24+5,0)],Color("#50686c"));line(tower+Vector2(r.size.x*.12,-35),tower+Vector2(r.size.x*.12,-17),Color("#e5d3a1"),3);line(tower+Vector2(r.size.x*.12-7,-29),tower+Vector2(r.size.x*.12+7,-29),Color("#e5d3a1"),3)
		elif kind=="Solar" or kind=="Quartel":
			var flag=r.position+Vector2(r.size.x*.76,5);line(flag,flag-Vector2(0,23),BROWN,3);polygon([flag-Vector2(0,23),flag+Vector2(22,-19),flag+Vector2(0,-9)],Color("#a75b43"))
		elif kind=="Serraria":
			for i in range(5):var logp=r.position+Vector2(8+i*10,r.size.y+5);line(logp,logp+Vector2(19,-6),Color("#6b4d31"),7);draw_circle(logp,3,Color("#d5ae79"))
	if selected_building==b.id or kind in ["Solar","Igreja","Quartel","Armazém","Ferraria","Mercado"]:
		var tx=kind;var width=font.get_string_size(tx,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		draw_rect(Rect2(center.x-width*.5-5,r.end.y-3,width+10,20),Color("#25352bd5"));centered(Vector2(center.x,r.end.y+12),tx,15)
func for_bricks(pos:Vector2,sz:Vector2)->void:
	for y in range(7,int(sz.y),10):
		line(pos+Vector2(0,y),pos+Vector2(sz.x,y),Color("#827a6770"),1)
		for x in range(12+(y%2)*7,int(sz.x),22):line(pos+Vector2(x,y),pos+Vector2(x,minf(y+10,sz.y)),Color("#827a6770"),1)
func draw_person(p:Dictionary,at:Vector2)->void:
	var scale_person=0.8 if p.age<16 else 1.0
	var c:Color={"Governante":Color("#853f44"),"Consorte":Color("#795f83"),"Criança":Color("#b29258"),"Agricultor":Color("#b6a474"),"Lenhador":Color("#805c43"),"Pedreiro":Color("#8c9489"),"Construtor":Color("#b57647"),"Artesão":Color("#627f80"),"Soldado":Color("#506572"),"Servo":Color("#aa936c"),"Clérigo":Color("#524f50")}.get(p.role,Color("#a78b65"))
	var skin:Color=[Color("#e0b78d"),Color("#bf8d66"),Color("#a77350"),Color("#e5c8a5")][p.skin]
	var hair:Color=[Color("#564334"),Color("#a17b45"),Color("#3a3431"),Color("#af805d"),Color("#91867b")][p.hair]
	oval(at+Vector2(2,2),11*scale_person,4*scale_person,Color("#29372f88"))
	if p.id==selected_person:oval(at,15,8,Color("#f5d78b"));oval(at,12,6,Color("#657a4c"))
	var origin_p=at-Vector2(0,11*scale_person)
	var foot=sin(phase*TAU*14+p.id)*2 if running else 0.0
	line(origin_p+Vector2(-3,5),origin_p+Vector2(-4,11+foot)*scale_person,Color("#403a30"),4);line(origin_p+Vector2(3,5),origin_p+Vector2(4,11-foot)*scale_person,Color("#403a30"),4)
	polygon([origin_p+Vector2(-7,-5)*scale_person,origin_p+Vector2(7,-5)*scale_person,origin_p+Vector2(9,7)*scale_person,origin_p+Vector2(-9,7)*scale_person],INK)
	polygon([origin_p+Vector2(-6,-4)*scale_person,origin_p+Vector2(6,-4)*scale_person,origin_p+Vector2(7,6)*scale_person,origin_p+Vector2(-7,6)*scale_person],c)
	line(origin_p+Vector2(-4,3)*scale_person,origin_p+Vector2(5,3)*scale_person,Color("#514431"),2)
	line(origin_p+Vector2(-7,-2)*scale_person,origin_p+Vector2(-9,5)*scale_person,c.darkened(.18),4);line(origin_p+Vector2(7,-2)*scale_person,origin_p+Vector2(9,5)*scale_person,c.lightened(.1),4)
	draw_circle(origin_p+Vector2(0,-10)*scale_person,6.6*scale_person,INK);draw_circle(origin_p+Vector2(0,-10)*scale_person,5.8*scale_person,skin);oval(origin_p+Vector2(-1,-13)*scale_person,5.8*scale_person,3.4*scale_person,hair)
	if p.role=="Soldado":oval(origin_p+Vector2(0,-13),6.8,3.8,Color("#a4aca7"));line(origin_p+Vector2(10,-13),origin_p+Vector2(10,11),Color("#55412e"),2);polygon([origin_p+Vector2(10,-17),origin_p+Vector2(13,-9),origin_p+Vector2(7,-9)],Color("#d1d5c5"))
	elif p.role=="Governante":polygon([origin_p+Vector2(-6,-14),origin_p+Vector2(-7,-20),origin_p+Vector2(-2,-17),origin_p+Vector2(0,-21),origin_p+Vector2(3,-17),origin_p+Vector2(7,-20),origin_p+Vector2(6,-14)],Color("#efcc75"))
	elif p.role=="Agricultor":line(origin_p+Vector2(-7,-12),origin_p+Vector2(7,-12),Color("#d4b67b"),3);oval(origin_p+Vector2(0,-15),5,3,Color("#bfa36f"))
	if p.id==selected_person or p.id==sim.ruler:
		var first:String=p.name.get_slice(" ",0);var w=font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		draw_rect(Rect2(at.x-w*.5-5,at.y-47,w+10,19),Color("#26342def"));centered(at-Vector2(0,33),first,14,Color("#f3da9a"))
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
