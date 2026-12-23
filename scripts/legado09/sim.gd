extends RefCounted
## Simulação diária independente da interface. Cada morador e obra tem identidade persistente.
const MAP := Vector2i(64, 48)
const ITEMS := {"Curral":{"wood":28,"stone":4,"gold":5,"work":15,"size":Vector2i(4,4)},"Horta":{"wood":8,"stone":0,"gold":2,"work":8,"size":Vector2i(3,3)},"Poço":{"wood":14,"stone":28,"gold":6,"work":16,"size":Vector2i(2,2)},"Enfermaria":{"wood":32,"stone":18,"gold":12,"work":24,"size":Vector2i(3,3)},"Casa":{"wood":36,"stone":12,"gold":8,"work":18,"size":Vector2i(3,3)},"Lavoura":{"wood":12,"stone":0,"gold":4,"work":10,"size":Vector2i(4,3)},"Serraria":{"wood":24,"stone":10,"gold":8,"work":16,"size":Vector2i(3,3)},"Pedreira":{"wood":14,"stone":4,"gold":6,"work":14,"size":Vector2i(3,3)},"Armazém":{"wood":38,"stone":20,"gold":10,"work":20,"size":Vector2i(3,3)},"Igreja":{"wood":65,"stone":80,"gold":32,"work":48,"size":Vector2i(4,4)},"Quartel":{"wood":60,"stone":35,"gold":24,"work":36,"size":Vector2i(4,3)},"Ferraria":{"wood":35,"stone":38,"gold":18,"work":28,"size":Vector2i(3,3)},"Muralha":{"wood":3,"stone":8,"gold":1,"work":4,"size":Vector2i(1,1)},"Mercado":{"wood":30,"stone":18,"gold":12,"work":18,"size":Vector2i(3,3)}}
const ROLES := ["Agricultor","Lenhador","Pedreiro","Construtor","Artesão","Soldado","Servo","Clérigo","Caçador","Pastor","Coletor","Curandeiro"]
const FIRST := ["Afonso","Beatriz","Martim","Leonor","Duarte","Inês","Tomás","Helena","Artur","Isabel","Rodrigo","Catarina","Gonçalo","Madalena","Fernando","Clara","Lourenço","Teresa","Hugo","Alice","Vicente","Sofia","Diogo","Ana","Mateus","Rosa","Nuno","Maria"]
const FAMILY := ["Valença","Monteiro","Ribeiro","Almeida","Campos","Moura","Sousa","Faria"]
const TRAITS := ["Leal","Ambicioso","Trabalhador","Devoto","Prudente","Corajoso","Reservado","Generoso"]
const SAVE_PATH := "user://genesis_legado_v09.dat"
var rng := RandomNumberGenerator.new()
var day := 1
var people: Array = []
var buildings: Array = []
var realms: Array = []
var stock := {"food":65.0,"wood":110.0,"stone":75.0,"gold":115.0,"arms":4.0,"wool":0.0}
var log_entries: Array[String] = []
var ruler := 0
var heir := -1
var legitimacy := 76.0
var morale := 76.0
var tax := 10
var expanse := 1
var events: Array = []
var next_person := 0
var next_building := 0
var last_food_net := 0.0
var lost := false
var warning_sent := false
var crisis_day := -1
var mission := 0
var milestone: Array = []
var completed_orders := 0
var policy := "Equilíbrio"
var seed_value := 667
var advisor := -1
const STEPS_PER_DAY := 48
const MAX_POP := 64
const SQUARE := Vector2(1240,1045)
const ANIMAL_TYPES := {"Ovelha":{"food":9,"tame":true,"speed":7.0},"Vaca":{"food":18,"tame":true,"speed":6.0},"Galinha":{"food":4,"tame":true,"speed":9.0},"Cervo":{"food":12,"tame":false,"speed":15.0},"Javali":{"food":14,"tame":false,"speed":10.0},"Lebre":{"food":5,"tame":false,"speed":18.0}}
var animals:Array=[]
var next_animal:=0
var goals:Array=[]
var water_alert:=false
var season_weather:="Céu limpo"
var weather_days:=0
var trade_cooldown:=0
var frontier:Dictionary={}
var encounter_day:=18
var nav:AStarGrid2D
var path_revision:=0
var nav_paths:Dictionary={}

var tick := 0
var nodes: Array = []
var daily_food := 0.0
var last_birth := -120
var metrics := {"wood":0,"stone":0,"food":0,"hauls":0,"build_hauls":0,"births":0}


func _init(seed_number := 667):
	reset(seed_number)

