extends RefCounted
## Simulação diária independente da interface. Cada morador e obra tem identidade persistente.
const MAP := Vector2i(32, 25)
const ITEMS := {"Casa":{"wood":36,"stone":12,"gold":8,"work":18,"size":Vector2i(3,3)},"Lavoura":{"wood":12,"stone":0,"gold":4,"work":10,"size":Vector2i(4,3)},"Serraria":{"wood":24,"stone":10,"gold":8,"work":16,"size":Vector2i(3,3)},"Pedreira":{"wood":14,"stone":4,"gold":6,"work":14,"size":Vector2i(3,3)},"Armazém":{"wood":38,"stone":20,"gold":10,"work":20,"size":Vector2i(3,3)},"Igreja":{"wood":65,"stone":80,"gold":32,"work":48,"size":Vector2i(4,4)},"Quartel":{"wood":60,"stone":35,"gold":24,"work":36,"size":Vector2i(4,3)},"Ferraria":{"wood":35,"stone":38,"gold":18,"work":28,"size":Vector2i(3,3)},"Muralha":{"wood":3,"stone":8,"gold":1,"work":4,"size":Vector2i(1,1)},"Mercado":{"wood":30,"stone":18,"gold":12,"work":18,"size":Vector2i(3,3)}}
const ROLES := ["Agricultor","Lenhador","Pedreiro","Construtor","Artesão","Soldado","Servo","Clérigo"]
const FIRST := ["Afonso","Beatriz","Martim","Leonor","Duarte","Inês","Tomás","Helena","Artur","Isabel","Rodrigo","Catarina","Gonçalo","Madalena","Fernando","Clara","Lourenço","Teresa","Hugo","Alice","Vicente","Sofia","Diogo","Ana","Mateus","Rosa","Nuno","Maria"]
const FAMILY := ["Valença","Monteiro","Ribeiro","Almeida","Campos","Moura","Sousa","Faria"]
const TRAITS := ["Leal","Ambicioso","Trabalhador","Devoto","Prudente","Corajoso","Reservado","Generoso"]
const SAVE_PATH := "user://genesis_legado_v06.dat"
var rng := RandomNumberGenerator.new()
var day := 1
var people: Array = []
var buildings: Array = []
var realms: Array = []
var stock := {"food":230.0,"wood":110.0,"stone":75.0,"gold":115.0,"arms":4.0}
var log_entries: Array[String] = []
var ruler := 0
var heir := 2
var legitimacy := 76.0
var morale := 76.0
var tax := 10
var expanse := 1
var events: Array = []
var next_person := 0
var next_building := 0
var last_food_net := 15.3
var lost := false
var warning_sent := false
var crisis_day := -1
var mission := 0
var milestone: Array = []
var completed_orders := 0
var policy := "Equilíbrio"
var seed_value := 667
var advisor := -1

func _init(seed_number := 667):
	reset(seed_number)

