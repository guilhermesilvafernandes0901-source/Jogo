class_name WorldSim
extends RefCounted
signal changed
const WIDTH := 72
const HEIGHT := 46
const COLORS := ["#5cbdc1","#ddae5c","#ce7789","#9dbb75","#a994df","#e29b6e","#7da8e7","#d2ce82","#c389b6","#e36c57"]
const REGIMES := ["Monarquia","República","Democracia","Ditadura","Teocracia","Governo militar"]
const ECONOMIES := ["Capitalismo","Comunismo","Economia mista","Feudalismo","Cooperativa"]
const IDEOLOGIES := ["Tradicionalismo","Liberalismo","Socialismo","Nacionalismo","Autoritarismo","Fascismo","Comunismo","Personalizada"]
const FAITHS := ["Cristianismo","Islamismo","Politeísmo","Nenhuma","Personalizada"]
const STANCES := ["Pacifista","Defensiva","Militarista","Expansionista"]
const R = preload("res://scripts/society_rules.gd")
const MAX_LIVE := 1200
const MAX_REALM := 240
const DEFAULT_FOUNDERS := 14
const MAX_FOUNDERS := 80
const POL=preload("res://scripts/civilization_politics.gd")
const MIL=preload("res://scripts/civilization_military.gd")
const LAYOUT=preload("res://scripts/settlement_layout.gd")
var rng := RandomNumberGenerator.new()
var seed_value := 42
var month := 0
var terrain: Array = []
var owners: Array = []
var realms: Dictionary = {}
var people: Dictionary = {}
var cities: Dictionary = {}
var clans: Dictionary = {}
var relations: Dictionary = {}
var armies: Dictionary = {}
var chronicle: Array = []
var next_id := 1
var next_person := 1
var next_city := 1
var next_clan := 1
var next_army := 1
var controlled_id := 0
var settlement_dirty:=true
var settlement_plan:Dictionary={}

func _init()->void:
	changed.connect(_invalidate_settlements)

func _invalidate_settlements()->void:
	settlement_dirty=true

func get_settlements()->Dictionary:
	if settlement_dirty:
		settlement_plan=LAYOUT.build(self)
		settlement_dirty=false
	return settlement_plan


func generate(world_seed: int=42) -> void:
	seed_value=world_seed
	rng.seed=world_seed
	month=0
	terrain.clear()
	owners.clear()
	realms.clear()
	people.clear()
	cities.clear()
	clans.clear()
	relations.clear()
	armies.clear()
	chronicle.clear()
	next_id=1
	next_person=1
	next_city=1
	next_clan=1
	next_army=1
	controlled_id=0
	var noise:=FastNoiseLite.new()
	noise.seed=world_seed
	noise.frequency=0.092
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var dx:float=(x-WIDTH*0.5)/(WIDTH*0.5)
			var dy:float=(y-HEIGHT*0.5)/(HEIGHT*0.5)
			var e:float=noise.get_noise_2d(x,y)*0.49+0.36-(dx*dx+dy*dy)*0.45
			var t:=0
			if e>-0.07:t=1
			if e>0.25:t=2
			if e>0.49:t=3
			terrain.append(t)
			owners.append(0)
	changed.emit()

func index(pos:Vector2i)->int:return pos.y*WIDTH+pos.x
func pos(idx:int)->Vector2i:return Vector2i(idx%WIDTH,int(idx/float(WIDTH)))
func valid(p:Vector2i)->bool:return p.x>=0 and p.y>=0 and p.x<WIDTH and p.y<HEIGHT
func habitable(i:int)->bool:return i>=0 and i<terrain.size() and terrain[i] in [1,2]
func adjacent(idx:int)->Array:
	var a:Array=[]
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		var p:=pos(idx)+Vector2i(d)
		if valid(p):a.append(index(p))
	return a
func date_label(m:int=-1)->String:
	var v:=month if m<0 else m
	return "Ano %d · Mês %02d"%[int(v/12.0)+1,v%12+1]
func add_event(category:String,subject:String,reason:String,affected:Array=[],persons:Array=[])->void:
	chronicle.push_front({"month":month,"category":category,"subject":subject,"reason":reason,"affected":affected.duplicate(),"persons":persons.duplicate()})
	if chronicle.size()>2000:chronicle.resize(2000)
func live_count()->int:
	var n:=0
	for r in realms.values():n+=r.people.size()
	return n

func make_realm(name:String,spec:Dictionary,capital:int)->int:
	var id:=next_id
	next_id+=1
	var label:=name.strip_edges().left(40)
	if label.is_empty():label="Reino %d"%id
	var r:Dictionary={"id":id,"name":label,"color":COLORS[(id-1)%COLORS.size()],"population":0,"food":0.0,"wood":28.0,"stone":18.0,"gold":65.0,"tools":10.0,"stability":70.0,"legitimacy":72.0,
		"government":str(spec.get("government",REGIMES[0])),"economy":R.economy_name(str(spec.get("economy",ECONOMIES[2]))),"ideology":str(spec.get("ideology",IDEOLOGIES[0])),"religion":str(spec.get("religion",FAITHS[3])),"religious_policy":str(spec.get("religious_policy",R.RELIGIOUS_POLICIES[1])),"stance":str(spec.get("stance",STANCES[1])),
		"capital":capital,"tiles":[],"cities":[],"people":[],"houses":0,"last_food":0.0,"last_growth":0,"tax":0.10,"policy":"Equilibrada","factions":{},"leader":0,"founded":month,"last_revolt":-120,"last_war":-120,"last_election":month,"last_reason":"Fundação recente.","faith_counts":{},"jobs":{},"trade_income":0.0,"deceased":0}
	realms[id]=r
	init_realm_fields(r,true)
	r.recruitment=str(spec.get("recruitment",r.recruitment)) if str(spec.get("recruitment","")) in R.RECRUITMENT else r.recruitment
	return id

func create_realm(p:Vector2i,spec:Dictionary)->int:
	if not valid(p):return 0
	var i:=index(p)
	if not habitable(i) or owners[i]!=0 or live_count()>=MAX_LIVE:return 0
	var n:=mini(clampi(int(spec.get("population",DEFAULT_FOUNDERS)),5,MAX_FOUNDERS),MAX_LIVE-live_count())
	var id:=make_realm(str(spec.get("name","")),spec,i)
	var r:Dictionary=realms[id]
	claim(id,i)
	for j in adjacent(i):
		if habitable(j) and owners[j]==0:claim(id,j)
	var city_id:=add_city(id,i,r.name+" Alta")
	r.food=n*4.5
	var families:Array=[]
	for k in range(maxi(2,ceili(n/7.0))):
		families.append(add_clan(id))
	for k in range(n):
		var clan_id:int=families[k%families.size()]
		var a:=rng.randi_range(0,59)*12 if k>4 else rng.randi_range(20,43)*12
		var pid:=spawn_person(id,city_id,clan_id,a,0,0)
		if k in [0,1]:people[pid].job="Agricultor"
		elif k==2:people[pid].job="Lenhador"
	r.leader=choose_leader(id)
	if r.leader>0:r.leader_history.append({"month":month,"person":r.leader,"reason":"Fundação"})
	var c:Dictionary=cities[city_id]
	c.buildings["Moradias"]=maxi(2,ceili(n/4.0))
	c.buildings["Campos"]=maxi(1,ceili(n/8.0))
	c.buildings["Serraria"]=1
	recount(id)
	add_event("Fundação","%s foi fundado"%r.name,"%d colonos; %s, %s, religião oficial %s. A população mantém crenças próprias."%[n,r.government,r.economy,r.religion],[id])
	for other in realms.keys():
		if other!=id:relation(id,other)
	changed.emit()
	var plan:=get_settlements()
	for pid in r.people:
		var assignment:Dictionary=plan.assignments.get(pid,{})
		if not assignment.is_empty():
			people[pid].tile=assignment.home_tile
			people[pid].previous=assignment.home_tile
	return id

func claim(id:int,i:int)->void:
	settlement_dirty=true
	owners[i]=id
	if not realms[id].tiles.has(i):realms[id].tiles.append(i)

func add_city(id:int,tile:int,label:String)->int:
	settlement_dirty=true
	var cid:=next_city
	next_city+=1
	var b:Dictionary={}
	for k in R.BUILDINGS:b[k]=0
	b["Moradias"]=2
	b["Campos"]=1
	cities[cid]={"id":cid,"realm":id,"origin":id,"name":label,"tile":tile,"buildings":b,"people":[],"population":0,"level":"Aldeia","founded":month,"unrest":0.0,"history":[date_label()+": fundada por "+realms[id].name]}
	realms[id].cities.append(cid)
	return cid

func add_clan(origin:int)->int:
	var cid:=next_clan
	next_clan+=1
	var name:String=R.CLAN_NAMES[(cid-1)%R.CLAN_NAMES.size()]+" "+str(cid)
	clans[cid]={"id":cid,"name":name,"origin":origin,"members":[],"prestige":0.0,"founder":0}
	return cid