func reset(seed_number: int) -> void:
	seed_value=seed_number; rng.seed=seed_number
	day=1; last_food_net=0.0; ruler=0; heir=-1; advisor=-1; legitimacy=76; morale=76; tax=10; expanse=1; events=[]; next_person=0; next_building=0; lost=false; warning_sent=false; crisis_day=-1; mission=0; milestone=[]; completed_orders=0; policy="Equilíbrio"
	stock={"food":65.0,"wood":110.0,"stone":75.0,"gold":115.0,"arms":4.0,"wool":0.0}; people=[]; buildings=[]; log_entries=[]
	tick=0; daily_food=0; last_birth=-120
	metrics={"wood":0,"stone":0,"food":0,"hauls":0,"build_hauls":0,"births":0}
	nodes=[];animals=[];next_animal=0;goals=[];water_alert=false;season_weather="Céu limpo";weather_days=0;trade_cooldown=0;encounter_day=18;nav_paths.clear()
	frontier={"due":rng.randi_range(3,6),"last":"","raid":{},"letters":[],"support":0}
	var initial = [["Solar",14,10,4,3],["Casa",8,9,3,3],["Casa",8,13,3,3],["Casa",13,15,3,3],["Lavoura",3,6,4,3],["Lavoura",8,4,4,3],["Armazém",12,5,3,3],["Curral",19,12,4,4]]
	for b in initial: add_building(b[0],Vector2i(b[1]+15,b[2]+12),Vector2i(b[3],b[4]),true)
	var roles=["Governante","Agricultor","Lenhador","Agricultor","Pedreiro","Agricultor","Construtor","Agricultor","Lenhador","Pastor"]
	for i in range(10):
		var p=make_person(FIRST[i],i,float(30 if i==0 else rng.randi_range(19,35)),roles[i],0 if i==0 else 1+int((i-1)/3.0))
		p.sex="M" if i%2==0 else "F"
		people.append(p)
	for i in range(34):
		var x=17+i%3 if i<18 else 35+(i%6)
		var y=15+int(i/3.0) if i<18 else 14+int((i-18)/6.0)
		if not blocked(Vector2i(x,y),Vector2i.ONE):add_node("wood",Vector2i(x,y),90)
	for i in range(18):
		add_node("stone",Vector2i(37+i%6,28+int(i/6.0)*2),130)
	# Clusters of harvestable woodland, rocky hills and forage on the larger estate.
	for i in range(230):
		var center=[Vector2i(9,8),Vector2i(10,33),Vector2i(44,8),Vector2i(43,37),Vector2i(23,39)][i%5]
		var tile:Vector2i=center+Vector2i(rng.randi_range(-6,6),rng.randi_range(-5,5))
		if not blocked(tile,Vector2i.ONE):add_node("wood",tile,rng.randi_range(65,120))
	for i in range(85):
		var tile=Vector2i(rng.randi_range(44,57),rng.randi_range(17,38))
		if not blocked(tile,Vector2i.ONE):add_node("stone",tile,rng.randi_range(75,150))
	for i in range(50):
		var tile=Vector2i(rng.randi_range(12,51),rng.randi_range(6,39))
		if not blocked(tile,Vector2i.ONE):add_node("food",tile,18)
	for i in range(30):
		var species=["Ovelha","Vaca","Galinha","Cervo","Javali","Lebre"][i%6]
		var home=SQUARE+Vector2(rng.randf_range(-490,650),rng.randf_range(-440,430))
		add_animal(species,free_animal_pos(home),false)
	# Small foundational herd, visible near the square. A pen keeps it together.
	for i in range(3):add_animal("Ovelha",pen_center()+Vector2(i*23-25,0),true)
	add_animal("Galinha",pen_center()+Vector2(-35,32),true)
	rebuild_nav()
	goals=[{"id":"hunt","label":"Primeira caça","reward":15},{"id":"tame","label":"Domestique um animal","reward":20},{"id":"house","label":"Construa uma quarta casa","reward":25},{"id":"well","label":"Construa um poço","reward":25},{"id":"church","label":"Erga uma igreja","reward":40},{"id":"heir","label":"Designe um herdeiro","reward":40}]
	realms=[{"name":"Várdena","title":"Reino de Várdena","pop":960,"army":126,"relation":-26,"treaty":"Rival","color":"#9d695c","pos":Vector2(0.76,0.22),"gold":840,"demand":0}, {"name":"Eldamar","title":"Ducado de Eldamar","pop":410,"army":55,"relation":15,"treaty":"Neutro","color":"#698e9a","pos":Vector2(0.25,0.20),"gold":430,"demand":0}, {"name":"Monteluz","title":"Condado de Monteluz","pop":210,"army":27,"relation":35,"treaty":"Neutro","color":"#c0a260","pos":Vector2(0.77,0.77),"gold":290,"demand":0}, {"name":"Ilhas de Sal","title":"Liga das Ilhas de Sal","pop":580,"army":38,"relation":8,"treaty":"Neutro","color":"#8e849e","pos":Vector2(0.23,0.76),"gold":550,"demand":0}]
	add_log("Nasce o senhorio de Vale de Auren. Afonso de Valença governa dez fundadores.")
	add_log("Primeiro desafio: distribuir tarefas, sustentar dez pessoas e iniciar uma dinastia.")

func make_person(n: String,fam:int,age:float,role:String,home:int)->Dictionary:
	var id=next_person; next_person+=1
	var h=building(home)
	var pos=door(h)+Vector2((id%3-1)*20, 12+int(id%2)*12)
	return {"id":id,"sex":"M","pos":pos,"goal":pos,"state":"Disponível","target":-1,"work":0,"cargo_kind":"","cargo":0,"cargo_site":-1,"fatigue":0.0,"social":20.0,"bonds":{},"pregnancy":-1,"last_child":-120,"name":n+" "+FAMILY[fam%FAMILY.size()],"family":fam,"age":age,"role":role,"home":home,"trait":TRAITS[rng.randi_range(0,TRAITS.size()-1)],"loyalty":float(rng.randi_range(64,93)),"health":100.0,"hunger":0.0,"skill":rng.randi_range(2,8),"partner":-1,"parents":[],"children":[],"faith":"Cristã","alive":true,"training":0.0,"equipped":false,"hair":rng.randi_range(0,4),"skin":rng.randi_range(0,3),"ambition":"Proteger sua família" if fam%3==0 else ("Prosperar no ofício" if fam%3==1 else "Ganhar influência")}

func add_building(kind:String, tile:Vector2i, footprint:Vector2i, built:bool)->Dictionary:
	var required:float = 1.0 if built else ITEMS[kind].work
	var b={"id":next_building,"kind":kind,"tile":tile,"size":footprint,"progress":required if built else 0.0,"required":required,"built":built,"priority":false,"materials":{"wood":0,"stone":0},"reserved":{"wood":0,"stone":0}}
	next_building+=1; buildings.append(b); return b

func add_log(s:String)->void:
	log_entries.push_front("Dia %d · %s" % [day,s])
	if log_entries.size()>150:log_entries.resize(150)

func living()->Array:
	return people.filter(func(p): return p.alive)
func person(id:int)->Dictionary:
	for p in people:
		if p.id==id:return p
	return {}
func building(id:int)->Dictionary:
	for b in buildings:
		if b.id==id:return b
	return {}
func count_build(kind:String)->int:
	return buildings.filter(func(b):return b.kind==kind and b.built).size()
func count_role(role:String)->int:
	return living().filter(func(p):return p.role==role).size()
func season()->String:
	return ["Primavera","Verão","Outono","Inverno"][int((day-1)/30.0)%4]
func year()->int:
	return 1+int((day-1)/120.0)
func home_capacity()->int:
	return count_build("Casa")*4+2
func cost_text(kind:String)->String:
	var c=ITEMS[kind]; return "%d madeira · %d pedra · %d moedas" % [c.wood,c.stone,c.gold]
func can_afford(kind:String)->bool:
	var c=ITEMS[kind]; return stock.wood>=c.wood and stock.stone>=c.stone and stock.gold>=c.gold
func blocked(tile:Vector2i, footprint:Vector2i)->bool:
	var r=Rect2i(tile,footprint)
	if tile.x<1 or tile.y<1 or r.end.x>MAP.x-1 or r.end.y>MAP.y-1:return true
	if r.end.x>59:return true # margem do rio
	for node in nodes:
		if node.amount>0 and r.has_point(node.tile):return true
	for b in buildings:
		if r.intersects(Rect2i(b.tile,b.size)):return true
	return false
func order(kind:String,tile:Vector2i)->String:
	if not ITEMS.has(kind):return "Projeto desconhecido."
	if blocked(tile,ITEMS[kind].size):return "Escolha terreno livre, fora do rio."
	if not can_afford(kind):return "Materiais insuficientes: "+cost_text(kind)
	var c=ITEMS[kind]
	for key in ["wood","stone","gold"]:stock[key]-=c[key]
	var site=add_building(kind,tile,c.size,false)
	site.reserved={"wood":c.wood,"stone":c.stone}
	completed_orders+=1
	add_log("Obra autorizada: "+kind+". Materiais reservados no armazém. Construtores transportarão as cargas.")
	return "Obra autorizada. Designe um construtor para transportar e executar."