func reset(seed_number: int) -> void:
	seed_value=seed_number; rng.seed=seed_number
	day=1; last_food_net=15.3; ruler=0; heir=2; advisor=-1; legitimacy=76; morale=76; tax=10; expanse=1; events=[]; next_person=0; next_building=0; lost=false; warning_sent=false; crisis_day=-1; mission=0; milestone=[]; completed_orders=0; policy="Equilíbrio"
	stock={"food":230.0,"wood":110.0,"stone":75.0,"gold":115.0,"arms":4.0}; people=[]; buildings=[]; log_entries=[]
	var initial = [["Solar",14,10,4,3],["Casa",8,9,3,3],["Casa",8,13,3,3],["Casa",13,15,3,3],["Casa",18,15,3,3],["Casa",19,9,3,3],["Casa",4,13,3,3],["Lavoura",3,6,4,3],["Lavoura",8,4,4,3],["Serraria",23,7,3,3],["Pedreira",22,17,3,3],["Armazém",12,5,3,3]]
	for b in initial: add_building(b[0],Vector2i(b[1],b[2]),Vector2i(b[3],b[4]),true)
	for i in range(28):
		var role: String = "Servo"
		if i==0: role="Governante"
		elif i==1: role="Consorte"
		elif i==2 or i==3: role="Criança"
		elif i<13: role="Agricultor"
		elif i<17: role="Lenhador"
		elif i<21: role="Pedreiro"
		elif i<25: role="Construtor"
		elif i<27: role="Soldado"
		else: role="Artesão"
		var age: float = 38.0 if i==0 else (34.0 if i==1 else (16.0 if i==2 else (10.0 if i==3 else float(rng.randi_range(18,51)))))
		var fam: int=0 if i<4 else 1+int((i-4)/4.0)
		var home: int=0 if i<4 else 1+int((i-4)/4.0)
		var p=make_person(FIRST[i],fam,age,role,home)
		if i==0: p.trait="Prudente"; p.partner=1; p.children=[2,3]
		if i==1: p.partner=0; p.children=[2,3]
		if i==2 or i==3: p.parents=[0,1]
		if i>=4 and (i-4)%4<2: p.partner=i+1 if (i-4)%4==0 else i-1
		if role=="Soldado": p.training=46.0; p.equipped=true
		people.append(p)
	realms=[{"name":"Várdena","title":"Reino de Várdena","pop":960,"army":126,"relation":-26,"treaty":"Rival","color":"#9d695c","pos":Vector2(0.76,0.22),"gold":840,"demand":0}, {"name":"Eldamar","title":"Ducado de Eldamar","pop":410,"army":55,"relation":15,"treaty":"Neutro","color":"#698e9a","pos":Vector2(0.25,0.20),"gold":430,"demand":0}, {"name":"Monteluz","title":"Condado de Monteluz","pop":210,"army":27,"relation":35,"treaty":"Neutro","color":"#c0a260","pos":Vector2(0.77,0.77),"gold":290,"demand":0}, {"name":"Ilhas de Sal","title":"Liga das Ilhas de Sal","pop":580,"army":38,"relation":8,"treaty":"Neutro","color":"#8e849e","pos":Vector2(0.23,0.76),"gold":550,"demand":0}]
	add_log("Nasce o senhorio de Vale de Auren. Afonso de Valença governa 28 habitantes.")
	add_log("Primeiro desafio: garantir alimentos, uma igreja e uma defesa antes da pressão de Várdena.")

func make_person(n: String,fam:int,age:float,role:String,home:int)->Dictionary:
	var id=next_person; next_person+=1
	return {"id":id,"name":n+" "+FAMILY[fam%FAMILY.size()],"family":fam,"age":age,"role":role,"home":home,"trait":TRAITS[rng.randi_range(0,TRAITS.size()-1)],"loyalty":float(rng.randi_range(64,93)),"health":100.0,"hunger":0.0,"skill":rng.randi_range(2,8),"partner":-1,"parents":[],"children":[],"faith":"Cristã","alive":true,"training":0.0,"equipped":false,"hair":rng.randi_range(0,4),"skin":rng.randi_range(0,3),"ambition":"Proteger sua família" if fam%3==0 else ("Prosperar no ofício" if fam%3==1 else "Ganhar influência")}

func add_building(kind:String, tile:Vector2i, footprint:Vector2i, built:bool)->Dictionary:
	var required:float = 1.0 if built else ITEMS[kind].work
	var b={"id":next_building,"kind":kind,"tile":tile,"size":footprint,"progress":required if built else 0.0,"required":required,"built":built,"priority":false}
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
	return count_build("Casa")*4+4
func cost_text(kind:String)->String:
	var c=ITEMS[kind]; return "%d madeira · %d pedra · %d moedas" % [c.wood,c.stone,c.gold]
func can_afford(kind:String)->bool:
	var c=ITEMS[kind]; return stock.wood>=c.wood and stock.stone>=c.stone and stock.gold>=c.gold
func blocked(tile:Vector2i, footprint:Vector2i)->bool:
	var r=Rect2i(tile,footprint)
	if tile.x<1 or tile.y<1 or r.end.x>MAP.x-1 or r.end.y>MAP.y-1:return true
	if r.end.x>28:return true # margem do rio
	for b in buildings:
		if r.intersects(Rect2i(b.tile,b.size)):return true
	return false
