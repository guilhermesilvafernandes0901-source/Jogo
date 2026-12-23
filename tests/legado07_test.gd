extends SceneTree
const S=preload("res://scripts/legado07/sim.gd")
var failed:=0
func check(ok:bool,message:String):
	if ok:print("PASS: "+message)
	else:printerr("FAIL: "+message);failed+=1
func advance(s,days:int):
	for i in range(days):
		while not s.events.is_empty():
			var r=s.resolve(0)
			if not r.begins_with("Decisão registrada"):s.resolve(1)
		s.step()
func _initialize():
	var s=S.new()
	check(s.living().size()==10 and s.living().filter(func(p):return p.sex=="M").size()==5 and s.living().filter(func(p):return p.sex=="F").size()==5 and s.living().all(func(p):return p.age>=18),"10 adultos, 5 homens e 5 mulheres")
	check(s.person(s.ruler).role=="Governante" and s.heir==-1,"governante sem herdeiro inicial")
	var p=s.person(2);var node=s.nodes[0];var start:Vector2=p.pos;var before:float=s.stock.wood
	check(s.assign_target(p.id,"Lenhador",node.id).begins_with("Ordem registrada"),"ordem individual")
	s.advance_tick()
	check(p.pos!=start and s.stock.wood==before and node.amount==90,"movimento sem produção remota")
	var saw_cargo=false
	for i in range(47):
		s.advance_tick()
		if p.cargo>0 and p.cargo_kind=="wood":saw_cargo=true
	check(saw_cargo and s.metrics.wood>0 and s.stock.wood>before,"corte, carga, chegada ao armazém")
	check(s.metrics.stone>0 and s.metrics.food>0,"pedra e agricultura entregues")
	var bcount=s.buildings.size()
	check(s.order("Casa",Vector2i(17,15)).begins_with("Obra autorizada"),"autorizar casa")
	var site=s.buildings.back()
	check(s.buildings.size()==bcount+1 and site.materials.wood==0 and not site.built,"obra inicia sem materiais entregues")
	check(s.assign_target(6,"Construtor",site.id).begins_with("Ordem registrada"),"ordem direcionada à obra")
	advance(s,10)
	check(site.built and site.materials.wood==36 and site.materials.stone==12 and s.metrics.build_hauls>0,"entrega física antes da construção")
	check(s.marry(0,1)=="Casamento celebrado." and s.person(0).partner==1 and s.person(1).partner==0,"casamento e vínculos recíprocos")
	check(not s.marry(0,3).begins_with("Casamento celebrado"),"não permite casamento duplo")
	# Gestação já iniciada para testar nascimento sem depender do sorteio.
	s.person(1).pregnancy=s.day+2;s.person(1).other_parent=0
	var n=s.living().size()
	advance(s,1);check(s.living().size()==n,"gestação não gera filho instantâneo")
	advance(s,2)
	var baby=s.people.back()
	check(s.living().size()==n+1 and baby.parents.has(0) and baby.parents.has(1) and baby.age<1 and s.person(0).children.has(baby.id),"nascimento e genealogia")
	check(s.designate_heir(baby.id)=="Herdeiro designado.","designação de herdeiro")
	# Salvar durante um deslocamento / turno parcial.
	s.advance_tick()
	var saved_tick=s.tick;var saved_pos=s.person(2).pos
	var test_save="user://genesis_legado_v07_automated_test.dat"
	check(s.save_game(test_save),"salvamento v0.7")
	var loaded=S.new()
	check(loaded.load_game(test_save) and loaded.tick==saved_tick and loaded.person(2).pos==saved_pos and loaded.nodes==s.nodes and loaded.people==s.people,"restauração de recursos, famílias e turno parcial")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	var longrun=S.new()
	advance(longrun,120)
	check(longrun.living().size()>=10 and longrun.stock.food>0 and longrun.living().all(func(q):return q.health>50),"120 dias com configuração inicial e decisões resolvidas")
	var dynasty=S.new()
	dynasty.marry(0,1)
	advance(dynasty,210)
	check(dynasty.metrics.births>0 and dynasty.living().size()<=dynasty.home_capacity(),"concepção natural após casamento e crescimento limitado")
	print("FINAL ",failed," falhas; população ",longrun.living().size()," alimentos ",longrun.stock.food)
	quit(1 if failed else 0)