func set_role(id:int,role:String)->String:
	var p=person(id)
	if p.is_empty() or not p.alive or p.age<18 or id==ruler:return "Este habitante não pode receber essa ordem."
	if not ROLES.has(role):return "Ofício inválido."
	if p.role==role:return "Ofício mantido."
	if role=="Soldado" and not p.equipped:
		if stock.arms<1:return "Não há armas disponíveis. Construa uma ferraria ou negocie."
		stock.arms-=1; p.equipped=true; p.training=0.0
	if role!="Soldado" and p.equipped:stock.arms+=1; p.equipped=false
	p.role=role; p.target=-1; p.work=0; completed_orders+=1; add_log(p.name+" agora serve como "+role.to_lower()+"."); return "Ordem registrada."
func work_target(p:Dictionary)->Dictionary:
	if p.role in ["Lenhador","Pedreiro","Coletor","Caçador","Pastor"]:return {}
	var candidates=job_buildings(p)
	if candidates.is_empty():return {}
	for b in candidates:
		if b.id==p.target:return b
	return candidates[0] if p.role=="Construtor" else candidates[p.id%candidates.size()]

func job_buildings(p:Dictionary)->Array:
	if p.role=="Construtor":
		var queue=buildings.filter(func(b):return not b.built)
		queue.sort_custom(func(a,b):return a.priority and not b.priority)
		return queue
	var kinds={"Agricultor":"Lavoura","Artesão":"Ferraria","Soldado":"Quartel","Clérigo":"Igreja","Curandeiro":"Enfermaria","Servo":"Armazém","Governante":"Solar"}
	return buildings.filter(func(b):return b.built and (b.kind==kinds.get(p.role,"Casa") or (p.role=="Agricultor" and b.kind=="Horta")))
func door(b:Dictionary)->Vector2:
	if b.is_empty():return SQUARE
	return Vector2(b.tile)*40+Vector2(b.size)*40*Vector2(.5,1.0)+Vector2(0,8)
func depot()->Vector2:
	for b in buildings:
		if b.built and b.kind=="Armazém":return door(b)
	return door(buildings[0])
func add_node(kind:String,tile:Vector2i,amount:int):
	nodes.append({"id":nodes.size(),"kind":kind,"tile":tile,"pos":Vector2(tile)*40+Vector2(20,20),"amount":amount})
func node_by_id(id:int)->Dictionary:
	if id<0 or id>=nodes.size():return {}
	return nodes[id]
func assign_target(id:int,role:String,target_id:int)->String:
	var p=person(id)
	if p.is_empty() or not p.alive or p.age<18 or id==ruler:return "Somente adultos trabalhadores recebem ordens."
	if role in ["Caçador","Pastor"]:
		var a=animal(target_id)
		if a.is_empty() or not a.alive or a.domestic:return "Selecione um animal selvagem."
		if role=="Pastor" and (not ANIMAL_TYPES[a.kind].tame or count_build("Curral")==0):return "É necessário um curral e uma espécie domesticável."
	elif role in ["Lenhador","Pedreiro","Coletor"]:
		var n=node_by_id(target_id)
		if n.is_empty() or n.amount<=0 or n.kind!=({"Lenhador":"wood","Pedreiro":"stone","Coletor":"food"}[role]):return "Selecione um recurso disponível do tipo correto."
	else:
		var b=building(target_id)
		if b.is_empty() or (role=="Agricultor" and (not b.built or b.kind not in ["Lavoura","Horta"])) or (role=="Construtor" and b.built):return "Alvo inválido para esta tarefa."
	set_role(id,role)
	p.target=target_id;p.work=0
	add_log(p.name+" recebeu uma ordem de "+role.to_lower()+".")
	return "Ordem registrada. O trabalhador se deslocará até o alvo."
func rebuild_nav():
	nav=AStarGrid2D.new()
	nav.region=Rect2i(1,1,58,MAP.y-2)
	nav.cell_size=Vector2(40,40)
	nav.offset=Vector2(20,20)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for b in buildings:
		if not b.built or b.kind in ["Lavoura","Horta","Curral"]:continue
		for x in range(b.tile.x,b.tile.x+b.size.x):
			for y in range(b.tile.y,b.tile.y+b.size.y):
				var tile=Vector2i(x,y)
				if nav.region.has_point(tile):nav.set_point_solid(tile,true)
	path_revision+=1;nav_paths.clear()
func move_to(p:Dictionary,dest:Vector2,state:String)->bool:
	p.goal=dest;p.state=state
	if nav==null:rebuild_nav()
	var start=Vector2i((p.pos/40).floor())
	var end=Vector2i((dest/40).floor())
	# Citizens already in a footprint can exit it; actual doors and fields are open.
	if not nav.region.has_point(start) or not nav.region.has_point(end) or nav.is_point_solid(start) or nav.is_point_solid(end):
		p.pos=p.pos.move_toward(dest,36.0)
		return p.pos.distance_to(dest)<0.01
	var cache:Dictionary=nav_paths.get(p.id,{})
	if cache.is_empty() or cache.get("end")!=end:
		var route=nav.get_point_path(start,end)
		cache={"end":end,"route":route,"index":1}
		nav_paths[p.id]=cache
	if cache.route.is_empty():
		p.state="Sem caminho";return false
	var remaining:=36.0
	while remaining>0.01:
		var waypoint:Vector2=dest if cache.index>=cache.route.size()-1 else cache.route[cache.index]
		var before:Vector2=p.pos
		p.pos=p.pos.move_toward(waypoint,remaining)
		remaining-=before.distance_to(p.pos)
		if p.pos.distance_to(waypoint)>0.01:break
		if cache.index>=cache.route.size()-1:return p.pos.distance_to(dest)<0.01
		cache.index+=1
	return p.pos.distance_to(dest)<0.01
func carry(p:Dictionary,kind:String,amount:int,site:=-1):
	p.cargo_kind=kind;p.cargo=amount;p.cargo_site=site;p.work=0
func deliver(p:Dictionary):
	if p.cargo<=0:return
	if p.cargo_site>=0:
		var site=building(p.cargo_site)
		if not site.is_empty():
			if not move_to(p,door(site),"Levando material à obra"):return
			site.materials[p.cargo_kind]+=p.cargo;metrics.build_hauls+=1
		else:
			if not move_to(p,depot(),"Devolvendo material"):return
			stock[p.cargo_kind]+=p.cargo
	else:
		if not move_to(p,depot(),"Transportando "+resource_name(p.cargo_kind)):return
		stock[p.cargo_kind]+=p.cargo;metrics[p.cargo_kind]=metrics.get(p.cargo_kind,0)+p.cargo;metrics.hauls+=1
		if p.cargo_kind=="food":daily_food+=p.cargo
	p.cargo=0;p.cargo_kind="";p.cargo_site=-1