func spawn_person(rid:int,cid:int,clan_id:int,age:int,parent_a:int,parent_b:int)->int:
	settlement_dirty=true
	var id:=next_person
	next_person+=1
	var r:Dictionary=realms[rid]
	var loc:int=cities[cid].tile
	var faith:String=r.religion
	var ideology:String=r.ideology
	if parent_a>0 and people.has(parent_a):
		faith=people[parent_a].faith
		ideology=people[parent_a].ideology
	elif rng.randf()<0.18:
		faith=FAITHS[rng.randi_range(0,FAITHS.size()-2)]
	if rng.randf()<0.15:ideology=IDEOLOGIES[rng.randi_range(0,IDEOLOGIES.size()-2)]
	var trait1:String=R.TRAITS[rng.randi_range(0,R.TRAITS.size()-1)]
	var trait2:String=R.TRAITS[(R.TRAITS.find(trait1)+rng.randi_range(1,R.TRAITS.size()-1))%R.TRAITS.size()]
	var p:Dictionary={"id":id,"name":R.NAMES[(id+rng.randi_range(0,23))%R.NAMES.size()]+" "+clans[clan_id].name,"realm":rid,"origin":rid,"identity":rid,"city":cid,"clan":clan_id,"age":age,"alive":true,"born":month-age,"job":"Criança" if age<15*12 else "Agricultor","skill":rng.randf_range(0.6,1.25),"traits":[trait1,trait2],"faith":faith,"ideology":ideology,"wealth":rng.randf_range(1,9),"health":100.0,"hunger":0.0,"rest":85.0,"mood":65.0,"loyalty":70.0,"devotion":rng.randf_range(20,90),"activity":"Chegando","tile":loc,"previous":loc,"spouse":0,"parents":[parent_a,parent_b],"children":[],"friends":{},"history":[date_label()+": chegou ao mundo."],"army":0,"last_birth":-24}
	init_person_fields(p)
	people[id]=p
	r.people.append(id)
	cities[cid].people.append(id)
	clans[clan_id].members.append(id)
	if clans[clan_id].founder==0:clans[clan_id].founder=id
	for parent in [parent_a,parent_b]:
		if parent>0 and people.has(parent):
			people[parent].children.append(id)
			memory(people[parent],"Nascimento de "+p.name)
	if age>=15*12:p.job=choose_job(p)
	return id

func choose_job(p:Dictionary)->String:
	# Distribution adapts to actual shortages, individual skill and political orientation.
	var r:Dictionary=realms[p.realm]
	if p.age<15*12:return "Criança"
	if p.age>67*12:return "Ancião"
	if p.army>0:return "Soldado"
	var roll:=rng.randf()
	if roll<0.35 or r.food<r.population*1.1:return "Agricultor"
	if roll<0.49:return "Lenhador"
	if roll<0.57:return "Mineiro"
	if roll<0.67:return "Construtor"
	if roll<0.77:return "Comerciante"
	if roll<0.83 and p.devotion>45:return "Sacerdote"
	if roll<0.83+R.political_model(r).military*0.42:return "Soldado"
	return "Ferreiro" if roll>.94 else "Artesão"

func memory(p:Dictionary,msg:String)->void:
	p.history.push_front(date_label()+": "+msg)
	if p.history.size()>24:p.history.resize(24)

func choose_leader(rid:int)->int:
	var best:=0
	var score:float=-100
	for pid in realms[rid].people:
		var p:Dictionary=people[pid]
		if not p.alive or p.age<18*12:continue
		var v:float=p.loyalty*0.35+p.mood*0.2+p.skill*15+clans[p.clan].prestige*0.12
		if "Ambicioso" in p.traits:v+=12
		if v>score:score=v;best=pid
	return best

func recount(id:int)->void:
	if not realms.has(id):return
	var r:Dictionary=realms[id]
	r.population=r.people.size()
	r.houses=0
	r.jobs={}
	r.faith_counts={}
	for pid in r.people:
		var p:Dictionary=people[pid]
		r.jobs[p.job]=int(r.jobs.get(p.job,0))+1
		r.faith_counts[p.faith]=int(r.faith_counts.get(p.faith,0))+1
	for cid in r.cities:
		var c:Dictionary=cities[cid]
		c.population=c.people.size()
		r.houses+=int(c.buildings["Moradias"])
		var infra:=0
		for k in R.BUILDINGS:
			if k not in ["Moradias","Campos"]:infra+=int(c.buildings[k])
		c.level=R.level(c.population,infra)

func demo()->void:
	var specs:Array=[
		{"name":"Valória","government":"Monarquia","economy":"Mista","ideology":"Tradicionalismo","religion":"Cristianismo","stance":"Defensiva","population":16},
		{"name":"Irídia","government":"República","economy":"Mercado privado","ideology":"Liberalismo","religion":"Nenhuma","stance":"Expansionista","population":14},
		{"name":"Auren","government":"Democracia","economy":"Planejada coletiva","ideology":"Socialismo","religion":"Politeísmo","stance":"Pacifista","population":15},
		{"name":"Montara","government":"Governo militar","economy":"Mista","ideology":"Autoritarismo","religion":"Cristianismo","stance":"Militarista","population":15}]
	for spec in specs:
		var spots:Array=[]
		for i in range(terrain.size()):
			if terrain[i]!=1 or owners[i]!=0:continue
			var far:=true
			for r in realms.values():
				if pos(i).distance_to(pos(r.capital))<11:far=false;break
			if far:spots.append(i)
		if not spots.is_empty():
			create_realm(pos(spots[rng.randi_range(0,spots.size()-1)]),spec)

func conflict_scenario()->void:
	# A compact region with five independent states, not a scripted sequence of wars.
	# A flood-fill selects one landmass so every state may eventually share a border.
	var center:=Vector2i(WIDTH/2,HEIGHT/2)
	var viable:Array=[]
	for tile in range(terrain.size()):
		if terrain[tile]==1 and adjacent(tile).filter(func(n):return habitable(n)).size()>=3:viable.append(tile)
	if viable.is_empty():return
	viable.sort_custom(func(a,b):return pos(a).distance_squared_to(center)<pos(b).distance_squared_to(center))
	var first:int=viable[0]
	var connected:Dictionary={first:true};var queue:Array=[first]
	while not queue.is_empty():
		var current:int=queue.pop_front()
		for n in adjacent(current):
			if habitable(n) and not connected.has(n):connected[n]=true;queue.append(n)
	var specs:Array=[
		{"name":"Valória","government":"Monarquia","economy":"Feudalismo","ideology":"Tradicionalismo","religion":"Cristianismo","stance":"Defensiva","population":20},
		{"name":"Irídia","government":"República","economy":"Capitalismo","ideology":"Liberalismo","religion":"Nenhuma","stance":"Expansionista","population":18},
		{"name":"Auren","government":"Democracia","economy":"Comunismo","ideology":"Comunismo","religion":"Politeísmo","stance":"Pacifista","population":18},
		{"name":"Montara","government":"Governo militar","economy":"Economia mista","ideology":"Autoritarismo","religion":"Cristianismo","stance":"Militarista","population":22},
		{"name":"Eldória","government":"Teocracia","economy":"Cooperativa","ideology":"Tradicionalismo","religion":"Politeísmo","stance":"Defensiva","population":16}]
	var planted:Array=[]
	for spec in specs:
		var choices:Array=[]
		for tile in viable:
			if owners[tile]!=0 or not connected.has(tile):continue
			var nearest:=INF
			for previous in planted:nearest=minf(nearest,pos(tile).distance_to(pos(previous)))
			if planted.is_empty() or nearest>=5.0:choices.append(tile)
		if choices.is_empty():break
		choices.sort_custom(func(a,b):
			var da:float=pos(a).distance_to(center);var db:float=pos(b).distance_to(center)
			return da<db if not is_equal_approx(da,db) else a<b)
		var tile:int=choices[0]
		var id:=create_realm(pos(tile),spec)
		if id>0:planted.append(tile)
	for a in realms:
		for b in realms:
			if a>=b:continue
			var rel:=relation(a,b)
			if realms[a].stance in ["Militarista","Expansionista"] or realms[b].stance in ["Militarista","Expansionista"]:
				rel.opinion=-18.0;rel.reason="Rivalidade regional e competição por terras na fundação do cenário."
			else:rel.opinion=12.0;rel.reason="Boa disposição inicial entre civilizações vizinhas."
	add_event("Cenário","Cinco reinos em disputa","Civilizações próximas, instituições distintas e relações iniciais variadas. Nenhuma guerra ou vitória é predeterminada.",realms.keys())
	changed.emit()

func tick()->void:
	get_settlements()
	month+=1
	for id in realms.keys():
		if not realms.has(id) or realms[id].people.is_empty():continue
		people_cycle(id)
		economy_cycle(id)
		society_cycle(id)
		recount(id)
		var r:Dictionary=realms[id]
		var territorial:bool=r.policy==R.TERRITORIAL_PRIORITY
		if month%(1 if territorial else 3)==0 and r.food>r.population*0.8 and r.wood>=4 and r.stability>30:expand(id)
		if month%(3 if r.policy in ["Infraestrutura",R.TERRITORIAL_PRIORITY] else 6)==0:develop_cities(id)
	diplomacy_cycle()
	war_cycle()
	for id in realms.keys():
		if not realms.has(id):continue
		recount(id)
		if month%6==0:politics_cycle(id)
		if not realms.has(id):continue
		if month%12==0:
			var r:Dictionary=realms[id]
			add_event("Relatório","%s: %d habitantes"%[r.name,r.population],"Território: %d regiões; alimento %.0f; estabilidade %.0f; %d assentamentos."%[r.tiles.size(),r.food,r.stability,r.cities.size()],[id])
	changed.emit()

