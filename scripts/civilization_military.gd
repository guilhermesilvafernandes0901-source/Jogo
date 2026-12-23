extends RefCounted
## Arsenal de jogo abstrato. Estoques inteiros, equipamentos atribuídos a cidadãos reais.
const R=preload("res://scripts/society_rules.gd")
const ITEMS:=["Espada","Lança","Machado","Arco","Besta","Escudo","Armadura"]
const WEAPONS:=["Espada","Lança","Machado","Arco","Besta"]
const STRENGTH:={"Milícia":.66,"Espada":1.25,"Lança":1.12,"Machado":1.30,"Arco":1.18,"Besta":1.42}
const RECIPES:={"Espada":[.3,1.4],"Lança":[.9,.45],"Machado":[.6,1.0],"Arco":[1.2,.1],"Besta":[1.4,1.1],"Escudo":[1.0,.3],"Armadura":[.2,2.0]}

static func stock()->Dictionary:
	var out:Dictionary={}
	for key in ITEMS:out[key]=0
	return out

static func empty_gear()->Dictionary:return {"weapon":"Milícia","shield":false,"armor":false}

static func produce(w,r:Dictionary,workers:Dictionary,forges:int)->void:
	if forges<=0:return
	var rate:float=(float(workers.get("Ferreiro",0))*1.8+float(workers.get("Artesão",0))*.65)*(1.5 if r.policy=="Defesa" else 1.0)
	r.forge_progress=minf(4.0,r.forge_progress+rate)
	var production:=0
	var limit:=maxi(4,ceili(r.population*.42))
	while r.forge_progress>=1.0 and production<5:
		var key: String=""
		var smallest:float=INF
		for item in ITEMS:
			var recipe:Array=RECIPES[item]
			if r.wood<recipe[0] or r.iron<recipe[1] or r.arsenal[item]>=limit:continue
			var relative:float=float(r.arsenal[item])/(1.25 if item in ["Lança","Espada","Escudo"] else .8)
			if relative<smallest:smallest=relative;key=item
		if key.is_empty() or r.gold<.35:break
		var cost:Array=RECIPES[key]
		r.wood-=cost[0];r.iron-=cost[1];r.gold-=.35
		r.arsenal[key]+=1;r.forge_progress-=1.0;production+=1
		r.last_forged[key]=int(r.last_forged.get(key,0))+1
	if production>0 and w.month%6==0:
		w.add_event("Arsenal",r.name+" ampliou o arsenal","Ferrarias fabricaram %d equipamentos neste mês. Madeira, ferro e tesouro foram utilizados."%production,[r.id])

static func equip(w,p:Dictionary,r:Dictionary)->void:
	var gear:Dictionary=p.gear
	if gear.weapon=="Milícia":
		var preferred:Array=["Lança","Espada","Arco","Machado","Besta"]
		# Stable variation rather than every soldier taking exactly the same role.
		var first:int=p.id%preferred.size()
		for n in range(preferred.size()):
			var key:String=preferred[(first+n)%preferred.size()]
			if r.arsenal[key]>0:
				r.arsenal[key]-=1;gear.weapon=key;break
	if not gear.shield and gear.weapon not in ["Arco","Besta"] and r.arsenal.Escudo>0:
		r.arsenal.Escudo-=1;gear.shield=true
	if not gear.armor and r.arsenal.Armadura>0:
		r.arsenal.Armadura-=1;gear.armor=true

static func recover(p:Dictionary,r:Dictionary)->void:
	var g:Dictionary=p.gear
	if g.weapon in WEAPONS:r.arsenal[g.weapon]+=1
	if g.shield:r.arsenal.Escudo+=1
	if g.armor:r.arsenal.Armadura+=1
	p.gear=empty_gear()

static func role(p:Dictionary)->String:
	match p.gear.weapon:
		"Espada":return "Espadachim"
		"Lança":return "Lanceiro"
		"Arco","Besta":return "Arqueiro"
		"Machado":return "Soldado de machado"
		_:return "Miliciano"

static func strength(w,a:Dictionary)->float:
	var total:=0.0
	for pid in a.soldiers:
		if not w.people.has(pid) or not w.people[pid].alive:continue
		var p:Dictionary=w.people[pid]
		var g:Dictionary=p.gear
		total+=(float(STRENGTH.get(g.weapon,.66))+(.12 if g.shield else 0)+(.22 if g.armor else 0))*(.75+p.training*.007)*(.65+p.health*.0035)
	return total*(a.morale/100.0)

static func roster(w,a:Dictionary)->Dictionary:
	var out:Dictionary={}
	for pid in a.soldiers:
		if not w.people.has(pid):continue
		var kind:String=role(w.people[pid]);out[kind]=int(out.get(kind,0))+1
	return out