func resource_name(k:String)->String:
	return {"food":"alimentos","wood":"madeira","stone":"pedra","wool":"lã"}.get(k,k)
func resource_target(p:Dictionary)->Dictionary:
	var kind:String={"Lenhador":"wood","Pedreiro":"stone","Coletor":"food"}[p.role]
	var n=node_by_id(p.target)
	if not n.is_empty() and n.kind==kind and n.amount>0:return n
	var choices=nodes.filter(func(q):return q.kind==kind and q.amount>0)
	if choices.is_empty():return {}
	choices.sort_custom(func(a,b):return p.pos.distance_squared_to(a.pos)<p.pos.distance_squared_to(b.pos))
	p.target=choices[0].id
	return choices[0]
func advance_tick()->void:
	if lost or not events.is_empty():return
	tick+=1
	advance_raid()
	for a in animals:
		if a.alive:animal_tick(a)
	for p in living():worker_tick(p)
	if tick>=STEPS_PER_DAY:
		tick=0;finish_day()
func step()->void:
	if lost or not events.is_empty():return
	var initial=day
	while day==initial and not lost and events.is_empty():advance_tick()
func worker_tick(p:Dictionary):
	p.hunger=minf(100,p.hunger+0.7)
	p.fatigue=minf(100,p.fatigue+0.65)
	p.social=minf(100,p.social+0.35)
	if p.cargo>0:
		deliver(p);return
	if p.hunger>=32 and stock.food>=0.5:
		if move_to(p,depot(),"Buscando refeição"):
			stock.food-=0.5;p.hunger=maxf(0,p.hunger-43);daily_food-=0.5
		return
	if p.fatigue>=65:
		if move_to(p,door(building(p.home)),"Descansando"):
			p.fatigue=maxf(0,p.fatigue-45)
		return
	if p.age<18 or p.id==ruler or p.role=="Servo" or (tick>40 and p.social>20):
		var square=SQUARE+Vector2((p.id%5-2)*20,(int(p.id/5.0)%5-2)*18)
		if move_to(p,square,"Convivendo"):
			p.social=maxf(0,p.social-3)
			for q in living():
				if q.id!=p.id and q.pos.distance_to(p.pos)<65:
					p.bonds[q.id]=minf(100,p.bonds.get(q.id,0.0)+0.6)
		return
	if p.role in ["Caçador","Pastor"]:
		animal_work(p);return
	if p.role in ["Lenhador","Pedreiro","Coletor"]:
		var n=resource_target(p)
		if n.is_empty():p.state="Sem recursos disponíveis";return
		if move_to(p,n.pos,"Indo à coleta"):
			p.state={"wood":"Cortando madeira","stone":"Extraindo pedra","food":"Colhendo frutos"}[n.kind]
			p.work+=1
			if p.work>=4:
				var amount=mini(5 if n.kind=="food" else 10,n.amount);n.amount-=amount;carry(p,n.kind,amount)
		return
	var b=work_target(p)
	if b.is_empty():p.state="Aguardando trabalho";return
	if p.role=="Agricultor":
		if stock.food>=maxf(80,living().size()*12):
			move_to(p,door(b),"Cuidando da lavoura · estoque suficiente");return
		var dest=Vector2(b.tile)*40+Vector2(24+(p.id%4)*29,32+(p.id%2)*35)
		if move_to(p,dest,"Indo à lavoura"):
			p.state="Cultivando";p.work+=1
			if p.work>=7:
				var amount=int({"Primavera":3,"Verão":4,"Outono":5,"Inverno":2}[season()])
				if policy=="Abastecimento":amount+=1
				if season_weather=="Chuva":amount+=1
				if season_weather=="Seca" and count_build("Poço")==0:amount=maxi(1,amount-2)
				carry(p,"food",amount)
	elif p.role=="Construtor":
		for k in ["wood","stone"]:
			if b.reserved[k]>0:
				if move_to(p,depot(),"Buscando material reservado"):
					var amount=mini(12,b.reserved[k]);b.reserved[k]-=amount;carry(p,k,amount,b.id)
				return
		for k in ["wood","stone"]:
			if b.materials[k]<ITEMS[b.kind][k]:p.state="Esperando entrega à obra";return
		if move_to(p,door(b),"Indo à obra"):
			p.state="Construindo";b.progress=minf(b.required,b.progress+(1.25 if policy=="Obras" else 1.0))
			if b.progress>=b.required:
				b.built=true;rebuild_nav();p.target=-1;add_log("Obra concluída: "+b.kind+".")
				if b.kind=="Casa":allocate_homes()
				if b.kind=="Igreja":morale=minf(100,morale+8);legitimacy=minf(100,legitimacy+6)
	elif p.role=="Curandeiro":
		var sick=living().filter(func(q):return q.health<98 and q.id!=p.id)
		if sick.is_empty():move_to(p,door(b),"Aguardando pacientes")
		else:
			var patient:Dictionary=sick[0]
			if move_to(p,patient.pos,"Cuidando de "+patient.name):
				patient.health=minf(100,patient.health+1.8)
	else:move_to(p,door(b),"Exercendo ofício")
func allocate_homes():
	for p in living():
		var home=building(p.home)
		if not home.is_empty() and living().filter(func(q):return q.home==p.home).size()<= (2 if home.kind=="Solar" else 4):continue
		for b in buildings:
			if b.built and b.kind=="Casa" and living().filter(func(q):return q.home==b.id).size()<4:
				p.home=b.id;break
func power()->float:
	var value:=0.0
	for p in living():
		if p.role=="Soldado" and p.equipped:value+=(2+p.training/18.0)*p.health/100.0
	return value+count_build("Muralha")*0.8+count_build("Quartel")*4.0
func food_days()->float:
	return stock.food/maxf(1,living().size()*0.5)
func target()->String:
	if count_build("Poço")==0 and day>=12:return "Construa um poço para proteger as lavouras da seca."
	if stock.food<living().size()*8:return "Garanta reservas: mande agricultores trabalhar."
	if count_build("Casa")<4:return "Amplie o povoado: construa uma casa."
	if count_build("Igreja")<1:return "Fortaleça a comunidade: conclua a primeira igreja."
	if count_build("Quartel")<1 or count_role("Soldado")<4:return "Prepare a defesa: conclua um quartel e recrute quatro soldados."
	if not realms.any(func(r):return r.treaty=="Aliança"):return "Garanta um aliado: conquiste a confiança de um reino."
	if expanse<2:return "Estabeleça um segundo domínio no mapa regional."
	return "Preserve a independência e deixe um sucessor legítimo."