func people_cycle(id:int)->void:
	var r:Dictionary=realms[id]
	var births:Array=[]
	var deaths:Array=[]
	var econ:Dictionary=R.economy_model(r.economy)
	var pol:Dictionary=R.political_model(r)
	var scarcity:float=clampf(1.0-r.food/maxf(1,r.population*1.1),0.0,1.0)
	var average_wealth:float=r.get("avg_wealth",5.0)
	for pid in r.people.duplicate():
		var p:Dictionary=people[pid]
		p.age+=1
		if p.age==15*12 or (p.age==67*12+1 and p.army==0) or (p.age>=15*12 and p.army==0 and (month+pid)%48==0 and (r.food<r.population*1.1 or rng.randf()<0.22)):
			var job:=choose_job(p)
			if job!=p.job:
				p.job=job
				memory(p,"Assumiu a função de "+job)
		p.hunger=clampf(p.hunger+scarcity*15-7.0*(1.0-scarcity),0.0,100.0)
		p.rest=clampf(85.0-rng.randf_range(0,14)-(15 if p.army>0 else 0),0,100)
		var different:bool=p.faith!=r.religion and r.religion!="Nenhuma"
		var oppression:float=(12.0 if r.religious_policy=="Culto obrigatório" else 2.0 if r.religious_policy=="Religião oficial" else 0.0) if different else 0.0
		var mismatch:float=(1.0-pol.rights)*12.0 if p.ideology!=r.ideology else 0.0
		var premium:float=1.2 if p.job in ["Comerciante","Artesão","Ferreiro"] else .9
		if r.economy=="Feudalismo":premium=1.8 if p.id==r.leader or (people.has(r.leader) and p.clan==people[r.leader].clan) else .68
		var wealth:float=0.0 if p.age<15*12 else p.skill*econ.wage*(1.0+econ.inequality*(premium-1.0))*(1.0-r.tax)
		var equalization:float=(average_wealth-p.wealth)*econ.redistribution*.055
		p.wealth=clampf(p.wealth+wealth-0.5+equalization+econ.redistribution*.16,0,10000)
		if p.job=="Soldado" and p.army==0:p.training=minf(100,p.training+1.2)
		var target:float=80.0-p.hunger*0.47-oppression-mismatch-r.tax*38.0+(econ.redistribution*8 if p.wealth<15 else 0)
		if p.army>0:target-=8+(7 if r.recruitment=="Obrigatório" and p.get("civil_job","")!="Soldado" else 0)
		if econ.inequality>.6 and p.wealth<average_wealth*.55:target-=minf(10,average_wealth*.2)
		if "Independente" in p.traits:target-=(1.0-pol.rights)*9
		if "Piedoso" in p.traits and r.religious_policy!="Liberdade de culto" and different:target-=5
		p.mood=clampf(lerpf(p.mood,target,0.12),0,100)
		var loyalty_target:float=p.mood*0.62+r.legitimacy*0.38
		if p.get("identity",p.origin)!=id:loyalty_target-=20
		if "Leal" in p.traits:loyalty_target+=8
		if "Ambicioso" in p.traits and p.wealth<10:loyalty_target-=7
		p.loyalty=clampf(lerpf(p.loyalty,loyalty_target,0.1),0,100)
		p.health=clampf(p.health+(1.8 if p.hunger<35 else -p.hunger*0.05),0,100)
		if p.age>72*12:p.health=maxf(0,p.health-0.32-(p.age-72*12)*0.002)
		if p.health<1 or (p.age>90*12 and rng.randf()<0.035):deaths.append(pid);continue
		if p.army==0:work_and_move(p)
		if (month+pid)%3==0:interact(p)
		if (month+pid)%12==0 and different and p.devotion<45 and rng.randf()<0.10:
			p.faith=r.religion
			memory(p,"Adotou uma nova religião por convívio social.")
		if (month+pid)%12==0 and p.ideology!=r.ideology and p.mood>65 and rng.randf()<0.12:
			p.ideology=r.ideology
			memory(p,"Passou a apoiar a ideologia predominante.")
		if p.age>=18*12 and p.age<64*12 and p.spouse==0 and (month+pid)%6==0:try_marry(p)
		if p.spouse>pid and people.has(p.spouse) and people[p.spouse].alive and people[p.spouse].realm==id and p.city==people[p.spouse].city and p.age>=18*12 and p.age<=44*12 and people[p.spouse].age<=48*12 and month-p.last_birth>=40 and month-people[p.spouse].last_birth>=40 and p.mood>55 and r.food>r.population*1.4 and cities[p.city].people.size()<cities[p.city].buildings["Moradias"]*5 and rng.randf()<0.024:
			births.append([pid,p.spouse])
	for pid in deaths:kill_person(pid,"Idade ou saúde debilitada")
	for pair in births:
		if r.people.size()>=MAX_REALM or live_count()>=MAX_LIVE:break
		if not people[pair[0]].alive or not people[pair[1]].alive:continue
		var p:Dictionary=people[pair[0]]
		var q:Dictionary=people[pair[1]]
		if cities[p.city].people.size()>=cities[p.city].buildings["Moradias"]*5:continue
		p.last_birth=month;q.last_birth=month
		var child:=spawn_person(id,p.city,p.clan,0,p.id,q.id)
		add_event("Família","Nasceu "+people[child].name,"Família com estabilidade, recursos e vínculo entre os pais.",[id],[child,p.id,q.id])
	r.last_growth=births.size()-deaths.size()
	POL.succession(self,id)
	recount(id)

func work_and_move(p:Dictionary)->void:
	var c:Dictionary=cities[p.city]
	var assigned:Dictionary=settlement_plan.get("assignments",{}).get(p.id,{})
	var target:int=assigned.get("work_tile",c.tile)
	if p.job in ["Criança","Ancião"]:target=assigned.get("home_tile",c.tile)
	if target<0 or target>=owners.size() or owners[target]!=p.realm:target=c.tile
	p.previous=p.tile
	# Stable place of employment, changing with the town's actual buildings and job.
	if p.tile<0 or p.tile>=owners.size() or owners[p.tile]!=p.realm:
		p.tile=assigned.get("home_tile",c.tile)
	if p.tile!=target:
		var next:=path_step(p.tile,target,p.realm)
		if next>=0 and owners[next]==p.realm:p.tile=next
	var acts:Dictionary={"Agricultor":"Cultivando alimentos","Lenhador":"Coletando madeira","Mineiro":"Extraindo pedra","Construtor":"Erguendo construções","Comerciante":"Negociando produtos","Sacerdote":"Auxiliando a comunidade","Soldado":"Protegendo a cidade","Artesão":"Fabricando ferramentas","Ferreiro":"Forjando equipamentos","Criança":"Aprendendo e brincando","Ancião":"Convivendo com a família"}
	p.activity=acts.get(p.job,"Descansando") if p.tile==target else "Caminhando para "+str(p.job).to_lower()

func interact(p:Dictionary)->void:
	var members:Array=cities[p.city].people
	if members.size()<2:return
	var other:int=members[rng.randi_range(0,members.size()-1)]
	if other==p.id or not people.has(other) or not people[other].alive:return
	var q:Dictionary=people[other]
	if p.age<10*12 or q.age<10*12:return
	var delta:float=2.0+(3 if p.faith==q.faith else 0)+(2 if "Sociável" in p.traits else 0)
	if p.ideology!=q.ideology and p.mood<45:delta=-4.0
	var bond:float=clampf(float(p.friends.get(other,0))+delta,-100,100)
	p.friends[other]=bond
	q.friends[p.id]=bond
	if absf(bond)>30 and int(absf(bond))%15<6:
		memory(p,("Amizade com " if bond>0 else "Rivalidade com ")+q.name)
	if p.army==0 and q.army==0 and (month+p.id)%7==0:p.activity="Conversando com "+q.name

func try_marry(p:Dictionary)->void:
	if rng.randf()>0.38:return
	var members:Array=cities[p.city].people
	var candidates:Array=[]
	for qid in members:
		var q:Dictionary=people[qid]
		if qid==p.id or q.spouse!=0 or q.age<18*12 or q.age>64*12 or q.clan==p.clan or abs(q.age-p.age)>18*12:continue
		if q.army>0 or p.army>0:continue
		candidates.append(qid)
	if candidates.is_empty():return
	var q:Dictionary=people[candidates[rng.randi_range(0,candidates.size()-1)]]
	p.spouse=q.id;q.spouse=p.id
	p.friends[q.id]=maxf(25,p.friends.get(q.id,0))
	q.friends[p.id]=p.friends[q.id]
	memory(p,"Casou-se com "+q.name);memory(q,"Casou-se com "+p.name)
	add_event("Família",p.name+" e "+q.name+" se casaram","Compatibilidade, convivência e vínculo individual; os clãs permanecem identificáveis.",[p.realm],[p.id,q.id])

func kill_person(pid:int,reason:String)->void:
	if not people.has(pid) or not people[pid].alive:return
	var p:Dictionary=people[pid]
	p.alive=false
	p.activity="Falecido"
	memory(p,reason)
	if p.spouse>0 and people.has(p.spouse):
		people[p.spouse].spouse=0
		memory(people[p.spouse],"Perdeu o cônjuge "+p.name)
	if realms.has(p.realm):
		realms[p.realm].people.erase(pid)
		realms[p.realm].deceased+=1
	if cities.has(p.city):cities[p.city].people.erase(pid)
	if p.army>0 and armies.has(p.army):armies[p.army].soldiers.erase(pid)
	p.army=0;p.gear=MIL.empty_gear()
	if realms.has(p.realm) and (realms[p.realm].leader==pid or p.age<18*12):
		add_event("Pessoa",p.name+" faleceu",reason,[p.realm],[pid])

