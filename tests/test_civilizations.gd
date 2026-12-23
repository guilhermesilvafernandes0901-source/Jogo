extends SceneTree
const Sim=preload("res://scripts/world_sim.gd")
const Pol=preload("res://scripts/civilization_politics.gd")
const Mil=preload("res://scripts/civilization_military.gd")
var failures:=0

func check(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		push_error("FALHA CIVILIZAÇÕES: "+msg)

func flat(seed:int=42)->WorldSim:
	var w:=Sim.new()
	w.generate(seed);w.terrain.fill(1)
	return w

func inventory(w:WorldSim)->int:
	var total:=0
	for r in w.realms.values():
		for key in Mil.ITEMS:total+=int(r.arsenal[key])
	for p in w.people.values():
		if not p.alive:continue
		total+=int(p.gear.weapon!="Milícia")+int(p.gear.shield)+int(p.gear.armor)
	return total

func verify(w:WorldSim)->void:
	var seen:Dictionary={}
	for id in w.realms:
		var r:Dictionary=w.realms[id]
		check(r.population==r.people.size(),"população real")
		for resource in w.RESOURCES:check(r[resource]>=-.00001,"recurso não negativo: "+resource)
		for item in Mil.ITEMS:check(r.arsenal[item]>=0 and r.arsenal[item] is int,"estoque inteiro não negativo")
		if r.leader>0 and r.population>0:check(w.people.has(r.leader),"registro persistente do líder")
		for pid in r.people:
			check(not seen.has(pid) and w.people[pid].realm==id and w.people[pid].alive,"cidadão único e vivo")
			seen[pid]=true
			check(w.cities.has(w.people[pid].city) and w.cities[w.people[pid].city].people.has(pid),"residência real")
			check(w.people[pid].training>=0 and w.people[pid].training<=100,"treinamento limitado")
			if w.people[pid].army==0:check(w.people[pid].gear==Mil.empty_gear(),"equipamento não fica duplicado após desmobilização")
			else:check(w.armies.has(w.people[pid].army) and pid in w.armies[w.people[pid].army].soldiers,"soldado integra a força")
		for t in r.tiles:check(w.owners[t]==id,"limite territorial")
		for cid in r.cities:check(w.cities[cid].realm==id and w.owners[w.cities[cid].tile]==id,"soberania das cidades")
	for aid in w.armies:
		var a:Dictionary=w.armies[aid]
		check(w.realms.has(a.realm) and w.realms.has(a.enemy),"reinos de exército existem")
		for pid in a.soldiers:check(w.people[pid].alive and w.people[pid].realm==a.realm and w.people[pid].army==aid,"alistamento coerente")

func politics()->void:
	var w:=flat()
	var id:=w.create_realm(Vector2i(30,20),{"name":"República","government":"Democracia","population":24,"economy":"Capitalismo","ideology":"Liberalismo"})
	var r:Dictionary=w.realms[id];var old:int=r.leader
	var challenger:=0
	for pid in r.people:
		var p:Dictionary=w.people[pid];p.age=25*12;p.mood=20;p.loyalty=35;p.ideology="Comunismo";p.skill=1.0
		if pid!=old and challenger==0:challenger=pid
	w.people[old].ideology="Liberalismo";w.people[old].skill=.6
	w.people[challenger].skill=1.25;w.people[challenger].traits=["Ambicioso","Sociável"]
	w.month=48
	check(Pol.election(w,id),"eleição realizada")
	check(r.election.voters==24 and r.election.candidates.size()==3,"três candidatos e votos reais")
	var vote_count:=0
	for c in r.election.candidates:vote_count+=c.votes
	check(vote_count==24 and r.leader!=old,"cada eleitor vota uma vez e incumbente pode perder")
	check(r.economy=="Comunismo","plataforma econômica do eleito muda governo autônomo")
	r.factions={"Reformistas":{"members":r.people.duplicate(),"support":24}}
	for pid in r.people:w.people[pid].ideology="Liberalismo"
	Pol.reform(w,id)
	check(r.economy=="Capitalismo" and r.ideology=="Liberalismo","reforma tem consequência econômica")
	r.government="Monarquia"
	var king:int=r.leader
	var child:=w.spawn_person(id,r.cities[0],w.people[king].clan,22*12,king,0)
	w.kill_person(king,"Teste de sucessão")
	Pol.succession(w,id)
	check(r.leader==child,"adulto herda trono do progenitor")
	r.government="Ditadura";r.ideology="Autoritarismo"
	var military:=0
	for pid in r.people:
		if pid!=r.leader and w.people[pid].alive and military<3:
			w.people[pid].job="Soldado";w.people[pid].loyalty=30;military+=1
	check(Pol.coup(w,id) and r.government=="Governo militar","golpe usa militares opositores reais")
	w.recount(id);verify(w)

func economy()->void:
	var w:=flat(43)
	var a:=w.create_realm(Vector2i(30,20),{"name":"Capital","population":20,"economy":"Capitalismo"})
	var b:=w.create_realm(Vector2i(35,20),{"name":"Coletiva","population":20,"economy":"Comunismo"})
	var ra:Dictionary=w.realms[a];var rb:Dictionary=w.realms[b]
	for r in [ra,rb]:
		r.food=100.0;r.wood=40.0;r.iron=30.0;r.gold=100.0
		for pid in r.people:w.people[pid].age=25*12;w.people[pid].skill=1.0;w.people[pid].job="Comerciante";w.people[pid].wealth=10.0
	w.economy_cycle(a);w.economy_cycle(b)
	check(ra.domestic_trade>rb.domestic_trade,"economia de mercado tem coeficiente de comércio distinto")
	ra.avg_wealth=10;rb.avg_wealth=10
	for r in [ra,rb]:
		w.people[r.people[0]].wealth=30.0;w.people[r.people[1]].wealth=2.0
	w.people_cycle(a);w.people_cycle(b)
	check(w.people[rb.people[0]].wealth-w.people[rb.people[1]].wealth<w.people[ra.people[0]].wealth-w.people[ra.people[1]].wealth,"modelo coletivo redistribui mais")
	ra.food=150.0;rb.food=0.0
	var total_food:float=ra.food+rb.food;var total_gold:float=ra.gold+rb.gold
	w.trade_pair(ra,rb,w.relation(a,b),1.0)
	check(rb.food>0 and ra.food<150,"comércio transfere excedente real")
	check(is_equal_approx(total_food,ra.food+rb.food) and is_equal_approx(total_gold,ra.gold+rb.gold),"comércio conserva bens e dinheiro")
	var count:=inventory(w);var iron:float=ra.iron;var wood:float=ra.wood
	Mil.produce(w,ra,{"Ferreiro":2.0},1)
	check(inventory(w)>count and ra.iron<iron and ra.wood<wood,"ferraria produz equipamentos consumindo reservas")
	verify(w)

func military()->void:
	var w:=flat(44)
	var a:=w.create_realm(Vector2i(30,20),{"name":"A","population":32,"government":"Governo militar","stance":"Militarista","recruitment":"Obrigatório"})
	var b:=w.create_realm(Vector2i(33,20),{"name":"B","population":28,"government":"Democracia","recruitment":"Voluntário"})
	var ra:Dictionary=w.realms[a];var rb:Dictionary=w.realms[b]
	for pid in rb.people:
		w.people[pid].loyalty=5.0;w.people[pid].job="Agricultor";w.people[pid].age=25*12
	check(w.mobilize(b,a)==0,"sem voluntários não há recrutamento forçado")
	for key in Mil.ITEMS:ra.arsenal[key]=15
	var count:=inventory(w)
	check(w.declare_war(a,b,"Teste de guerra"),"guerra entre fronteiras")
	var aid:int=w.armies.keys()[0]
	check(w.armies[aid].realm==a and w.armies[aid].soldiers.size()>0,"recrutamento obrigatório")
	check(count==inventory(w),"equipar não duplica armas")
	var force:=w.army_strength(aid)
	for pid in w.armies[aid].soldiers:w.people[pid].training=95
	check(w.army_strength(aid)>force,"treinamento altera força")
	var gear_count:=inventory(w)
	w.set_relation(a,b,"Trégua","Teste de paz")
	check(w.armies.is_empty() and inventory(w)==gear_count,"trégua desmobiliza e devolve equipamento")
	w.cities[rb.cities[0]].buildings.Muralhas=1
	check(w.wall_strength(rb.capital,b)>1,"muralhas aumentam defesa")
	check(w.declare_war(a,b,"Teste de rendição"),"guerra reaberta pela decisão direta")
	var pids:Array=rb.people.duplicate()
	check(w.surrender(b,a,"Teste") and not w.realms.has(b),"rendição encerra soberania")
	for pid in pids:check(w.people[pid].realm==a and w.people[pid].alive,"rendição incorpora cidadãos")
	verify(w)

func observer_and_save()->void:
	var w:=flat(55)
	var a:=w.create_realm(Vector2i(30,20),{"name":"Antigo","population":12})
	var r:Dictionary=w.realms[a]
	check(w.add_colonists(a,4)==4 and r.population==16,"poder de povoar")
	var gold:float=r.gold
	check(w.grant_resources(a,"gold",50) and r.gold==gold+50,"doação de recurso")
	var pid:int=r.people[0]
	w.people[pid].health=12;w.people[pid].hunger=88
	check(w.bless_person(pid) and w.people[pid].health==100 and w.people[pid].hunger==0,"bênção individual")
	check(w.appoint_leader(a,pid) and r.leader==pid,"nomeação de governante")
	w.set_profile(a,{"name":"Novo","religion":"Fé das Estrelas","ideology":"Livre","economy":"Comunismo"})
	check(r.name=="Novo" and r.religion=="Fé das Estrelas" and r.economy=="Comunismo","edição e nomes personalizados")
	var tile:int=w.free_frontier(a)[0]
	check(w.grant_land(a,tile) and w.owners[tile]==a and not w.grant_land(a,tile),"terra livre adjacente, sem duplicação")
	w.controlled_id=a
	check(not w.grant_resources(a,"gold",500) and not w.bless_person(pid),"poderes são exclusivos do observador")
	w.controlled_id=0;w.recount(a)
	check(w.save_to("user://genesis_v5_test.dat")==OK,"salvar v3")
	var x:=Sim.new();check(x.load_from("user://genesis_v5_test.dat")==OK and x.realms==w.realms and x.people==w.people,"carregar sem perda")
	w.tick();x.tick();check(w.realms==x.realms and w.people==x.people,"continuação determinística")
	# Simulate a v0.4.1 save with old economy labels and without any new fields.
	var f:=FileAccess.open("user://genesis_v5_test.dat",FileAccess.READ)
	var legacy:Dictionary=f.get_var(false);f.close();legacy.version=2
	for old in legacy.realms.values():
		for key in ["iron","arsenal","forge_progress","last_forged","domestic_trade","avg_wealth","wealth_gap","support","recruitment","leader_since","leader_history","election"]:old.erase(key)
		old.economy="Planejada coletiva"
	for p in legacy.people.values():
		for key in ["gear","training","civil_job"]:p.erase(key)
	for c in legacy.cities.values():c.buildings.erase("Ferraria")
	f=FileAccess.open("user://genesis_legacy_test.dat",FileAccess.WRITE);f.store_var(legacy);f.close()
	check(x.load_from("user://genesis_legacy_test.dat")==OK,"salvamento antigo migra")
	check(x.realms[a].economy=="Comunismo" and x.realms[a].arsenal.size()==7 and x.cities[x.realms[a].cities[0]].buildings.has("Ferraria"),"dados novos inicializados sem apagar pessoas")
	x.tick();verify(x)

func autonomous()->void:
	var w:=Sim.new();w.generate(42);w.conflict_scenario()
	check(w.realms.size()==5 and w.live_count()==94,"cenário de cinco reinos, 94 habitantes")
	var categories:Dictionary={}
	for m in range(240):
		w.tick()
		if m%24==0:verify(w)
	verify(w)
	for e in w.chronicle:categories[e.category]=int(categories.get(e.category,0))+1
	print("Cenário, 20 anos: ",w.realms.size()," reinos; ",w.live_count()," habitantes; eventos ",categories)
	check(int(categories.get("Eleição",0))>0,"eleições autônomas")
	check(int(categories.get("Guerra",0))+int(categories.get("Guerra civil",0))>0,"conflito autônomo no cenário")
	check(int(categories.get("Batalha",0))>0,"conquistas autônomas")
	check(int(categories.get("Construção",0))>0,"construções autônomas")
	check(w.live_count()<=w.MAX_LIVE,"limite mundial")

func stress()->void:
	for seed in [7,91,125,502]:
		var w:=Sim.new();w.generate(seed);w.conflict_scenario()
		check(w.realms.size()==5,"cinco estados no cenário, seed "+str(seed))
		for m in range(300):
			w.tick()
			if m%60==0:verify(w)
		verify(w)
		check(w.live_count()<=w.MAX_LIVE,"limite de população em longo prazo")
		print("Stress, seed ",seed,": ",w.realms.size()," reinos, ",w.live_count()," pessoas após 25 anos")

func _initialize()->void:
	politics();economy();military();observer_and_save();autonomous();stress()
	print("Teste civilizações: ",failures," falhas")
	quit(0 if failures==0 else 1)