func finish_day()->void:
	day+=1
	frontier_day()
	animal_day()
	quest_day()
	if trade_cooldown>0:trade_cooldown-=1
	weather_days-=1
	if weather_days<=0:
		season_weather=["Céu limpo","Chuva","Céu limpo","Seca"][rng.randi_range(0,3)]
		weather_days=rng.randi_range(5,12)
	if day==encounter_day:
		encounter_day+=32
		events.append({"type":"traveler","title":"Viajantes no portão","body":"Dois agricultores procuram terras. Acolhê-los custa 18 alimentos e requer duas vagas; eles se tornam novos moradores."})
	var pop=living();var n=pop.size()
	var consumption=n*0.5
	last_food_net=daily_food;daily_food=0
	stock.gold=clampf(stock.gold+maxf(0,n-4)*tax/100.0+count_build("Mercado")*3.0-count_role("Soldado")*.45,0,9999)
	if count_build("Ferraria")>0 and count_role("Artesão")>0 and day%3==0 and stock.wood>=5 and stock.stone>=3:
		stock.wood-=5; stock.stone-=3; stock.arms+=1
	var food_short=stock.food<=0.0
	for p in pop:
		p.age+=1.0/120.0
		if p.role=="Criança" and p.age>=18:p.role="Servo"; add_log(p.name+" atingiu idade para trabalhar.")
		p.health=clampf(p.health+(-2 if p.hunger>=85 else 0.65),0,100)
		if p.role=="Soldado":p.training=minf(100,p.training+(3.5 if count_build("Quartel") else 0.8)*(1.2 if policy=="Defesa" else 1.0))
		p.loyalty=clampf(p.loyalty+(morale-65)*0.025-(tax-10)*0.018,0,100)
		if p.health<=0 or (p.age>65 and rng.randf()<minf(.02,(p.age-65)*.00018)):
			if p.cargo>0:
				if p.cargo_site>=0:building(p.cargo_site).reserved[p.cargo_kind]+=p.cargo
				else:stock[p.cargo_kind]+=p.cargo
				p.cargo=0
			p.alive=false; add_log(p.name+" faleceu.")
			if p.partner>=0 and not person(p.partner).is_empty():person(p.partner).partner=-1
			if p.id==ruler: succession()
	morale=clampf(morale+(0.28 if not food_short else -2.8)+(0.12 if count_build("Igreja") else 0)-(tax-10)*.06-(0.22 if n>home_capacity() else 0),0,100)
	legitimacy=clampf(legitimacy+(morale-62)*.028,0,100)
	if legitimacy<25 and day%14==0 and events.is_empty(): events.append({"type":"coup","title":"Conspiração no conselho","body":"A baixa legitimidade encorajou uma facção a exigir sua renúncia. Negocie ou arrisque perder o poder."})
	if stock.food<consumption*4 and not warning_sent:
		warning_sent=true; events.append({"type":"food","title":"Reservas ameaçadas","body":"Restam menos de quatro dias de alimento. Realoque agricultores, negocie provisões ou compre uma remessa emergencial."}); add_log("O intendente exige uma decisão sobre as reservas.")
	if stock.food>consumption*7:warning_sent=false
	if day%30==0:add_log("Nova estação: "+season()+".")
	family_day()
	if day%20==0:
		for r in realms:
			r.pop+=rng.randi_range(1,6); r.army+=rng.randi_range(0,2)
			if r.treaty=="Aliança":stock.gold+=12
	if day==45 or (day>45 and day%42==3):
		var rival=realms[0]
		if rival.treaty!="Aliança":
			rival.demand=34+year()*5; events.append({"type":"tribute","title":"Emissário de Várdena","body":"Várdena exige %d moedas para respeitar suas fronteiras. Pagar favorece a paz, mas enfraquece o tesouro. Recusar pode trazer um ataque."%rival.demand}); add_log("Emissários de Várdena chegaram ao solar.")
	if crisis_day==day:
		var attackers=18+year()*4; var strength=power()+float(realms.filter(func(r):return r.treaty=="Aliança").size())*10
		events.append({"type":"raid","title":"Tropas na fronteira","body":"Uma força de Várdena ameaça o senhorio. Defesa estimada %.0f; ameaça %d. Negocie ou mande a milícia defender."%[strength,attackers],"attackers":attackers,"strength":strength}); crisis_day=-1
	if living().is_empty():lost=true; add_log("O senhorio perdeu todos os habitantes.")

func family_day():
	var pop=living()
	for p in pop:
		if p.sex!="F" or p.age<18:continue
		var partner=person(p.partner)
		if p.pregnancy>=0:
			if day>=p.pregnancy and day-last_birth>=20 and living().size()<mini(MAX_POP,home_capacity()):
				var father=person(p.get("other_parent",p.partner))
				var family=father.get("family",p.family)
				if p.id==ruler:family=p.family
				var sex="M" if rng.randf()<.5 else "F"
				var baby=make_person(FIRST[rng.randi_range(0,13)*2+(0 if sex=="M" else 1)],family,0,"Criança",p.home)
				baby.sex=sex
				baby.parents=[p.id,p.get("other_parent",p.partner)]
				for id in baby.parents:
					var parent=person(id)
					if not parent.is_empty():parent.children.append(baby.id)
				people.append(baby);p.pregnancy=-1;p.last_child=day;last_birth=day;metrics.births+=1
				add_log("Nasceu "+baby.name+".")
			continue
		if p.age>43 or partner.is_empty() or not partner.alive or partner.sex!="M" or partner.age<18:continue
		if day-p.last_child<120 or day%10!=p.id%10 or stock.food<pop.size()*6 or pop.size()>=mini(MAX_POP,home_capacity()):continue
		if p.health>=80 and partner.health>=80 and rng.randf()<.35:
			p.pregnancy=day+90;p.other_parent=partner.id;add_log(p.name+" espera um filho.")
	if day%15==0:
		for p in pop:
			if p.partner>=0:continue
			for q in marriage_candidates(p.id):
				if p.bonds.get(q.id,0)>=25 and q.bonds.get(p.id,0)>=25 and rng.randf()<.3:
					marry(p.id,q.id);break
func succession()->void:
	var old=person(ruler); var candidate=person(heir)
	if candidate.is_empty() or not candidate.alive or candidate.age<18:
		var relatives=living().filter(func(p):return p.family==old.family and p.age>=18)
		if relatives.is_empty():
			events.append({"type":"coup","title":"Trono sem herdeiro","body":"O governante morreu sem um sucessor adulto. O conselho pode eleger um novo senhor."}); return
		candidate=relatives[0]
	ruler=candidate.id; candidate.role="Governante"; legitimacy=maxf(35,legitimacy-15); heir=-1
	add_log(candidate.name+" assumiu o governo após a morte de "+old.name+".")
	events.append({"type":"notice","title":"Sucessão no senhorio","body":candidate.name+" tornou-se seu novo governante. Prepare um herdeiro para a próxima geração."})