func economy_cycle(id:int)->void:
	var r:Dictionary=realms[id]
	var pop:int=r.people.size()
	if pop==0:return
	var model:Dictionary=R.economy_model(r.economy)
	var workers:Dictionary={}
	var land:=0
	var fields:=0
	var markets:=0
	var temples:=0
	var mines:=0
	var forges:=0
	for pid in r.people:
		var p:Dictionary=people[pid]
		if p.army>0:continue
		# Built workplaces improve what real residents can produce. Informal labor
		# remains possible while a settlement is developing an installation.
		var assignment:Dictionary=settlement_plan.get("assignments",{}).get(pid,{})
		var expected:String=LAYOUT.JOB_SITE.get(p.job,"")
		var facility:=1.0
		if not assignment.is_empty() and not expected.is_empty() and assignment.get("kind","")!=expected:facility=.72
		workers[p.job]=float(workers.get(p.job,0.0))+p.skill*(1.0-p.hunger/150.0)*facility
	for cid in r.cities:
		var c:Dictionary=cities[cid]
		fields+=int(c.buildings["Campos"])
		markets+=int(c.buildings["Mercado"])
		temples+=int(c.buildings["Templo"])
		mines+=int(c.buildings["Mina"])
		forges+=int(c.buildings["Ferraria"])
	for i in r.tiles:
		if terrain[i]==1:land+=1
	var season:float=0.75 if month%12 in [0,1,11] else 1.12
	var food_produced:float=minf(float(workers.get("Agricultor",0))*6.9+fields*2.5,land*15.0+fields*8.0+20)*season*model.planning
	if r.policy=="Alimentos":food_produced*=1.18
	var consumed:float=pop*0.95
	var deficit:float=maxf(0.0,consumed-r.food-food_produced)
	r.food=clampf(r.food+food_produced-consumed,0,pop*15.0)
	r.last_food=food_produced-consumed
	r.wood+=float(workers.get("Lenhador",0))*1.3+0.5
	r.stone+=float(workers.get("Mineiro",0))*0.8+0.25
	r.tools+=float(workers.get("Artesão",0))*.45
	r.iron+=float(workers.get("Mineiro",0))*(.35 if mines==0 else 1.05)+mines*.18
	var domestic:float=(float(workers.get("Comerciante",0))*.45+markets*.9)*model.trade*(1.35 if r.policy=="Economia" else 1.0)
	var income:float=pop*r.tax*.9+domestic
	r.domestic_trade=domestic
	r.last_forged={}
	MIL.produce(self,r,workers,forges)
	var military_cost:float=0.0
	for a in armies.values():
		if a.realm==id:military_cost+=a.soldiers.size()*.14
	var welfare:float=minf(maxf(0,r.gold+income-military_cost),pop*0.04*model.redistribution*(1.8 if r.policy=="Assistência" else 1.0))
	r.gold=maxf(0,r.gold+income-military_cost-welfare)
	if deficit>0.5 and month%3==0:
		add_event("Escassez",r.name+" não produziu alimento suficiente","Produção %.1f, consumo %.1f, déficit %.1f. Fome e satisfação individuais são afetadas."%[food_produced,consumed,deficit],[id])
	var mood:=0.0
	var loyalty:=0.0
	var wealth_total:=0.0
	var poorest:=INF
	var richest:=0.0
	for pid in r.people:
		var p:Dictionary=people[pid]
		if welfare>0 and p.wealth<12:p.wealth+=welfare/pop
		mood+=p.mood
		loyalty+=p.loyalty
		wealth_total+=p.wealth
		poorest=minf(poorest,p.wealth);richest=maxf(richest,p.wealth)
		if p.job=="Sacerdote" and temples>0:p.loyalty=clampf(p.loyalty+0.2,0,100)
	mood/=pop
	loyalty/=pop
	r.avg_wealth=wealth_total/pop;r.wealth_gap=maxf(0,richest-poorest);r.support=loyalty
	var target:float=(mood*0.55+loyalty*0.45)-(15 if deficit>0 else 0)
	r.stability=clampf(lerpf(r.stability,target,0.17),0,100)
	r.legitimacy=clampf(lerpf(r.legitimacy,loyalty,0.035),0,100)
	r.last_reason="Produção %.0f / consumo %.0f; satisfação %.0f; lealdade %.0f; gastos públicos %.1f; comércio interno %.1f; centralização %.0f%%."%[food_produced,consumed,mood,loyalty,welfare,domestic,R.political_model(r).centralization*100]

func develop_cities(id:int)->void:
	var r:Dictionary=realms[id]
	for cid in r.cities.duplicate():
		var c:Dictionary=cities[cid]
		if c.people.is_empty():continue
		var pop:int=c.people.size()
		var b:Dictionary=c.buildings
		var plan:Array=[]
		if b["Moradias"]*4<pop:plan.append(["Moradias",10.0,0.0])
		if r.last_food<pop*0.10 or b["Campos"]<ceili(pop/16.0):plan.append(["Campos",5.0,0.0])
		if b["Serraria"]<1:plan.append(["Serraria",9.0,0.0])
		if b["Mina"]<1 and (pop>=18 or r.policy=="Defesa" or R.political_model(r).military>.15):plan.append(["Mina",5.0,5.0])
		if b["Ferraria"]<1 and b["Mina"]>=1 and (pop>=18 or r.policy=="Defesa" or R.political_model(r).military>.15):plan.append(["Ferraria",10.0,6.0])
		if b["Oficina"]<maxi(1,pop/40):plan.append(["Oficina",9.0,7.0])
		if b["Mercado"]<maxi(1,pop/45):plan.append(["Mercado",14.0,5.0])
		if r.religion!="Nenhuma" and b["Templo"]<maxi(1,pop/75):plan.append(["Templo",12.0,8.0])
		if R.political_model(r).military>0.10 and b["Quartel"]<1:plan.append(["Quartel",12.0,7.0])
		if (pop>45 or (pop>=18 and r.policy=="Defesa")) and b["Muralhas"]<1:plan.append(["Muralhas",5.0,20.0])
		if plan.is_empty():continue
		for p in plan:
			if r.wood>=p[1] and r.stone>=p[2]:
				r.wood-=p[1];r.stone-=p[2]
				b[p[0]]+=1
				if p[0]=="Ferraria":assign_blacksmith(cid)
				add_event("Construção",c.name+" concluiu "+str(p[0]),"Demanda da população, recursos disponíveis e planejamento de "+r.name+".",[id])
				break
	var territorial:bool=r.policy==R.TERRITORIAL_PRIORITY
	var min_population:=maxi(24,r.cities.size()*24) if territorial else maxi(30,r.cities.size()*32)
	if r.people.size()>=min_population and r.tiles.size()>=r.cities.size()*7 and r.wood>=24 and r.food>=r.population*1.4:
		var candidates:Array=[]
		for i in r.tiles:
			var distance:=1000.0
			for cid in r.cities:distance=minf(distance,pos(i).distance_to(pos(cities[cid].tile)))
			if distance>=3.0 and terrain[i]==1:candidates.append(i)
		# Found a colony only when a source settlement has eligible adult colonists.
		var origin_city:int=0
		for existing in r.cities:
			if cities[existing].people.size()<8:continue
			var eligible:=false
			for pid in cities[existing].people:
				var person:Dictionary=people[pid]
				if person.age>=18*12 and person.army==0 and pid!=r.leader:eligible=true;break
			if eligible and (origin_city==0 or cities[existing].people.size()>cities[origin_city].people.size()):origin_city=existing
		if not candidates.is_empty() and origin_city>0:
			var i:int=candidates[rng.randi_range(0,candidates.size()-1)]
			var city:=add_city(id,i,"%s %s"%[r.name,["do Norte","do Sul","Nova","do Vale","do Monte"][r.cities.size()%5]])
			r.wood-=24
			var moved:=0
			var ordered:Array=cities[origin_city].people.duplicate()
			ordered.sort_custom(func(a,b):return people[a].mood<people[b].mood)
			for pid in ordered:
				if moved>=mini(12,maxi(5,int(r.population*0.23))):break
				var p:Dictionary=people[pid]
				if p.army>0 or p.id==r.leader or p.city==city or p.age<18*12:continue
				move_person(pid,id,city)
				moved+=1
				if p.spouse>0 and people[p.spouse].alive and people[p.spouse].realm==id and people[p.spouse].city!=city and people[p.spouse].army==0:
					move_person(p.spouse,id,city);moved+=1
				for child in p.children:
					if people.has(child) and people[child].alive and people[child].age<18*12 and people[child].city==origin_city and people[child].army==0:
						move_person(child,id,city);moved+=1
			cities[city].buildings["Moradias"]=maxi(2,ceili(moved/4.0))
			cities[city].buildings["Campos"]=maxi(1,ceili(moved/8.0))
			add_event("Colonização",cities[city].name+" surgiu",("Prioridade Domínio territorial: " if territorial else "")+"%d habitantes migraram para um novo assentamento."%moved,[id])
	recount(id)

func assign_blacksmith(cid:int)->void:
	var c:Dictionary=cities[cid]
	var pool:Array=[]
	for pid in c.people:
		var p:Dictionary=people[pid]
		if p.job=="Ferreiro":return
		if p.age>=18*12 and p.age<67*12 and p.army==0 and p.job in ["Artesão","Construtor","Comerciante","Lenhador"]:pool.append(pid)
	if not pool.is_empty():
		pool.sort_custom(func(a,b):return people[a].skill>people[b].skill)
		people[pool[0]].job="Ferreiro"
		memory(people[pool[0]],"Passou a trabalhar na ferraria.")

func free_frontier(id:int)->Array:
	if not realms.has(id):return []
	var r:Dictionary=realms[id]
	var frontier:Array=[]
	for i in r.tiles:
		for j in adjacent(i):
			if owners[j]==0 and habitable(j) and not frontier.has(j):frontier.append(j)
	return frontier

