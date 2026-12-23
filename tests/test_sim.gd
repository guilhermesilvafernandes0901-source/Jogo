extends SceneTree
const Sim=preload("res://scripts/world_sim.gd")
var failures:=0
func check(condition:bool,msg:String)->void:
	if not condition:push_error("FALHA: "+msg);failures+=1
func verify(w:WorldSim)->void:
	var represented:Dictionary={}
	for id in w.realms:
		var r:Dictionary=w.realms[id]
		check(r.population==r.people.size(),"population equals living person count")
		check(r.food>=0 and r.gold>=0 and r.stability>=0 and r.stability<=100,"nonnegative resources and valid stability")
		for t in r.tiles:check(w.owners[t]==id,"territory owner")
		for cid in r.cities:check(w.cities[cid].realm==id and w.owners[w.cities[cid].tile]==id,"city sovereignty")
		for pid in r.people:
			check(not represented.has(pid),"citizen duplicated")
			represented[pid]=true
			var p:Dictionary=w.people[pid]
			check(p.alive and p.realm==id and w.cities.has(p.city) and w.cities[p.city].people.has(pid),"citizen belongs to realm and city")
			check(w.clans[p.clan].members.has(pid),"clan membership")
			if p.spouse!=0:check(w.people[p.spouse].spouse==pid and w.people[p.spouse].alive,"spouse reciprocity")
			check(p.hunger>=0 and p.hunger<=100 and p.mood>=0 and p.mood<=100,"bounded needs")
	for cid in w.cities:
		var c:Dictionary=w.cities[cid]
		for pid in c.people:check(w.people[pid].city==cid and w.people[pid].realm==c.realm,"city roster")
	for aid in w.armies:
		var a:Dictionary=w.armies[aid]
		check(w.realms.has(a.realm) and w.realms.has(a.enemy),"army owners")
		for pid in a.soldiers:check(w.people[pid].alive and w.people[pid].army==aid and w.people[pid].realm==a.realm,"army personnel consistent")
	for i in range(w.owners.size()):
		var id:int=w.owners[i]
		if id!=0:check(w.realms.has(id) and w.realms[id].tiles.has(i),"owned tile represented")
	for pid in w.people:
		if w.people[pid].alive:check(represented.has(pid),"all living people represented")
func _initialize()->void:
	var w=Sim.new()
	w.generate(42);w.demo()
	check(w.realms.size()==4,"four demonstration kingdoms")
	var initial:int=w.live_count()
	var initial_tiles:=0
	for r in w.realms.values():initial_tiles+=r.tiles.size()
	for m in range(120):w.tick()
	verify(w)
	var tiles:=0;var births:=0;var marriages:=0;var built:=0;var dip:=0
	for r in w.realms.values():tiles+=r.tiles.size()
	for p in w.people.values():
		if p.parents[0]!=0:births+=1
		if p.spouse!=0:marriages+=1
	for e in w.chronicle:
		if e.category=="Construção":built+=1
		if e.category in ["Diplomacia","Comércio"]:dip+=1
	print("10 anos: população ",initial," -> ",w.live_count(),", territórios ",initial_tiles," -> ",tiles,", nascimentos ",births,", casados ",marriages,", obras ",built,", diplomacia ",dip)
	check(tiles>initial_tiles,"expansion")
	check(births>0 and marriages>0,"family dynamics")
	check(built>0,"construction")
	check(dip>0,"diplomacy")
	var id:int=w.realms.keys()[0]
	w.controlled_id=id
	w.set_policy(id,"Alimentos",.15)
	check(w.realms[id].policy=="Alimentos","governance policy")
	w.set_profile(id,{"economy":"Planejada coletiva","religion":"Islamismo","religious_policy":"Culto obrigatório"})
	check(w.realms[id].religion=="Islamismo","profile updated")
	# Verify religion and ideology are individual, not overwritten by official profile.
	var different:=false
	for pid in w.realms[id].people:
		if w.people[pid].faith!="Islamismo":different=true
	check(different,"official religion does not overwrite citizen religion")
	w.controlled_id=0
	var revolution:=w.start_revolt(id,"Teste controlado de divisão")
	check(revolution>0 and w.realms.has(revolution),"civil war created")
	if revolution>0:
		check(w.relation(id,revolution).status=="Guerra","civil war declared")
		check(not w.armies.is_empty(),"mobilization")
		verify(w)
		for i in range(24):w.tick()
		verify(w)
		var battle:=false
		for e in w.chronicle:
			if e.category=="Batalha":battle=true
		check(battle,"war resolved in a battle")
	check(w.save_to("user://genesis_test_v2.dat")==OK,"save")
	var clone=Sim.new()
	check(clone.load_from("user://genesis_test_v2.dat")==OK,"load")
	check(clone.month==w.month and clone.realms==w.realms and clone.people==w.people and clone.owners==w.owners and clone.cities==w.cities and clone.armies==w.armies,"world roundtrip")
	clone.tick();w.tick()
	check(clone.realms==w.realms and clone.people==w.people and clone.owners==w.owners,"deterministic continuation")
	verify(clone)
	# Isolated adjacent realms: test trade, alliance, war and final annexation.
	var x=Sim.new();x.generate(91)
	var spot:Vector2i=Vector2i(36,23)
	# Controlled flat map removes geographic uncertainty from this test.
	x.terrain.fill(1)
	var a:=x.create_realm(spot,{"name":"A","population":70,"stance":"Expansionista","government":"Governo militar"})
	var b:=x.create_realm(spot+Vector2i(3,0),{"name":"B","population":12})
	check(x.set_relation(a,b,"Comércio","Teste de comércio"),"trade treaty")
	check(x.set_relation(a,b,"Aliança","Teste de aliança"),"alliance")
	check(x.declare_war(a,b,"Teste de conquista"),"war declared across touching borders")
	var old_people:Array=x.realms[b].people.duplicate()
	var old_city:int=x.realms[b].cities[0]
	var old_capital:int=x.realms[b].capital
	# Force a territorial victory through the same production path, preserving every roster.
	x.transfer_tile(old_capital,a,b)
	check(not x.realms.has(b) and x.cities[old_city].realm==a,"annexation")
	for pid in old_people:
		check(x.people[pid].realm==a and x.people[pid].origin==b,"conquered citizens preserve origin")
	verify(x)
	print("Resultado: ",failures," falhas")
	quit(0 if failures==0 else 1)
