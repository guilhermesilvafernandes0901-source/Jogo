extends SceneTree
const Art=preload("res://scripts/world_art.gd")
var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error("FALHA POVOADO: "+msg)
		failures+=1

func verify(w:WorldSim)->void:
	var plan:=w.get_settlements()
	var seen:Dictionary={}
	var homes:=0
	var farms:=0
	for key in plan.sites:
		var site:Dictionary=plan.sites[key]
		var c:Dictionary=w.cities[site.cid]
		check(w.habitable(site.tile) and w.owners[site.tile]==c.realm,"soberania do local "+key)
		check(not seen.has(key),"cada construção é única")
		seen[key]=true
		if site.kind=="Moradias":homes+=1
		if site.kind=="Campos":farms+=1
	for cid in plan.by_city:
		var c:Dictionary=w.cities[cid]
		var p:Dictionary=plan.by_city[cid]
		for kind in SettlementLayout.ORDER:
			check(p.kinds.get(kind,[]).size()<=c.buildings[kind],"locais não inventam construções "+kind)
	for pid in w.people:
		var p:Dictionary=w.people[pid]
		if not p.alive:continue
		check(plan.assignments.has(pid),"pessoa tem moradia e trabalho")
		if not plan.assignments.has(pid):continue
		var a:Dictionary=plan.assignments[pid]
		check(w.owners[a.home_tile]==p.realm and w.owners[a.work_tile]==p.realm,"moradia e trabalho no reino")
		check(a.home_local.x>0 and a.home_local.x<1 and a.work_local.y>0 and a.work_local.y<1,"posições granulares")
		check(a.route.size()>=2 and a.distance>=0,"rota real")
		for point in a.route:
			var tile:=Vector2i(Vector2(point).floor())
			check(w.valid(tile) and w.habitable(w.index(tile)),"rota não atravessa mar")
	print("Locais: ",plan.sites.size()," · casas ",homes," · lavouras ",farms," · regiões ocupadas ",plan.used_tiles.size())

func preview(w:WorldSim,cid:int)->void:
	# Documentation illustration, using real generated plots and character assets (not a UI screenshot).
	var plan:=w.get_settlements()
	var center:=w.pos(w.cities[cid].tile)
	var min_tile:=Vector2i(clampi(center.x-3,0,w.WIDTH-7),clampi(center.y-2,0,w.HEIGHT-5))
	var tiles:=Vector2i(7,5)
	var terrain:=Art.terrain_image(w.terrain,w.WIDTH,w.HEIGHT,w.seed_value)
	var img:=terrain.get_region(Rect2i(min_tile*Art.TILE,tiles*Art.TILE))
	var px:=112
	img.resize(tiles.x*px,tiles.y*px,Image.INTERPOLATE_NEAREST)
	for site in plan.sites.values():
		var at:Vector2=(Vector2(w.pos(site.tile)-min_tile)+Vector2(site.point))*px
		if at.x<0 or at.y<0 or at.x>=img.get_width() or at.y>=img.get_height():continue
		var radius:=roundi(site.size*px*.59)
		Art.oval(img,roundi(at.x),roundi(at.y),radius,roundi(radius*.85),Color("#91a66a"))
	for road in plan.roads:
		var a:Vector2i=(w.pos(road[0])-min_tile)*px+Vector2i(px/2,px/2)
		var b:Vector2i=(w.pos(road[1])-min_tile)*px+Vector2i(px/2,px/2)
		Art.box(img,mini(a.x,b.x)-3,mini(a.y,b.y)-3,absi(a.x-b.x)+6,absi(a.y-b.y)+6,Color("#b39a6a"))
	for site in plan.sites.values():
		var c:Dictionary=w.cities[site.cid]
		var at:Vector2=(Vector2(w.pos(site.tile)-min_tile)+Vector2(site.point))*px
		if at.x<0 or at.y<0 or at.x>=img.get_width() or at.y>=img.get_height():continue
		var sprite:=Art.building(site.kind,Color(w.realms[c.realm].color),1)
		var size:=roundi(site.size*px)
		sprite.resize(size,size,Image.INTERPOLATE_NEAREST)
		img.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(at-Vector2.ONE*size*.5))
	var visible:=0
	for pid in w.people:
		var p:Dictionary=w.people[pid]
		if not p.alive or p.army>0 or not plan.assignments.has(pid):continue
		var a:Dictionary=plan.assignments[pid]
		var at:Vector2=(Vector2(w.pos(a.work_tile)-min_tile)+Vector2(a.work_local))*px
		if at.x<0 or at.y<0 or at.x>=img.get_width() or at.y>=img.get_height():continue
		var sprite:=Art.person(Color(w.realms[p.realm].color),p.job,3,pid%4,p.age<15*12)
		sprite.resize(22,22,Image.INTERPOLATE_NEAREST)
		img.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(at-Vector2(11,19)))
		visible+=1
	img.save_png("user://genesis_village_preview.png")
	print("Prévia: ",visible," cidadãos em locais reais de trabalho")