func expand(id:int)->bool:
	if not realms.has(id):return false
	var r:Dictionary=realms[id]
	var frontier:=free_frontier(id)
	if frontier.is_empty():return false
	var preferred:=frontier.filter(func(i):return terrain[i]==1)
	var available:=preferred if not preferred.is_empty() else frontier
	var idx:int=available[rng.randi_range(0,available.size()-1)]
	claim(id,idx)
	r.wood=maxf(0,r.wood-4)
	if r.policy==R.TERRITORIAL_PRIORITY or month%6==0 or r.tiles.size()<10:
		add_event("Expansão",r.name+" expandiu suas fronteiras",("Prioridade Domínio territorial: " if r.policy==R.TERRITORIAL_PRIORITY else "")+"alimento, madeira e estabilidade permitiram ocupar terra livre (%s)."%("planície" if terrain[idx]==1 else "floresta"),[id])
	return true

func move_person(pid:int,new_realm:int,new_city:int)->void:
	settlement_dirty=true
	var p:Dictionary=people[pid]
	if not p.alive:return
	if realms.has(p.realm):realms[p.realm].people.erase(pid)
	if cities.has(p.city):cities[p.city].people.erase(pid)
	if p.army>0:release_soldier(pid,true)
	p.realm=new_realm;p.city=new_city;p.previous=cities[new_city].tile;p.tile=p.previous
	if not realms[new_realm].people.has(pid):realms[new_realm].people.append(pid)
	if not cities[new_city].people.has(pid):cities[new_city].people.append(pid)
	memory(p,"Chegou a "+cities[new_city].name+" sob "+realms[new_realm].name)

func pair_key(a:int,b:int)->String:return "%d:%d"%[mini(a,b),maxi(a,b)]
func relation(a:int,b:int)->Dictionary:
	var key:=pair_key(a,b)
	if not relations.has(key):
		relations[key]={"a":mini(a,b),"b":maxi(a,b),"opinion":0.0,"status":"Neutro","since":month,"until":0,"reason":"Primeiro contato.","trade":0.0,"battles":0,"attacker":0,"civil":false,"war_losses":{},"sieges":{},"trade_detail":""}
	return relations[key]
func border(a:int,b:int)->Array:
	var out:Array=[]
	if not realms.has(a) or not realms.has(b):return out
	for i in realms[a].tiles:
		for j in adjacent(i):
			if owners[j]==b and not out.has(j):out.append(j)
	return out
func set_relation(a:int,b:int,status:String,reason:String="Decisão do jogador")->bool:
	if a==b or not realms.has(a) or not realms.has(b) or status not in R.DIPLO:return false
	var rel:=relation(a,b)
	if rel.status==status:return false
	if status=="Guerra":return declare_war(a,b,reason)
	var previous:String=rel.status
	rel.status=status
	rel.since=month
	rel.until=month+36 if status=="Trégua" else 0
	rel.reason=reason
	if previous=="Guerra":
		demobilize_pair(a,b)
		rel.status="Trégua"
		rel.until=month+36
		add_event("Paz",realms[a].name+" e "+realms[b].name+" encerraram a guerra",reason+"; fronteiras atuais foram mantidas.",[a,b])
	else:add_event("Diplomacia","%s · %s: %s"%[realms[a].name,realms[b].name,status],reason,[a,b])
	changed.emit()
	return true

func diplomacy_cycle()->void:
	var ids:Array=realms.keys()
	for r in realms.values():r.trade_income=0.0
	for x in range(ids.size()):
		for y in range(x+1,ids.size()):
			var a:int=ids[x];var b:int=ids[y]
			if not realms.has(a) or not realms.has(b):continue
			var ra:Dictionary=realms[a];var rb:Dictionary=realms[b]
			if ra.population==0 or rb.population==0:continue
			var rel:=relation(a,b)
			var touch:=not border(a,b).is_empty()
			var same_ideology:bool=ra.ideology==rb.ideology
			var model_a:Dictionary=R.economy_model(ra.economy);var model_b:Dictionary=R.economy_model(rb.economy)
			var delta:float=0.45 if same_ideology else 0.18
			if ra.stance in ["Pacifista","Defensiva"] or rb.stance in ["Pacifista","Defensiva"]:delta+=0.22
			if rel.status in ["Comércio","Aliança"]:delta+=0.7
			if touch and (ra.stance in ["Expansionista","Militarista"] or rb.stance in ["Expansionista","Militarista"]):delta-=1.75 if rel.status not in ["Aliança","Comércio"] else .9
			if touch and not same_ideology and rel.status=="Neutro":delta-=.25
			if rel.status=="Guerra":delta=-1.5
			if rel.status=="Trégua" and month>=rel.until:
				rel.status="Neutro";rel.reason="A trégua expirou."
			rel.opinion=clampf(rel.opinion+delta,-100,100)
			if rel.status in ["Comércio","Aliança"] and month%3==0:
				trade_pair(ra,rb,rel,minf(model_a.trade,model_b.trade))
			if month%6!=0 or controlled_id in [a,b] or rel.status in ["Guerra","Trégua"]:continue
			if rel.status=="Neutro" and rel.opinion>3 and rng.randf()<0.42:
				set_relation(a,b,"Comércio","Interesse mútuo em recursos e relações estáveis.")
			elif rel.status=="Comércio" and rel.opinion>35 and rng.randf()<0.25:
				set_relation(a,b,"Aliança","Histórico comercial positivo e confiança diplomática.")
			elif touch and rel.opinion<-17 and rel.status!="Aliança" and rng.randf()<0.42:
				var attacker:=a if R.political_model(ra).military>=R.political_model(rb).military else b
				var defender:=b if attacker==a else a
				if realms[attacker].stance in ["Militarista","Expansionista"] and month-realms[attacker].last_war>40:
					declare_war(attacker,defender,"Disputa fronteiriça acumulada, baixa confiança e política militar expansionista.")

func declare_war(a:int,b:int,reason:String="Intervenção do jogador",civil:bool=false,call_allies:bool=true)->bool:
	if a==b or not realms.has(a) or not realms.has(b):return false
	var rel:=relation(a,b)
	if rel.status=="Guerra":return false
	if border(a,b).is_empty():
		add_event("Diplomacia","Guerra não iniciada","Os reinos não têm fronteira terrestre comum neste protótipo.",[a,b])
		return false
	rel.status="Guerra";rel.since=month;rel.attacker=a;rel.reason=reason;rel.civil=civil;rel.battles=0;rel.war_losses={a:0,b:0};rel.sieges={}
	realms[a].last_war=month;realms[b].last_war=month
	mobilize(a,b)
	mobilize(b,a)
	add_event("Guerra civil" if civil else "Guerra","%s declarou guerra a %s"%[realms[a].name,realms[b].name],reason,[a,b])
	if call_allies and not civil:
		for ally in realms.keys():
			if ally in [a,b] or ally==controlled_id:continue
			if relation(ally,b).status=="Aliança" and not border(ally,a).is_empty() and relation(ally,a).status!="Guerra":
				declare_war(ally,a,"Cumprimento da aliança defensiva com "+realms[b].name,false,false)
	changed.emit()
	return true

func mobilize(id:int,enemy:int)->int:
	if not realms.has(id) or not realms.has(enemy):return 0
	var r:Dictionary=realms[id]
	var aid:=0
	var existing:=0
	for a in armies.values():
		if a.realm==id and a.enemy==enemy:aid=a.id;existing=a.soldiers.size();break
	var pool:Array=[]
	for pid in r.people:
		var p:Dictionary=people[pid]
		if p.age<18*12 or p.age>62*12 or p.army!=0 or pid==r.leader:continue
		if r.recruitment=="Voluntário" and p.job!="Soldado" and p.loyalty<60:continue
		pool.append(pid)
	pool.sort_custom(func(a,b):return (25 if people[a].job=="Soldado" else 0)+people[a].loyalty*.3+people[a].training*.15>(25 if people[b].job=="Soldado" else 0)+people[b].loyalty*.3+people[b].training*.15)
	var target:=maxi(1,ceili(r.population*R.political_model(r).military*(1.25 if r.policy=="Defesa" else 1.0)*(1.15 if r.recruitment=="Obrigatório" else 1.0)))
	# Avoid draining the entire economy across several wars, even with conscription.
	var deployed:=0
	for a in armies.values():
		if a.realm==id:deployed+=a.soldiers.size()
	var n:=mini(pool.size(),mini(maxi(0,target-existing),maxi(0,ceili(r.population*.40)-deployed)))
	if n==0:return aid
	if aid==0:
		aid=next_army;next_army+=1
		armies[aid]={"id":aid,"realm":id,"enemy":enemy,"soldiers":[],"tile":r.capital,"previous":r.capital,"morale":65.0,"wins":0,"target":r.capital}
	var roster:=pool.slice(0,n)
	for pid in roster:
		var p:Dictionary=people[pid]
		p.civil_job=p.job;p.army=aid;p.job="Soldado";p.activity="Mobilizado"
		p.previous=armies[aid].tile;p.tile=armies[aid].tile
		armies[aid].soldiers.append(pid)
		MIL.equip(self,p,r)
		memory(p,"Recrutado pelo exército de "+r.name+" ("+MIL.role(p)+")")
	add_event("Exército","%s mobilizou %d soldados"%[r.name,n],r.recruitment+"; cidadãos existentes receberam os equipamentos disponíveis; trabalho civil e tesouro são afetados.",[id,enemy])
	return aid