func order(kind:String,tile:Vector2i)->String:
	if not ITEMS.has(kind):return "Projeto desconhecido."
	if blocked(tile,ITEMS[kind].size):return "Escolha terreno livre, fora do rio."
	if not can_afford(kind):return "Materiais insuficientes: "+cost_text(kind)
	var c=ITEMS[kind]
	for key in ["wood","stone","gold"]:stock[key]-=c[key]
	add_building(kind,tile,c.size,false); completed_orders+=1
	add_log("Obra autorizada: "+kind+". Materiais reservados e construtores designados.")
	return "Obra autorizada. Os trabalhadores iniciarão no próximo dia."
func set_role(id:int,role:String)->String:
	var p=person(id)
	if p.is_empty() or not p.alive or p.age<16 or id==ruler or p.role=="Consorte":return "Este habitante não pode receber essa ordem."
	if not ROLES.has(role):return "Ofício inválido."
	if p.role==role:return "Ofício mantido."
	if role=="Soldado" and not p.equipped:
		if stock.arms<1:return "Não há armas disponíveis. Construa uma ferraria ou negocie."
		stock.arms-=1; p.equipped=true; p.training=0.0
	if role!="Soldado" and p.equipped:stock.arms+=1; p.equipped=false
	p.role=role; completed_orders+=1; add_log(p.name+" agora serve como "+role.to_lower()+"."); return "Ordem registrada."
func work_target(p:Dictionary)->Dictionary:
	var kinds={"Agricultor":"Lavoura","Lenhador":"Serraria","Pedreiro":"Pedreira","Artesão":"Ferraria","Soldado":"Quartel","Clérigo":"Igreja","Servo":"Armazém","Consorte":"Solar","Governante":"Solar","Criança":"Casa"}
	var candidates: Array=[]
	if p.role=="Construtor":candidates=buildings.filter(func(b):return not b.built)
	if candidates.is_empty():candidates=buildings.filter(func(b):return b.built and b.kind==kinds.get(p.role,"Armazém"))
	if candidates.is_empty():return building(p.home)
	return candidates[p.id%candidates.size()]
func power()->float:
	var value:=0.0
	for p in living():
		if p.role=="Soldado" and p.equipped:value+=(2+p.training/18.0)*p.health/100.0
	return value+count_build("Muralha")*0.8+count_build("Quartel")*4.0
func food_days()->float:
	return stock.food/maxf(1,living().size()*0.9)
func target()->String:
	if count_build("Lavoura")<3:return "Prepare o sustento: construa uma terceira lavoura."
	if count_build("Igreja")<1:return "Fortaleça a comunidade: conclua a primeira igreja."
	if count_build("Quartel")<1 or count_role("Soldado")<4:return "Prepare a defesa: conclua um quartel e recrute quatro soldados."
	if not realms.any(func(r):return r.treaty=="Aliança"):return "Garanta um aliado: conquiste a confiança de um reino."
	if expanse<2:return "Estabeleça um segundo domínio no mapa regional."
	return "Preserve a independência e deixe um sucessor legítimo."
