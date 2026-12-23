extends RefCounted
## Instituições fictícias: votos dos habitantes existentes, sucessão e mudanças de regime.
const R=preload("res://scripts/society_rules.gd")

static func adult(w,pid:int,id:int)->bool:
	return w.people.has(pid) and w.people[pid].alive and w.people[pid].realm==id and w.people[pid].age>=18*12

static func score(w,pid:int)->float:
	var p:Dictionary=w.people[pid]
	return p.skill*20+p.mood*.16+p.loyalty*.22+w.clans[p.clan].prestige*.10+(9 if "Ambicioso" in p.traits else 0)+(4 if "Sociável" in p.traits else 0)

static func candidates(w,id:int)->Array:
	var pool:Array=[]
	for pid in w.realms[id].people:
		if adult(w,pid,id) and w.people[pid].army==0:pool.append(pid)
	pool.sort_custom(func(a,b):return score(w,a)>score(w,b) if not is_equal_approx(score(w,a),score(w,b)) else a<b)
	return pool

static func economy_for(ideology:String,current:String)->String:
	match ideology:
		"Comunismo":return "Comunismo"
		"Socialismo":return "Economia mista"
		"Liberalismo":return "Capitalismo"
		"Tradicionalismo":return "Feudalismo" if current=="Feudalismo" else "Economia mista"
		_:return current

static func appoint(w,id:int,pid:int,reason:String,category:String="Sucessão")->bool:
	if not w.realms.has(id) or not adult(w,pid,id):return false
	var r:Dictionary=w.realms[id]
	if w.people[pid].army>0:w.release_soldier(pid,true)
	r.leader=pid
	r.leader_since=w.month
	r.leader_history.push_front({"month":w.month,"person":pid,"reason":reason})
	if r.leader_history.size()>40:r.leader_history.resize(40)
	w.memory(w.people[pid],"Assumiu a liderança de "+r.name+": "+reason)
	w.add_event(category,w.people[pid].name+" assumiu "+r.name,reason,[id],[pid])
	return true

static func succession(w,id:int)->void:
	var r:Dictionary=w.realms[id]
	if adult(w,r.leader,id):return
	var former:int=r.leader
	var pool:Array=candidates(w,id)
	var heir:=0
	var reason:="O cargo ficou vago; escolhido entre os cidadãos adultos."
	if r.government=="Monarquia" and w.people.has(former):
		var old:Dictionary=w.people[former]
		var heirs:Array=[]
		for pid in old.children:
			if adult(w,pid,id):heirs.append(pid)
		heirs.sort_custom(func(a,b):return w.people[a].age>w.people[b].age)
		if not heirs.is_empty():
			heir=heirs[0]
			reason="Sucessão hereditária: descendente adulto do governante anterior."
		else:
			for pid in pool:
				if w.people[pid].clan==old.clan:
					heir=pid;reason="Sem descendente adulto; sucessão por membro adulto da dinastia.";break
	if r.government=="Teocracia" and heir==0:
		for pid in pool:
			if w.people[pid].job=="Sacerdote" and w.people[pid].faith==r.religion:
				heir=pid;reason="Sucessão por membro do clero da religião oficial.";break
	if heir==0 and not pool.is_empty():heir=pool[0]
	if heir>0:
		r.legitimacy=clampf(r.legitimacy-5,0,100)
		appoint(w,id,heir,reason)
		if r.government in ["Democracia","República"]:r.last_election=w.month