func release_soldier(pid:int,recover:bool)->void:
	if not people.has(pid):return
	var p:Dictionary=people[pid]
	if p.army>0 and armies.has(p.army):armies[p.army].soldiers.erase(pid)
	if recover and realms.has(p.realm):MIL.recover(p,realms[p.realm])
	else:p.gear=MIL.empty_gear()
	p.army=0;p.job=p.get("civil_job","Agricultor")
	if p.age>67*12:p.job="Ancião"
	if cities.has(p.city):p.tile=cities[p.city].tile;p.previous=p.tile
	memory(p,"Desmobilizado e voltou à vida civil.")

func demobilize_pair(a:int,b:int)->void:
	for aid in armies.keys():
		var army:Dictionary=armies[aid]
		if (army.realm==a and army.enemy==b) or (army.realm==b and army.enemy==a):dissolve_army(aid)

func dissolve_army(aid:int)->void:
	if not armies.has(aid):return
	for pid in armies[aid].soldiers.duplicate():
		if people.has(pid) and people[pid].alive:release_soldier(pid,true)
	armies.erase(aid)

func path_step(start:int,dst:int,id:int)->int:
	# Breadth-first path along a kingdom's own territory. No teleport across sea.
	if start==dst:return start
	var queue:Array=[start]
	var prev:Dictionary={start:-1}
	var head:=0
	while head<queue.size():
		var i:int=queue[head];head+=1
		for j in adjacent(i):
			if prev.has(j) or (owners[j]!=id and j!=dst):continue
			prev[j]=i
			if j==dst:
				var k:int=j
				while prev[k]!=start and prev[k]!=-1:k=prev[k]
				return k
			queue.append(j)
	return start

func wall_strength(tile:int,id:int)->float:
	for cid in realms[id].cities:
		if cities[cid].tile==tile:return 1.0+minf(.8,cities[cid].buildings["Muralhas"]*.55)
	return 1.0

func war_cycle()->void:
	for key in relations.keys():
		var rel:Dictionary=relations[key]
		if rel.status!="Guerra":continue
		var a:int=rel.a;var b:int=rel.b
		if not realms.has(a) or not realms.has(b):
			rel.status="Encerrada";continue
		if border(a,b).is_empty():
			set_relation(a,b,"Trégua","O conflito perdeu a fronteira terrestre comum.");continue
		if month%6==0: mobilize(a,b);mobilize(b,a)
		var found:Dictionary={}
		for aid in armies.keys():
			var army:Dictionary=armies[aid]
			if army.soldiers.is_empty():dissolve_army(aid);continue
			if not ((army.realm==a and army.enemy==b) or (army.realm==b and army.enemy==a)):continue
			found[army.realm]=aid
			var r:Dictionary=realms[army.realm];var e:Dictionary=realms[army.enemy]
			var targets:=border(army.realm,army.enemy)
			if targets.is_empty():continue
			if owners[army.tile]!=army.realm:army.tile=r.capital
			# Pick a reachable front, favoring the enemy capital but never teleporting.
			var route:=front_route(army.tile,army.realm,targets,e.capital)
			army.previous=army.tile
			if not route.is_empty():
				army.target=route.target
				army.tile=route.step
			army.morale=clampf(army.morale+(1.5 if r.food>r.population else -4.0),10,100)
			r.food=maxf(0,r.food-army.soldiers.size()*.25)
			for pid in army.soldiers:
				var p:Dictionary=people[pid]
				p.previous=p.tile;p.tile=army.tile;p.activity="Em campanha militar"
				p.training=minf(100,p.training+(2.5 if r.policy=="Defesa" else 1.5))
				if month%3==0:MIL.equip(self,p,r)
		var ra:Dictionary=realms[a];var rb:Dictionary=realms[b]
		if month-rel.since>=96 or ((ra.food<ra.population*.1 or rb.food<rb.population*.1) and month-rel.since>18):
			set_relation(a,b,"Trégua","Desgaste prolongado, escassez ou custos do conflito.");continue
		if month%2!=0:continue
		if found.is_empty():
			set_relation(a,b,"Trégua","Nenhum lado conseguiu manter forças mobilizadas.");continue
		var power_a:float=army_strength(found.get(a,0));var power_b:float=army_strength(found.get(b,0))
		var ready_a:bool=found.has(a) and adjacent(armies[found[a]].target).has(armies[found[a]].tile) and owners[armies[found[a]].target]==b
		var ready_b:bool=found.has(b) and adjacent(armies[found[b]].target).has(armies[found[b]].tile) and owners[armies[found[b]].target]==a
		if not ready_a and not ready_b:continue
		# Defense is valuable; a city with walls requires repeated favorable siege rounds.
		if ready_a:power_b=maxf(.2,power_b)*wall_strength(armies[found[a]].target,b)
		if ready_b:power_a=maxf(.2,power_a)*wall_strength(armies[found[b]].target,a)
		if power_a+power_b<=0:continue
		var winner:int=a if rng.randf()<power_a/(power_a+power_b) else b
		var loser:int=b if winner==a else a
		if (winner==a and not ready_a) or (winner==b and not ready_b):continue
		var w:Dictionary=armies[found[winner]];var tile:int=w.target
		var score:float=maxf(power_a,power_b)/maxf(1,minf(power_a,power_b))
		var lost:=battle_losses(found.get(loser,0),mini(2,maxi(1,int(score*.65))))
		var own_lost:=battle_losses(found.get(winner,0),1 if w.soldiers.size()>2 and rng.randf()<.32 else 0)
		rel.war_losses[loser]=int(rel.war_losses.get(loser,0))+lost
		rel.war_losses[winner]=int(rel.war_losses.get(winner,0))+own_lost
		if not armies.has(w.id):continue
		var siege_key:="%d:%d"%[winner,tile]
		if wall_strength(tile,loser)>1.0 and int(rel.sieges.get(siege_key,0))<1:
			rel.sieges[siege_key]=int(rel.sieges.get(siege_key,0))+1
			add_event("Cerco",realms[winner].name+" cercou uma cidade de "+realms[loser].name,"Muralhas resistiram; será necessária outra vitória para transferir o centro urbano.",[winner,loser])
			continue
		rel.sieges.erase(siege_key)
		w.wins+=1;rel.battles+=1
		var loser_name:String=realms[loser].name
		transfer_tile(tile,winner,loser)
		add_event("Batalha","%s conquistou uma região de %s"%[realms[winner].name,loser_name],"Força equipada, treinamento, moral e defesa: %.1f contra %.1f. Fronteira transferida."%[power_a,power_b],[winner,loser])
		if not realms.has(loser):continue
		if month-rel.since>=24 and rel.battles>=3 and realms[loser].stability<35 and armies.get(found.get(loser,0),{}).get("soldiers",[]).is_empty() and loser!=controlled_id:
			surrender(loser,winner,"Colapso das forças mobilizadas e baixa estabilidade.")

func front_route(start:int,id:int,targets:Array,capital:int)->Dictionary:
	if targets.is_empty():return {}
	var queue:Array=[start];var distance:Dictionary={start:0};var step:Dictionary={start:start};var head:=0
	while head<queue.size():
		var i:int=queue[head];head+=1
		for j in adjacent(i):
			if owners[j]!=id or distance.has(j) or not habitable(j):continue
			distance[j]=distance[i]+1;step[j]=j if i==start else step[i];queue.append(j)
	var best:Dictionary={};var best_score:float=INF
	for target in targets:
		for contact in adjacent(target):
			if not distance.has(contact):continue
			var cost:float=distance[contact]+pos(target).distance_to(pos(capital))*1.8
			if cost<best_score:best_score=cost;best={"target":target,"step":step[contact]}
	return best

func army_strength(aid:int)->float:
	if not armies.has(aid):return 0.0
	return MIL.strength(self,armies[aid])

func battle_losses(aid:int,n:int)->int:
	if not armies.has(aid):return 0
	var lost:=0
	for k in range(mini(n,armies[aid].soldiers.size())):
		if armies[aid].soldiers.is_empty():break
		var roster:Array=armies[aid].soldiers.duplicate()
		roster.sort_custom(func(a,b):return (0 if people[a].gear.armor else -25)+people[a].training < (0 if people[b].gear.armor else -25)+people[b].training)
		kill_person(roster[0],"Perdido durante uma batalha.")
		lost+=1
	if armies[aid].soldiers.is_empty():dissolve_army(aid)
	return lost

func surrender(from:int,to:int,reason:String)->bool:
	if from==to or not realms.has(from) or not realms.has(to) or relation(from,to).status!="Guerra":return false
	add_event("Rendição",realms[from].name+" capitulou perante "+realms[to].name,reason,[from,to])
	annex_realm(from,to)
	changed.emit()
	return true

func transfer_tile(tile:int,to:int,from:int)->void:
	settlement_dirty=true
	if not realms.has(to) or not realms.has(from) or owners[tile]!=from:return
	var old:Dictionary=realms[from]
	var new:Dictionary=realms[to]
	old.tiles.erase(tile);claim(to,tile)
	for a in armies.values():
		if a.realm==from and a.tile==tile:
			a.tile=old.capital if old.capital!=tile else (old.tiles[0] if not old.tiles.is_empty() else tile)
			a.previous=a.tile
	for cid in old.cities.duplicate():
		if cities[cid].tile==tile:
			transfer_city(cid,to,from)
	if old.tiles.is_empty():
		annex_realm(from,to)
		return
	if old.capital==tile:
		old.capital=cities[old.cities[0]].tile if not old.cities.is_empty() else old.tiles[0]
	if old.cities.is_empty():
		# Losing the last settlement ends effective sovereignty.
		annex_realm(from,to)
		return
	recount(from);recount(to)