func step()->void:
	if lost or not events.is_empty():return
	day+=1
	var pop=living(); var n=pop.size()
	var farmers=count_role("Agricultor"); var fields=count_build("Lavoura")
	var factor:float={"Primavera":1.0,"Verão":1.2,"Outono":1.35,"Inverno":0.62}[season()]
	var produced=minf(farmers,fields*5)*4.5*factor
	if policy=="Abastecimento":produced*=1.14
	var councillor=person(advisor)
	if not councillor.is_empty() and councillor.alive:produced*=1.0+float(councillor.skill)*0.005
	var consumption=n*0.9
	last_food_net=produced-consumption
	stock.food=clampf(stock.food+last_food_net,0,400+count_build("Armazém")*280)
	stock.wood=minf(999,stock.wood+minf(count_role("Lenhador"),count_build("Serraria")*5)*3.2)
	stock.stone=minf(999,stock.stone+minf(count_role("Pedreiro"),count_build("Pedreira")*5)*2.8)
	stock.gold=clampf(stock.gold+maxf(0,n-4)*tax/100.0+count_build("Mercado")*3.0-count_role("Soldado")*.45,0,9999)
	if count_build("Ferraria")>0 and count_role("Artesão")>0 and day%3==0 and stock.wood>=5 and stock.stone>=3:
		stock.wood-=5; stock.stone-=3; stock.arms+=1
	var labor:float=count_role("Construtor")*2.2
	if policy=="Obras":labor*=1.25
	var queue=buildings.filter(func(b):return not b.built)
	queue.sort_custom(func(a,b):return a.priority and not b.priority)
	for b in queue:
		if labor<=0:break
		var used=minf(labor,b.required-b.progress); b.progress+=used; labor-=used
		if b.progress>=b.required:
			b.built=true; add_log("Obra concluída: "+b.kind+". O povoado mudou.")
			if b.kind=="Igreja":morale=minf(100,morale+8); legitimacy=minf(100,legitimacy+6)
	var food_short=stock.food<=0.0
	for p in pop:
		p.age+=1.0/120.0
		if p.role=="Criança" and p.age>=16:p.role="Servo"; add_log(p.name+" atingiu idade para trabalhar.")
		p.hunger=clampf(p.hunger+(14 if food_short else -18),0,100)
		p.health=clampf(p.health+(-3 if p.hunger>=70 else 0.65),0,100)
		if p.role=="Soldado":p.training=minf(100,p.training+(3.5 if count_build("Quartel") else 0.8)*(1.2 if policy=="Defesa" else 1.0))
		p.loyalty=clampf(p.loyalty+(morale-65)*0.025-(tax-10)*0.018,0,100)
		if p.health<=0 or (p.age>65 and rng.randf()<minf(.02,(p.age-65)*.00018)):
			p.alive=false; add_log(p.name+" faleceu.")
			if p.partner>=0 and not person(p.partner).is_empty():person(p.partner).partner=-1
			if p.id==ruler: succession()
	morale=clampf(morale+(0.28 if not food_short else -2.8)+(0.12 if count_build("Igreja") else 0)-(tax-10)*.06-(0.22 if n>home_capacity() else 0),0,100)
	legitimacy=clampf(legitimacy+(morale-62)*.028,0,100)
	if legitimacy<25 and day%14==0 and events.is_empty(): events.append({"type":"coup","title":"Conspiração no conselho","body":"A baixa legitimidade encorajou uma facção a exigir sua renúncia. Negocie ou arrisque perder o poder."})
	if stock.food<consumption*4 and not warning_sent:
		warning_sent=true; events.append({"type":"food","title":"Reservas ameaçadas","body":"Restam menos de quatro dias de alimento. Realoque agricultores, negocie provisões ou compre uma remessa emergencial."}); add_log("O intendente exige uma decisão sobre as reservas.")
	if stock.food>consumption*7:warning_sent=false
	if day%30==0:
		add_log("Nova estação: "+season()+". O campo e a produção mudam.")
		if n<home_capacity() and n<65 and stock.food>consumption*9:
			birth_or_arrival()
	if day%20==0:
		for r in realms:
			r.pop+=rng.randi_range(1,6); r.army+=rng.randi_range(0,2)
			if r.treaty=="Aliança":stock.gold+=12
	if day==12 or (day>12 and day%42==12):
		var rival=realms[0]
		if rival.treaty!="Aliança":
			rival.demand=34+year()*5; events.append({"type":"tribute","title":"Emissário de Várdena","body":"Várdena exige %d moedas para respeitar suas fronteiras. Pagar favorece a paz, mas enfraquece o tesouro. Recusar pode trazer um ataque."%rival.demand}); add_log("Emissários de Várdena chegaram ao solar.")
	if crisis_day==day:
		var attackers=18+year()*4; var strength=power()+float(realms.filter(func(r):return r.treaty=="Aliança").size())*10
		events.append({"type":"raid","title":"Tropas na fronteira","body":"Uma força de Várdena ameaça o senhorio. Defesa estimada %.0f; ameaça %d. Negocie ou mande a milícia defender."%[strength,attackers],"attackers":attackers,"strength":strength}); crisis_day=-1
	if living().is_empty():lost=true; add_log("O senhorio perdeu todos os habitantes.")