static func election(w,id:int)->bool:
	var r:Dictionary=w.realms[id]
	var pool:Array=candidates(w,id)
	if pool.is_empty():return false
	var options:Array=[]
	if r.leader in pool:options.append(r.leader)
	for pid in pool:
		if pid in options:continue
		if options.size()<2 or w.people[pid].ideology!=w.people[options[0]].ideology:
			options.append(pid)
		if options.size()>=3:break
	for pid in pool:
		if options.size()>=3:break
		if pid not in options:options.append(pid)
	var votes:Dictionary={}
	for pid in options:votes[pid]=0
	var adults:=0
	for voter in r.people:
		if not adult(w,voter,id):continue
		adults+=1
		var v:Dictionary=w.people[voter]
		var best:int=options[0];var best_score:float=-INF
		for pid in options:
			var p:Dictionary=w.people[pid]
			var value:float=score(w,pid)*.45+(25 if p.ideology==v.ideology else 0)+(6 if p.faith==v.faith else 0)+float(v.friends.get(pid,0))*.2
			if pid==r.leader:value+=(v.mood-55)*.60+(v.loyalty-55)*.20
			else:value+=(55-v.mood)*.42
			if pid==voter:value+=16
			if value>best_score:best_score=value;best=pid
		votes[best]+=1
	options.sort_custom(func(a,b):
		if votes[a]!=votes[b]:return votes[a]>votes[b]
		if a==r.leader:return true
		if b==r.leader:return false
		return a<b)
	var winner:int=options[0];var former:int=r.leader
	var rows:Array=[]
	var details:PackedStringArray=[]
	for pid in options:
		rows.append({"person":pid,"votes":votes[pid],"ideology":w.people[pid].ideology})
		details.append("%s: %d voto(s)"%[w.people[pid].name,votes[pid]])
	r.election={"month":w.month,"voters":adults,"candidates":rows,"winner":winner}
	r.last_election=w.month
	r.legitimacy=clampf(r.legitimacy+4,0,100)
	if winner!=former:
		appoint(w,id,winner,"Venceu a eleição com votos de moradores adultos.","Mandato")
		if w.controlled_id!=id:
			r.ideology=w.people[winner].ideology
			r.economy=economy_for(r.ideology,r.economy)
	w.add_event("Eleição",r.name+": "+w.people[winner].name+(" foi reeleito" if winner==former else " venceu a eleição"),"%d eleitores. %s. %s"%[adults,"; ".join(details),"Mandato renovado." if winner==former else "Novo governo; plataforma "+w.people[winner].ideology+"."],[id],options)
	return true

static func opposition_ideology(w,r:Dictionary)->String:
	var counts:Dictionary={}
	for pid in r.factions.get("Reformistas",{}).get("members",[]):
		if not w.people.has(pid):continue
		var key:String=w.people[pid].ideology
		counts[key]=int(counts.get(key,0))+1
	var best:String=r.ideology
	var n:=0
	for key in counts:
		if counts[key]>n:best=key;n=counts[key]
	return best

static func reform(w,id:int)->void:
	var r:Dictionary=w.realms[id]
	var old:String=r.ideology;var old_economy:String=r.economy
	r.ideology=opposition_ideology(w,r)
	r.economy=economy_for(r.ideology,r.economy)
	r.tax=maxf(.04,r.tax-.025);r.legitimacy=minf(100,r.legitimacy+6);r.last_revolt=w.month
	w.add_event("Reforma",r.name+" aprovou reformas políticas","Pressão de reformistas: %s → %s; economia %s → %s; tributo reduzido."%[old,r.ideology,old_economy,r.economy],[id])

static func coup(w,id:int)->bool:
	var r:Dictionary=w.realms[id]
	var pool:Array=[]
	for pid in r.people:
		if adult(w,pid,id) and w.people[pid].job=="Soldado" and pid!=r.leader and (w.people[pid].loyalty<62 or w.people[pid].ideology!=r.ideology):pool.append(pid)
	if pool.size()<2:return false
	pool.sort_custom(func(a,b):return score(w,a)>score(w,b))
	var former:int=r.leader
	r.government="Governo militar";r.ideology=w.people[pool[0]].ideology;r.last_revolt=w.month
	r.legitimacy=44.0;r.stability=maxf(25,r.stability-10)
	appoint(w,id,pool[0],"Golpe militar: crise de legitimidade e oposição dentro das forças armadas.","Golpe")
	w.add_event("Golpe",r.name+" passou a um governo militar","A antiga liderança perdeu o poder; %d militares apoiaram a força política rival."%pool.size(),[id],[former,pool[0]])
	return true