func transfer_city(cid:int,to:int,from:int)->void:
	var c:Dictionary=cities[cid]
	var source:Dictionary=realms[from]
	var target:Dictionary=realms[to]
	source.cities.erase(cid)
	target.cities.append(cid);c.realm=to;c.unrest=minf(100,c.unrest+34)
	c.history.push_front(date_label()+": transferida de "+source.name+" para "+target.name)
	for pid in c.people.duplicate():
		move_person(pid,to,cid)
		people[pid].loyalty=maxf(5,people[pid].loyalty-22)
	add_event("Conquista",c.name+" passou a "+target.name,"Autoridade mudou de "+source.name+"; cultura, famílias e religião dos habitantes continuam.",[to,from])
	if source.leader not in source.people:POL.succession(self,from)
	recount(from);recount(to)

func annex_realm(from:int,to:int)->void:
	if not realms.has(from) or not realms.has(to) or from==to:return
	var old:Dictionary=realms[from];var new:Dictionary=realms[to]
	var old_name:String=old.name
	for i in old.tiles.duplicate():claim(to,i)
	for cid in old.cities.duplicate():transfer_city(cid,to,from)
	if new.cities.is_empty():add_city(to,new.capital,new.name+" Alta")
	for pid in old.people.duplicate():move_person(pid,to,new.cities[0])
	for aid in armies.keys():
		if armies[aid].realm==from or armies[aid].enemy==from:dissolve_army(aid)
	for resource in RESOURCES:new[resource]+=old[resource]
	for item in MIL.ITEMS:new.arsenal[item]+=old.arsenal[item]
	for key in relations.keys():
		if relations[key].a==from or relations[key].b==from:
			relations[key].status="Encerrada"
	if controlled_id==from:controlled_id=0
	realms.erase(from)
	recount(to)
	add_event("Anexação",old_name+" deixou de existir como reino independente","Último centro político perdido; pessoas, cidades e reservas incorporadas a "+new.name+".",[from,to])

func society_cycle(id:int)->void:
	var r:Dictionary=realms[id]
	var factions:Dictionary={"Lealistas":{"support":0,"members":[],"reason":"Apoio à ordem vigente"},"Reformistas":{"support":0,"members":[],"reason":"Insatisfação com governo, direitos ou economia"},"Separatistas":{"support":0,"members":[],"reason":"Identidade política anterior e baixa lealdade"}}
	for cid in r.cities:
		var c:Dictionary=cities[cid]
		var stress:=0.0
		for pid in c.people:
			var p:Dictionary=people[pid]
			var name: String="Lealistas"
			if p.get("identity",p.origin)!=id and p.loyalty<66:name="Separatistas"
			elif p.mood<55 or (p.ideology!=r.ideology and p.loyalty<62):name="Reformistas"
			factions[name].members.append(pid)
			stress+=100-p.mood+(26 if p.get("identity",p.origin)!=id else 0)
		c.unrest=clampf(lerpf(c.unrest,stress/maxf(1,c.people.size()),0.18),0,100)
	for k in factions:
		factions[k].support=factions[k].members.size()
	r.factions=factions
	for cid in clans:
		# Prestige derives from public roles and wealth, independent of political allegiance.
		var clan:Dictionary=clans[cid]
		if clan.origin!=id:continue
		var prestige:=0.0
		for pid in clan.members:
			if people.has(pid) and people[pid].alive:
				prestige+=sqrt(people[pid].wealth)*0.08
				if people[pid].id==r.leader:prestige+=18
				if people[pid].job=="Sacerdote":prestige+=2.5
		clan.prestige=prestige

func politics_cycle(id:int)->void:
	if not realms.has(id):return
	var r:Dictionary=realms[id]
	if id!=controlled_id:
		var desired: String="Equilibrada"
		var at_war:=false
		for rel in relations.values():
			if rel.status=="Guerra" and id in [rel.a,rel.b]:at_war=true
		if r.food<r.population*1.35:desired="Alimentos"
		elif at_war:desired="Defesa"
		elif r.stability<50:desired="Assistência"
		elif r.stance=="Expansionista" and r.food>r.population*2.0 and r.wood>=24 and r.stability>=55 and not free_frontier(id).is_empty():desired=R.TERRITORIAL_PRIORITY
		elif r.wood>r.population*3:desired="Infraestrutura"
		elif r.food>r.population*2 and R.economy_model(r.economy).trade>1.05:desired="Economia"
		if desired!=r.policy:
			r.policy=desired
			add_event("Governo",r.name+" mudou a prioridade para "+desired,"Decisão autônoma baseada em estoques, conflito, obras e estabilidade.",[id])
	POL.succession(self,id)
	if r.government in ["Democracia","República"] and month-r.last_election>=48:POL.election(self,id)
	if month-r.last_revolt<48 or r.population<18:return
	var separatists:int=int(r.factions.get("Separatistas",{}).get("support",0))
	var reformists:int=int(r.factions.get("Reformistas",{}).get("support",0))
	var unrest:=0.0
	for cid in r.cities:unrest=maxf(unrest,cities[cid].unrest)
	if separatists>=maxi(5,ceili(r.population*.18)) and unrest>43 and rng.randf()<.60:
		start_revolt(id,"Identidade anterior: %d habitantes separatistas e tensão %.0f/100."%[separatists,unrest])
	elif reformists>=maxi(7,ceili(r.population*.33)) and r.stability<51:
		if r.government in ["Democracia","República"] and rng.randf()<.42:POL.reform(self,id)
		elif r.government in ["Ditadura","Governo militar","Monarquia","Teocracia"] and r.legitimacy<45 and rng.randf()<.32 and POL.coup(self,id):pass
		elif unrest>50 and rng.randf()<.40:start_revolt(id,"Crise de legitimidade e oposição reformista (%d pessoas)."%reformists)

func start_revolt(id:int,reason:String="Intervenção do observador")->int:
	if not realms.has(id):return 0
	var old:Dictionary=realms[id]
	if old.population<12 or old.tiles.size()<4:return 0
	var rebellious_city:=0
	var highest:float=-1
	for cid in old.cities:
		if old.cities.size()<=1:break
		if cities[cid].tile==old.capital:continue
		if cities[cid].unrest>highest:
			rebellious_city=cid;highest=cities[cid].unrest
	var pivot:int=old.capital
	if rebellious_city>0:pivot=cities[rebellious_city].tile
	else:
		var candidates:Array=old.tiles.filter(func(x):return x!=old.capital)
		candidates.sort_custom(func(a,b):return pos(a).distance_squared_to(pos(old.capital))>pos(b).distance_squared_to(pos(old.capital)))
		if candidates.is_empty():return 0
		pivot=candidates[0]
	var spec:Dictionary=old.duplicate()
	spec.government="República" if old.government!="República" else "Democracia"
	spec.ideology=POL.opposition_ideology(self,old)
	spec.economy=POL.economy_for(spec.ideology,old.economy)
	if spec.economy==old.economy and int(old.factions.get("Reformistas",{}).get("support",0))>0 and spec.ideology=="Comunismo":spec.economy="Comunismo"
	var origin_name:String=old.name
	if rebellious_city>0:
		var origin_id:int=cities[rebellious_city].origin
		if origin_id!=id:
			origin_name=cities[rebellious_city].name.split(" ")[0]
	var rebel:=make_realm(origin_name+" Livre",spec,pivot)
	var r:Dictionary=realms[rebel]
	r.stability=58.0;r.legitimacy=55.0;r.last_revolt=month
	var target_size:=clampi(ceili(old.tiles.size()*0.30),1,old.tiles.size()-1)
	var queue:Array=[pivot]
	var picked:Array=[]
	while not queue.is_empty() and picked.size()<target_size:
		var i:int=queue.pop_front()
		if owners[i]!=id or i==old.capital or picked.has(i):continue
		picked.append(i)
		for j in adjacent(i):
			if owners[j]==id and not picked.has(j):queue.append(j)
	if picked.is_empty():realms.erase(rebel);return 0
	for i in picked:old.tiles.erase(i);claim(rebel,i)
	for cid in old.cities.duplicate():
		if cities[cid].tile in picked:transfer_city(cid,rebel,id)
	var city:int=0
	if r.cities.is_empty():city=add_city(rebel,pivot,r.name+" Capital")
	else:city=r.cities[0]
	var candidates:Array=old.people.duplicate()
	candidates.sort_custom(func(a,b):return people[a].loyalty<people[b].loyalty)
	var target_pop:=maxi(5,ceili(old.population*0.27))
	for p in candidates:
		if r.people.size()>=target_pop:break
		if old.people.size()<=4:break
		if p==old.leader:continue
		move_person(p,rebel,city)
		people[p].loyalty=62
		people[p].identity=rebel
	var fractions:float=clampf(float(r.people.size())/maxf(1,old.people.size()+r.people.size()),0.1,0.55)
	for resource in RESOURCES:
		var share:float=old[resource]*fractions
		old[resource]-=share;r[resource]=share
	for item in MIL.ITEMS:
		var share:int=floori(old.arsenal[item]*fractions)
		old.arsenal[item]-=share;r.arsenal[item]=share
	for pid in r.people:people[pid].identity=rebel
	r.leader=choose_leader(rebel)
	if r.leader>0:r.leader_history=[{"month":month,"person":r.leader,"reason":"Revolução"}]
	old.last_revolt=month;old.legitimacy=maxf(0,old.legitimacy-12)
	recount(rebel);recount(id)
	add_event("Revolução",r.name+" declarou independência de "+old.name,reason+"; nova liderança, população e fronteira foram criadas. Governo: "+r.government+"; economia: "+r.economy+".",[id,rebel],[r.leader])
	declare_war(rebel,id,reason,true)
	changed.emit()
	return rebel