func marriage_candidates(id:int)->Array:
	var p=person(id)
	if p.is_empty() or not p.alive or p.age<18 or p.partner>=0:return []
	return living().filter(func(q):return q.id!=id and q.age>=18 and q.partner<0 and q.family!=p.family and q.sex!=p.sex)
func marry(id:int,other:int)->String:
	var p=person(id);var q=person(other)
	if not marriage_candidates(id).any(func(candidate):return candidate.id==other):return "Os dois precisam ser adultos solteiros, de famílias diferentes."
	if stock.gold<12:return "A celebração custa 12 moedas."
	stock.gold-=12;p.partner=other;q.partner=id;
	var h=building(p.home)
	var capacity=2 if h.get("kind","")=="Solar" else 4
	if living().filter(func(r):return r.home==p.home).size()<capacity:q.home=p.home
	p.bonds[other]=maxf(40,p.bonds.get(other,0));q.bonds[id]=maxf(40,q.bonds.get(id,0));morale=minf(100,morale+2)
	add_log(p.name+" e "+q.name+" celebraram seu casamento.");return "Casamento celebrado."
func grant_favor(id:int)->String:
	var p=person(id)
	if p.is_empty() or not p.alive or id==ruler:return "Habitante indisponível."
	if stock.gold<8:return "O favor exige 8 moedas."
	stock.gold-=8;p.loyalty=minf(100,p.loyalty+12);add_log("O governante concedeu um favor a "+p.name+".");return "Favor concedido."
func designate_heir(id:int)->String:
	var p=person(id);var king=person(ruler)
	if p.is_empty() or not p.alive or id==ruler or p.family!=king.family:return "Selecione outro membro vivo da dinastia."
	heir=id;add_log(p.name+" foi reconhecido como herdeiro.");return "Herdeiro designado."
func diplomacy(index:int,action:String)->String:
	if index<0 or index>=realms.size():return "Selecione um reino."
	var r=realms[index]
	match action:
		"Presente":
			if stock.gold<20:return "O presente custa 20 moedas."
			stock.gold-=20;r.relation=mini(100,r.relation+15)
		"Comércio":
			if r.relation<0:return "Relação hostil: melhore as relações primeiro."
			if stock.gold<16:return "São necessárias 16 moedas."
			stock.gold-=16;stock.food+=48; r.relation=mini(100,r.relation+2)
		"Comprar armas":
			if r.relation<0 or stock.gold<20:return "Necessárias 20 moedas e relação não hostil."
			stock.gold-=20;stock.arms+=3
		"Aliança":
			if r.relation<50:return "É necessária relação de pelo menos 50."
			r.treaty="Aliança";r.demand=0
		"Expandir":
			if expanse>=3:return "Limite territorial do protótipo atingido."
			var gold_cost=75 if policy=="Domínio territorial" else 90
			var wood_cost=85 if policy=="Domínio territorial" else 100
			if stock.gold<gold_cost or stock.wood<wood_cost or power()<20:return "Recursos insuficientes ou defesa abaixo de 20."
			stock.gold-=gold_cost;stock.wood-=wood_cost;expanse+=1; r.relation-=8
		_:
			return "Ação desconhecida."
	completed_orders+=1;add_log(action+" · "+r.name+". Relações: %d."%r.relation);return "Decisão executada."
func resolve(choice:int)->String:
	if events.is_empty():return "Nenhum assunto pendente."
	var e=events[0]
	match e.type:
		"family","storm","flood","bandits","pirates","letter":
			var result=decide_frontier(e,choice)
			if result!="":return result
		"traveler":
			if choice==0:
				if stock.food<18 or living().size()+2>mini(MAX_POP,home_capacity()):return "Faltam duas vagas ou 18 alimentos."
				stock.food-=18
				for i in range(2):
					var homes=buildings.filter(func(b):return b.built and b.kind=="Casa" and living().filter(func(q):return q.home==b.id).size()<4)
					var h=homes[0].id if not homes.is_empty() else 0
					var person_new=make_person(FIRST[(next_person*2+i)%FIRST.size()],next_person,26.0,"Agricultor",h)
					person_new.sex="M" if i==0 else "F";people.append(person_new)
				add_log("Dois viajantes foram recebidos.")
			else:add_log("Os viajantes seguiram caminho.")
		"food":
			if choice==0:
				if stock.gold<20:return "Moedas insuficientes. Escolha reorganizar."
				stock.gold-=20;stock.food+=float(living().size())*5;add_log("Compradas provisões emergenciais.")
			else:add_log("O conselho deverá reorganizar a produção.")
		"tribute":
			var r=realms[0]
			if choice==0:
				if stock.gold<r.demand:return "Tesouro insuficiente."
				stock.gold-=r.demand;r.relation=mini(100,r.relation+12);add_log("Tributo pago; Várdena aceita a paz.")
			else:r.relation=maxi(-100,r.relation-20);crisis_day=day+10;add_log("Tributo recusado. Alerta de defesa em dez dias.")
			r.demand=0
		"raid":
			if choice==0:
				if stock.gold<55:return "A compensação custa 55 moedas."
				stock.gold-=55;realms[0].relation+=8;add_log("A ameaça foi afastada por acordo.")
			else:
				if e.strength>=e.attackers:legitimacy=minf(100,legitimacy+12);add_log("A milícia repeliu a força invasora.")
				else:
					stock.gold*=.55;stock.food*=.65;legitimacy-=18;morale-=15
					for p in living():
						if p.role=="Soldado":p.health=maxf(20,p.health-25)
					add_log("A defesa cedeu; o senhorio perdeu suprimentos e reputação.")
		"coup":
			if choice==0:
				if stock.gold<35:return "São necessárias 35 moedas."
				stock.gold-=35;legitimacy=45;add_log("O conselho aceitou uma composição política.")
				if not person(ruler).alive:choice=1
			if choice==1:
				var eligible=living().filter(func(p):return p.age>=18 and p.id!=ruler)
				if eligible.is_empty():lost=true
				else:
					eligible.sort_custom(func(a,b):return a.loyalty<b.loyalty)
					var next=eligible[0];var old=person(ruler);if_alive_demote(old);ruler=next.id;next.role="Governante";heir=-1;legitimacy=48;add_log(next.name+" tomou o poder. Uma nova dinastia começa.")
		"notice":pass
	events.pop_front();return "Decisão registrada."
func if_alive_demote(p:Dictionary)->void:
	if not p.is_empty() and p.alive:p.role="Servo"