func _initialize()->void:
	var w:=WorldSim.new();w.generate(42);w.demo()
	check(w.live_count()==60,"sessenta moradores iniciais em quatro povoados")
	verify(w)
	var plan:=w.get_settlements()
	var farmer_tiles:Dictionary={}
	for id in w.realms:
		var r:Dictionary=w.realms[id]
		var homes:Dictionary={}
		for pid in r.people:
			var a:Dictionary=plan.assignments[pid]
			homes[a.home_tile]=true
			if w.people[pid].job=="Agricultor":
				check(a.kind=="Campos","agricultor em lavoura real")
				farmer_tiles[a.work_tile]=true
		check(homes.size()>=1,"residentes alocados em moradias")
	check(farmer_tiles.size()>=4,"lavouras distribuídas, não em um quadrado único")
	if "--preview" in OS.get_cmdline_user_args():preview(w,w.realms[1].cities[0])
	for n in range(120):w.tick()
	verify(w)
	check(w.live_count()<160,"crescimento demográfico moderado em dez anos")
	var clone:=WorldSim.new()
	w.save_to("user://genesis_layout_test.dat")
	check(clone.load_from("user://genesis_layout_test.dat")==OK,"salvamento compatível")
	check(clone.get_settlements()==w.get_settlements(),"layout determinístico após carregar")
	# Existing houses and fields cannot jump to a new tile just because a kingdom expands.
	var stable:=WorldSim.new();stable.generate(18);stable.terrain.fill(1)
	var sid:=stable.create_realm(Vector2i(20,20),{"name":"Estável","population":14})
	var scid:int=stable.realms[sid].cities[0]
	var original:Dictionary=stable.get_settlements().sites.duplicate(true)
	stable.claim(sid,stable.index(Vector2i(20,18)))
	stable.cities[scid].buildings["Campos"]+=1
	var expanded:=stable.get_settlements()
	for key in original:
		check(expanded.sites.has(key) and expanded.sites[key].tile==original[key].tile,"construção permanece no lugar: "+key)
	# A legacy realm with 564 inhabitants retains them and spreads assignments into many real plots.
	var legacy:=WorldSim.new();legacy.generate(91);legacy.terrain.fill(1)
	var rid:=legacy.create_realm(Vector2i(30,22),{"name":"Legado","population":60})
	var cid:int=legacy.realms[rid].cities[0]
	for y in range(16,30):
		for x in range(23,39):
			var tile:=legacy.index(Vector2i(x,y))
			if legacy.owners[tile]==0:legacy.claim(rid,tile)
	var c:Dictionary=legacy.cities[cid]
	var clan:int=legacy.people[legacy.realms[rid].people[0]].clan
	while legacy.realms[rid].people.size()<564:legacy.spawn_person(rid,cid,clan,24*12,0,0)
	c.buildings["Moradias"]=141;c.buildings["Campos"]=70;c.buildings["Serraria"]=7;c.buildings["Mina"]=6;c.buildings["Mercado"]=8;c.buildings["Oficina"]=12
	legacy.recount(rid)
	var lp:=legacy.get_settlements()
	var work_regions:Dictionary={}
	for id in legacy.realms[rid].people:work_regions[lp.assignments[id].work_tile]=true
	check(legacy.live_count()==564 and work_regions.size()>30,"salvamento populoso mantém cidadãos e distribui locais")
	print("Legado: 564 moradores · ",lp.used_tiles.size()," regiões de construção · ",work_regions.size()," regiões de trabalho")
	print("Teste povoados: ",failures," falhas")
	quit(0 if failures==0 else 1)