func set_policy(id:int,policy:String,tax:float)->void:
	if not realms.has(id) or controlled_id!=id:return
	var r:Dictionary=realms[id]
	r.policy=policy if policy in R.BUDGETS else "Equilibrada"
	r.tax=clampf(tax,0,0.4)
	add_event("Governo",r.name+" alterou suas políticas","Prioridade: %s; tributo: %.0f%%."%[r.policy,r.tax*100],[id])
	changed.emit()

func set_profile(id:int,spec:Dictionary)->void:
	if not realms.has(id) or (controlled_id!=0 and controlled_id!=id):return
	var r:Dictionary=realms[id]
	var old_name:String=r.name
	var old_gov:String=r.government
	for key in ["government","ideology","religion","religious_policy","stance"]:r[key]=str(spec.get(key,r[key])).strip_edges().left(40)
	r.economy=R.economy_name(str(spec.get("economy",r.economy)))
	if str(spec.get("recruitment",r.recruitment)) in R.RECRUITMENT:r.recruitment=spec.get("recruitment",r.recruitment)
	var name:String=str(spec.get("name",r.name)).strip_edges().left(40)
	if not name.is_empty() and name!=old_name:
		r.name=name
		add_event("Intervenção",old_name+" agora se chama "+name,"Nome alterado pelo jogador.",[id])
	if old_gov!=r.government:r.last_election=month

	add_event("Intervenção","Perfil de "+r.name+" foi alterado","Regime %s; economia %s; ideologia %s; religião %s (%s); postura %s. As crenças individuais não foram substituídas."%[r.government,r.economy,r.ideology,r.religion,r.religious_policy,r.stance],[id])
	changed.emit()

func save_to(path:String)->Error:
	get_settlements()
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return FileAccess.get_open_error()
	f.store_var({"version":3,"seed":seed_value,"month":month,"terrain":terrain,"owners":owners,"realms":realms,"people":people,"cities":cities,"clans":clans,"relations":relations,"armies":armies,"chronicle":chronicle,"next_id":next_id,"next_person":next_person,"next_city":next_city,"next_clan":next_clan,"next_army":next_army,"controlled_id":controlled_id,"rng_state":rng.state})
	return OK
func load_from(path:String)->Error:
	if not FileAccess.file_exists(path):return ERR_FILE_NOT_FOUND
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return FileAccess.get_open_error()
	var d=f.get_var(false)
	if not d is Dictionary or d.get("version") not in [2,3]:return ERR_FILE_UNRECOGNIZED
	if not d.get("terrain") is Array or not d.get("owners") is Array or d.terrain.size()!=WIDTH*HEIGHT or d.owners.size()!=WIDTH*HEIGHT:return ERR_FILE_CORRUPT
	for k in ["realms","people","cities","clans","relations","armies"]:
		if not d.get(k) is Dictionary:return ERR_FILE_CORRUPT
	if not d.get("chronicle") is Array:return ERR_FILE_CORRUPT
	for k in ["seed","month","next_id","next_person","next_city","next_clan","next_army","controlled_id","rng_state"]:
		if not d.has(k):return ERR_FILE_CORRUPT
	seed_value=d.seed;month=d.month;terrain=d.terrain;owners=d.owners;realms=d.realms;people=d.people;cities=d.cities;clans=d.clans;relations=d.relations;armies=d.armies;chronicle=d.chronicle
	next_id=d.next_id;next_person=d.next_person;next_city=d.next_city;next_clan=d.next_clan;next_army=d.next_army;controlled_id=d.controlled_id
	rng.seed=seed_value;rng.state=d.rng_state
	for r in realms.values():init_realm_fields(r,false)
	for c in cities.values():
		for kind in R.BUILDINGS:
			if not c.buildings.has(kind):c.buildings[kind]=0
	for p in people.values():init_person_fields(p)
	for rel in relations.values():
		if not rel.has("war_losses"):rel.war_losses={}
		if not rel.has("sieges"):rel.sieges={}
		if not rel.has("trade_detail"):rel.trade_detail=""
	changed.emit()
	return OK

const RESOURCES:=["food","wood","stone","iron","tools","gold"]
const RESOURCE_NAMES:={"food":"Alimentos","wood":"Madeira","stone":"Pedra","iron":"Ferro","tools":"Ferramentas","gold":"Moedas"}

func init_realm_fields(r:Dictionary,fresh:bool)->void:
	var defaults:Dictionary={"iron":4.0 if fresh else 0.0,"arsenal":MIL.stock(),"forge_progress":0.0,"last_forged":{},"domestic_trade":0.0,"avg_wealth":5.0,"wealth_gap":0.0,"support":70.0,"recruitment":"Obrigatório" if r.government in ["Governo militar","Ditadura"] else "Voluntário","leader_since":r.get("founded",month),"leader_history":[],"election":{}}
	for key in defaults:
		if not r.has(key):r[key]=defaults[key]
	r.economy=R.economy_name(r.economy)
	for item in MIL.ITEMS:
		if not r.arsenal.has(item):r.arsenal[item]=0
	if fresh:
		r.arsenal.Lança=2;r.arsenal.Escudo=1;r.arsenal.Arco=1
	elif r.leader_history.is_empty() and r.leader>0:r.leader_history=[{"month":r.leader_since,"person":r.leader,"reason":"Governo anterior ao novo sistema"}]

func init_person_fields(p:Dictionary)->void:
	if not p.has("gear"):p.gear=MIL.empty_gear()
	if not p.has("training"):p.training=24.0 if p.job=="Soldado" else 4.0
	if not p.has("civil_job"):p.civil_job=p.job if p.army==0 else "Agricultor"

func trade_pair(a:Dictionary,b:Dictionary,rel:Dictionary,factor:float)->void:
	# Real surplus sold for coins; do not merely mint exports or transfer a starving kingdom's food.
	var parts:PackedStringArray=[]
	var total:=0.0
	for resource in ["food","wood","stone","iron","tools"]:
		var desired:float=2.5 if resource=="food" else .28 if resource=="wood" else .18 if resource=="stone" else .12
		var giver:Dictionary=a if a[resource]/maxf(1,a.population)>b[resource]/maxf(1,b.population) else b
		var receiver:Dictionary=b if giver.id==a.id else a
		var surplus:float=maxf(0,giver[resource]-giver.population*desired)
		var need:float=maxf(0,receiver.population*desired-receiver[resource])
		var price:float=.7 if resource=="food" else 1.2 if resource=="iron" or resource=="tools" else .9
		var units:float=minf(minf(surplus*.20,need),receiver.gold/price*.20)*factor
		units=minf(units,minf(surplus,receiver.gold/price))
		if units<.15:continue
		giver[resource]-=units;receiver[resource]+=units;giver.gold+=units*price;receiver.gold-=units*price
		giver.trade_income+=units*price;total+=units*price
		parts.append("%s → %s: %.1f %s"%[giver.name,receiver.name,units,RESOURCE_NAMES[resource]])
	rel.trade=total;rel.trade_detail="; ".join(parts)
	if total>0 and month%6==0:add_event("Comércio",a.name+" negociou com "+b.name,rel.trade_detail,[a.id,b.id])

func add_colonists(id:int,count:int,city:int=0)->int:
	if controlled_id!=0 or not realms.has(id):return 0
	var r:Dictionary=realms[id]
	if r.cities.is_empty():return 0
	if city not in r.cities:city=r.cities[0]
	var actual:=mini(clampi(count,1,80),mini(MAX_LIVE-live_count(),MAX_REALM-r.people.size()))
	if actual<=0:return 0
	var family:=0
	for i in range(actual):
		if i%5==0:family=add_clan(id)
		spawn_person(id,city,family,rng.randi_range(18,42)*12,0,0)
	recount(id)
	add_event("Intervenção","%d habitantes chegaram a %s"%[actual,r.name],"Novos moradores criados pelo observador; recursos e casas não foram inventados.",[id])
	changed.emit()
	return actual

func grant_resources(id:int,resource:String,amount:int)->bool:
	if controlled_id!=0 or not realms.has(id) or resource not in RESOURCES or amount<=0:return false
	realms[id][resource]+=clampi(amount,1,1000)
	add_event("Intervenção",realms[id].name+" recebeu uma dádiva","%d de %s concedidos pelo observador."%[clampi(amount,1,1000),RESOURCE_NAMES[resource]],[id])
	changed.emit();return true

func bless_person(pid:int)->bool:
	if controlled_id!=0 or not people.has(pid) or not people[pid].alive:return false
	var p:Dictionary=people[pid]
	p.health=100.0;p.hunger=0.0;p.rest=100.0;p.mood=minf(100,p.mood+25);p.wealth+=20
	memory(p,"Recebeu uma bênção do observador.")
	add_event("Intervenção",p.name+" recebeu uma bênção","Saúde restaurada, fome removida, satisfação e riqueza aumentadas.",[p.realm],[pid])
	changed.emit();return true

func appoint_leader(id:int,pid:int)->bool:
	if controlled_id!=0 or not POL.appoint(self,id,pid,"Indicação do observador.","Intervenção"):return false
	realms[id].last_election=month
	changed.emit();return true

func grant_land(id:int,tile:int)->bool:
	if controlled_id!=0 or not realms.has(id) or tile not in free_frontier(id):return false
	claim(id,tile);recount(id)
	add_event("Intervenção",realms[id].name+" recebeu uma região livre","Expansão manual na fronteira, sem tirar terra de outro reino.",[id])
	changed.emit();return true