func save_game(path:=SAVE_PATH)->bool:
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return false
	f.store_var({"frontier":frontier,"day":day,"people":people,"buildings":buildings,"realms":realms,"stock":stock,"log_entries":log_entries,"ruler":ruler,"heir":heir,"legitimacy":legitimacy,"morale":morale,"tax":tax,"expanse":expanse,"events":events,"next_person":next_person,"next_building":next_building,"lost":lost,"warning_sent":warning_sent,"crisis_day":crisis_day,"completed_orders":completed_orders,"policy":policy,"advisor":advisor,"rng_state":rng.state,"seed_value":seed_value,"last_food_net":last_food_net,"tick":tick,"nodes":nodes,"daily_food":daily_food,"last_birth":last_birth,"metrics":metrics,"animals":animals,"next_animal":next_animal,"goals":goals,"milestone":milestone,"season_weather":season_weather,"weather_days":weather_days,"trade_cooldown":trade_cooldown,"encounter_day":encounter_day});return true
func load_game(path:=SAVE_PATH)->bool:
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null:return false
	var d=f.get_var()
	if not d is Dictionary or not d.has("seed_value") or not d.has("animals"):return false
	for k in d:
		if k=="rng_state":rng.state=d[k]
		elif k=="log_entries":log_entries.assign(d[k])
		else:set(k,d[k])
	rebuild_nav()
	return true


func add_animal(kind:String,pos:Vector2,domestic:bool)->Dictionary:
	var a={"id":next_animal,"kind":kind,"pos":pos,"home":pos,"goal":pos,"domestic":domestic,"alive":true,"health":100.0,"hunger":0.0,"product":0,"age":0,"sex":"F" if next_animal%2==0 else "M","roam":0,"birth_day":day}
	next_animal+=1;animals.append(a);return a
func animal(id:int)->Dictionary:
	for a in animals:
		if a.id==id:return a
	return {}
func herd()->Array:
	return animals.filter(func(a):return a.alive and a.domestic)
func pen_capacity()->int:return count_build("Curral")*8
func pen_center()->Vector2:
	for b in buildings:
		if b.built and b.kind=="Curral":return Vector2(b.tile)*40+Vector2(b.size)*20
	return SQUARE+Vector2(150,120)
func open_animal_pos(pos:Vector2)->bool:
	var tile=Vector2i((pos/40).floor())
	for b in buildings:
		if b.built and b.kind not in ["Lavoura","Horta","Curral"] and Rect2i(b.tile,b.size).has_point(tile):return false
	return true
func free_animal_pos(pos:Vector2)->Vector2:
	pos=pos.clamp(Vector2(65,65),Vector2(2320,1840))
	for i in range(16):
		if open_animal_pos(pos):return pos
		pos=(pos+Vector2(rng.randf_range(-130,130),rng.randf_range(-130,130))).clamp(Vector2(65,65),Vector2(2320,1840))
	return SQUARE+Vector2(0,45)
func animal_tick(a:Dictionary):
	if not open_animal_pos(a.pos):a.pos=free_animal_pos(a.pos)
	a.roam-=1
	if a.roam<=0 or a.pos.distance_to(a.goal)<3:
		a.roam=rng.randi_range(12,35)
		var center:Vector2=pen_center() if a.domestic else a.home
		var radius=55.0 if a.domestic else 165.0
		a.goal=free_animal_pos(center+Vector2(rng.randf_range(-radius,radius),rng.randf_range(-radius,radius)))
	var next:Vector2=a.pos.move_toward(a.goal,ANIMAL_TYPES[a.kind].speed)
	if open_animal_pos(next):a.pos=next
	else:a.roam=0
func animal_work(p:Dictionary):
	var a=animal(p.target)
	if p.role=="Caçador":
		if a.is_empty() or not a.alive or a.domestic:
			p.target=-1;p.state="Aguardando ordem de caça";return
		if move_to(p,a.pos,"Perseguindo "+a.kind):
			p.work+=1
			if p.work>=3:
				a.alive=false;a.health=0;carry(p,"food",ANIMAL_TYPES[a.kind].food);metrics.hunts=metrics.get("hunts",0)+1
				if a.kind=="Javali":p.health=maxf(25,p.health-12)
				p.target=-1;add_log(p.name+" abateu um "+a.kind.to_lower()+".")
		return
	if not a.is_empty() and a.alive and not a.domestic:
		if herd().size()>=pen_capacity():p.state="Curral sem vagas";return
		if move_to(p,a.pos,"Aproximando-se de "+a.kind):
			p.work+=1
			if p.work>=4:
				if stock.food<2:p.state="Precisa de 2 alimentos para domesticar";return
				stock.food-=2;a.domestic=true;a.home=pen_center();a.goal=a.home;p.target=-1;p.work=0
				metrics.tames=metrics.get("tames",0)+1;add_log(p.name+" domesticou "+a.kind.to_lower()+".")
		return
	var ready=herd().filter(func(q):return q.product>0)
	if ready.is_empty():
		move_to(p,pen_center(),"Cuidando do rebanho");return
	var q:Dictionary=ready[0]
	if move_to(p,q.pos,"Recolhendo produto de "+q.kind):
		var kind="wool" if q.kind=="Ovelha" else "food"
		carry(p,kind,q.product);q.product=0
func animal_day():
	for a in animals:
		if not a.alive:continue
		a.age+=1
		if not a.domestic:continue
		var keeper=count_role("Pastor")>0 and herd().size()<=pen_capacity()
		a.hunger=clampf(a.hunger+(-9 if keeper else 6),0,100)
		if a.hunger>80:a.health=maxf(0,a.health-4)
		else:a.health=minf(100,a.health+2)
		if a.health<=0:a.alive=false;add_log("Um animal do curral morreu por falta de cuidado.");continue
		if keeper and day%3==a.id%3:a.product=mini(8,a.product+(2 if a.kind=="Ovelha" else 3))
		if a.sex=="F" and keeper and a.health>80 and day-a.birth_day>=25 and herd().size()<pen_capacity():
			if herd().any(func(q):return q.kind==a.kind and q.sex=="M") and rng.randf()<.08:
				a.birth_day=day;add_animal(a.kind,a.pos,true);add_log("Nasceu um filhote de "+a.kind.to_lower()+".")
	if day%20==0 and animals.filter(func(a):return a.alive and not a.domestic).size()<24:
		add_animal(["Cervo","Lebre","Javali","Ovelha","Vaca","Galinha"][rng.randi_range(0,5)],Vector2(rng.randf_range(500,2150),rng.randf_range(250,1720)),false)
	if day%25==0:
		for n in nodes:
			if n.kind=="food":n.amount=mini(18,n.amount+6)
func quest_day():
	for g in goals:
		if g.id in milestone:continue
		var ok=false
		match g.id:
			"hunt":ok=metrics.get("hunts",0)>0
			"tame":ok=metrics.get("tames",0)>0
			"house":ok=count_build("Casa")>=4
			"well":ok=count_build("Poço")>0
			"church":ok=count_build("Igreja")>0
			"heir":ok=heir>=0
		if ok:
			milestone.append(g.id);stock.gold+=g.reward;add_log("Marco alcançado: "+g.label+" · +%d moedas."%g.reward)