func birth_or_arrival()->void:
	var parents=living().filter(func(p):return p.partner>=0 and p.age>=20 and p.age<=42 and p.id<p.partner and not person(p.partner).is_empty() and person(p.partner).alive and person(p.partner).age>=18 and person(p.partner).age<=45)
	if not parents.is_empty() and rng.randf()<.48:
		var parent=parents[rng.randi_range(0,parents.size()-1)]; var other=person(parent.partner)
		var baby_family=person(ruler).get("family",parent.family) if ruler in [parent.id,other.id] else parent.family
		var baby=make_person(FIRST[rng.randi_range(0,FIRST.size()-1)],baby_family,0,"Criança",parent.home)
		baby.parents=[parent.id,other.id]; parent.children.append(baby.id); other.children.append(baby.id); people.append(baby); add_log("Nasceu "+baby.name+"; a família cresceu.")
	else:
		var home=buildings.filter(func(b):return b.built and b.kind=="Casa")
		if home.is_empty():return
		var h=home[rng.randi_range(0,home.size()-1)]
		people.append(make_person(FIRST[rng.randi_range(0,FIRST.size()-1)],rng.randi_range(0,7),float(rng.randi_range(18,38)),"Servo",h.id)); add_log("Um viajante pediu abrigo e se instalou no senhorio.")
func succession()->void:
	var old=person(ruler); var candidate=person(heir)
	if candidate.is_empty() or not candidate.alive or candidate.age<16:
		var relatives=living().filter(func(p):return p.family==old.family and p.age>=16)
		if relatives.is_empty():
			events.append({"type":"coup","title":"Trono sem herdeiro","body":"O governante morreu sem um sucessor adulto. O conselho pode eleger um novo senhor."}); return
		candidate=relatives[0]
	ruler=candidate.id; candidate.role="Governante"; legitimacy=maxf(35,legitimacy-15); heir=-1
	add_log(candidate.name+" assumiu o governo após a morte de "+old.name+".")
	events.append({"type":"notice","title":"Sucessão no senhorio","body":candidate.name+" tornou-se seu novo governante. Prepare um herdeiro para a próxima geração."})
func marriage_candidates(id:int)->Array:
	var p=person(id)
	if p.is_empty() or not p.alive or p.age<18 or p.partner>=0:return []
	return living().filter(func(q):return q.id!=id and q.age>=18 and q.partner<0 and q.family!=p.family)
func marry(id:int,other:int)->String:
	var p=person(id);var q=person(other)
	if not marriage_candidates(id).any(func(candidate):return candidate.id==other):return "Os dois precisam ser adultos solteiros, de famílias diferentes."
	if stock.gold<12:return "A celebração custa 12 moedas."
	stock.gold-=12;p.partner=other;q.partner=id;q.home=p.home;morale=minf(100,morale+2)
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
				var eligible=living().filter(func(p):return p.age>=16 and p.id!=ruler)
				if eligible.is_empty():lost=true
				else:
					eligible.sort_custom(func(a,b):return a.loyalty<b.loyalty)
					var next=eligible[0];var old=person(ruler);if_alive_demote(old);ruler=next.id;next.role="Governante";heir=-1;legitimacy=48;add_log(next.name+" tomou o poder. Uma nova dinastia começa.")
		"notice":pass
	events.pop_front();return "Decisão registrada."
func if_alive_demote(p:Dictionary)->void:
	if not p.is_empty() and p.alive:p.role="Servo"
func save_game()->bool:
	var f=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if f==null:return false
	f.store_var({"day":day,"people":people,"buildings":buildings,"realms":realms,"stock":stock,"log_entries":log_entries,"ruler":ruler,"heir":heir,"legitimacy":legitimacy,"morale":morale,"tax":tax,"expanse":expanse,"events":events,"next_person":next_person,"next_building":next_building,"lost":lost,"warning_sent":warning_sent,"crisis_day":crisis_day,"completed_orders":completed_orders,"policy":policy,"advisor":advisor,"rng_state":rng.state,"seed_value":seed_value,"last_food_net":last_food_net});return true
func load_game()->bool:
	var f=FileAccess.open(SAVE_PATH,FileAccess.READ)
	if f==null:return false
	var d=f.get_var()
	if not d is Dictionary or not d.has("seed_value"):return false
	for k in d:
		if k=="rng_state":rng.state=d[k]
		elif k=="log_entries":log_entries.assign(d[k])
		else:set(k,d[k])
	return true