func sell_wool()->String:
	if count_build("Mercado")==0:return "Construa um mercado para negociar lã."
	if stock.wool<5:return "São necessárias 5 unidades de lã."
	if trade_cooldown>0:return "Próxima caravana em %d dias."%trade_cooldown
	stock.wool-=5;stock.gold+=18;trade_cooldown=3;add_log("Uma caravana comprou 5 unidades de lã por 18 moedas.")
	return "Lã vendida."

func send_letter(index:int, aid:bool)->String:
	var r=realms[index]
	if frontier.letters.any(func(l):return l.index==index):return "Já há uma carta a caminho."
	if stock.gold<3:return "O mensageiro custa 3 moedas."
	stock.gold-=3
	frontier.letters.append({"index":index,"aid":aid,"due":day+2})
	add_log("Carta enviada a %s. Resposta no dia %d."%[r.name,day+2])
	return log_entries[0]

func frontier_day():
	for l in frontier.letters.duplicate():
		if day<l.due:continue
		frontier.letters.erase(l)
		var r=realms[l.index]
		var accept=r.relation>=30 or r.treaty=="Aliança"
		var msg="Receberemos sua comitiva. Que a estrada entre nossas terras permaneça aberta. (+6 de relação)"
		if l.aid:
			msg="Enviaremos uma patrulha. (+8 de defesa contra saques por 12 dias)" if accept else "O conselho recusou a patrulha. Precisamos de uma aliança ou relação de pelo menos 30."
		events.append({"type":"letter","title":"Carta de "+r.name,"body":msg,"options":["Receber a carta"],"index":l.index,"aid":l.aid,"accept":accept})
	if day<frontier.due or not frontier.raid.is_empty():return
	var pool=["family","storm","flood","pirates","bandits"]
	pool.erase(frontier.last)
	var kind=pool[rng.randi_range(0,pool.size()-1)]
	frontier.last=kind
	frontier.due=day+rng.randi_range(6,11)
	incident(kind)

func incident(kind:String):
	var e={"type":kind}
	match kind:
		"family":
			e.title="Abrigo para dois irmãos"
			e.body="Inês e o pequeno Tomás perderam a casa. Ela oferece seu trabalho na lavoura. Há lugar para ambos? Precisam de duas vagas."
			e.options=["Acolher · 12 alimentos","Dar mantimentos · 4 alimentos","Recusar abrigo"]
		"storm":
			e.title="Granizo sobre os campos"
			e.body="O granizo ameaça a colheita. Cubra os canteiros ou perca até 15 alimentos."
			e.options=["Cobrir · 8 madeiras","Aceitar a perda"]
		"flood":
			e.title="O rio transbordou"
			e.body="A água alcançou a serraria improvisada. Sem uma barreira, a correnteza levará até 18 madeiras."
			e.options=["Erguer dique · 6 pedras","Retirar os trabalhadores"]
		_:
			var sea=kind=="pirates"
			e.title="Piratas no rio" if sea else "Bandidos na trilha"
			e.force=rng.randi_range(5,10)+(2 if sea else 0)
			e.body="Vêm do %s em direção ao armazém. Força %d · defesa %.1f. Você tem dois dias para preparar a defesa. Uma derrota custa até 18 alimentos e 12 moedas."%["leste" if sea else "oeste",e.force,raid_defense()]
			e.options=["Defender o armazém","Mobilizar · 8 alimentos (+6)","Pagar passagem · 14 moedas"]
	events.append(e)
	add_log(e.title)

func decide_frontier(e:Dictionary,i:int)->String:
	match e.type:
		"letter":
			var r=realms[e.index]
			if not e.aid:r.relation=mini(100,r.relation+6)
			elif e.accept:frontier.support=day+12
			add_log(e.title+" · "+e.body)
		"family":
			if i==0:
				if living().size()+2>mini(MAX_POP,home_capacity()) or stock.food<12:return "São necessárias duas vagas e 12 alimentos."
				stock.food-=12
				var fam=next_person+1000
				for j in range(2):
					var homes=buildings.filter(func(b):return b.built and b.kind=="Casa" and living().filter(func(q):return q.home==b.id).size()<4)
					var p=make_person(["Inês","Tomás"][j],fam,[26,10][j],["Agricultor","Criança"][j],homes[0].id if homes.size() else 0)
					p.sex=["F","M"][j]
					people.append(p)
				add_log("Inês e Tomás encontraram abrigo na aldeia.")
			elif i==1:
				if stock.food<4:return "Faltam mantimentos."
				stock.food-=4
				morale=minf(100,morale+3)
				add_log("Os irmãos seguiram viagem com provisões. Moral +3.")
			else:add_log("Os irmãos seguiram viagem.")
		"storm","flood":
			var storm=e.type=="storm"
			var key=("wood" if storm else "stone") if i==0 else ("food" if storm else "wood")
			var cost=(8 if storm else 6) if i==0 else (15 if storm else 18)
			if i==0 and stock[key]<cost:return "Material insuficiente."
			var spent=minf(stock[key],cost)
			stock[key]-=spent
			add_log("%s · −%d %s"%[e.title,spent,resource_name(key)])
		_:
			if i==2:
				if stock.gold<14:return "Faltam moedas."
				stock.gold-=14
				add_log("Os invasores partiram com 14 moedas.")
			else:
				if i==1 and stock.food<8:return "Faltam alimentos."
				stock.food-=8*i
				frontier.raid={"origin":Vector2(2380,920) if e.type=="pirates" else Vector2(30,720),"ticks":0,"force":e.force,"bonus":6*i,"title":e.title}
				add_log("Invasores a caminho. Prepare seus soldados em Guerra.")
	return ""

func raid_defense()->float:
	return power()+(8 if frontier.support>day else 0)+frontier.raid.get("bonus",0)

func raid_pos()->Vector2:
	var a=frontier.raid
	return a.origin.lerp(depot(),a.ticks/float(2*STEPS_PER_DAY))

func advance_raid():
	var a=frontier.raid
	if a.is_empty():return
	a.ticks+=1
	if a.ticks<2*STEPS_PER_DAY:return
	var msg="A defesa expulsou os invasores. O estoque está intacto."
	if raid_defense()<a.force:
		var food=minf(18,stock.food)
		var gold=minf(12,stock.gold)
		stock.food-=food
		stock.gold-=gold
		msg="Saque no armazém. Perdas de %d alimentos e %d moedas."%[food,gold]
	frontier.raid={}
	add_log(msg)
	events.append({"type":"notice","title":"Fim da incursão","body":msg,"options":["Verificar o povoado"]})
