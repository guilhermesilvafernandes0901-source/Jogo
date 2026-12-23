extends SceneTree
const S=preload("res://scripts/legado08/sim.gd")
var errors:=0
func check(ok:bool,what:String):
	if ok:print("PASS: "+what)
	else:printerr("FAIL: "+what);errors+=1
func days(s,n:int):
	for i in range(n):
		while not s.events.is_empty():
			var r=s.resolve(0)
			if not r.begins_with("Decisão registrada"):s.resolve(1)
		s.step()
func free_site(s,kind:String)->Vector2i:
	for y in range(22,33):
		for x in range(23,44):
			var tile=Vector2i(x,y)
			if not s.blocked(tile,S.ITEMS[kind].size):return tile
	return Vector2i(3,3)
func _initialize():
	var s=S.new()
	check(S.MAP==Vector2i(64,48) and s.nodes.size()>180,"mapa ampliado e recursos")
	check(s.living().size()==10 and s.living().filter(func(p):return p.sex=="F").size()==5,"dez fundadores")
	check(s.animals.size()==34 and s.herd().size()==4,"fauna e rebanho iniciais")
	var wild=s.animal(0);var pos:Vector2=wild.pos
	s.advance_tick()
	check(wild.pos!=pos,"animais percorrem terreno")
	var wood=s.stock.wood;var stone=s.stock.stone
	days(s,5)
	check(s.metrics.wood>0 and s.metrics.stone>0 and s.metrics.food>0,"coleta e entrega preservadas")
	var deer=s.animals.filter(func(a):return a.kind=="Cervo")[0]
	check(s.assign_target(8,"Caçador",deer.id).begins_with("Ordem registrada"),"ordem de caça")
	days(s,6)
	check(not deer.alive and s.metrics.get("hunts",0)>0 and "hunt" in s.milestone,"caça, alimento e recompensa")
	var sheep=s.animals.filter(func(a):return a.kind=="Ovelha" and not a.domestic)[0]
	check(s.assign_target(9,"Pastor",sheep.id).begins_with("Ordem registrada"),"ordem de domesticação")
	days(s,8)
	check(sheep.domestic and s.metrics.get("tames",0)>0 and "tame" in s.milestone,"domesticação e recompensa")
	days(s,8)
	check(s.stock.wool>0,"coleta física de lã")
	check(s.order("Casa",free_site(s,"Casa")).begins_with("Obra autorizada"),"casa em terreno expandido")
	var b=s.buildings.back()
	check(s.assign_target(6,"Construtor",b.id).begins_with("Ordem registrada"),"ordem de obra")
	days(s,20)
	check(b.built and b.materials.wood==36 and b.materials.stone==12,"construção com entrega")
	check(s.order("Poço",free_site(s,"Poço")).begins_with("Obra autorizada"),"construção de poço")
	days(s,15)
	check(s.count_build("Poço")>=1 and "well" in s.milestone,"poço concluído e recompensa")
	var path="user://legado08_test_only.dat"
	check(s.save_game(path),"salvar novo jogo")
	var restored=S.new()
	check(restored.load_game(path) and restored.animals==s.animals and restored.people==s.people and restored.milestone==s.milestone,"preservação de animais, posição e marcos")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var economy=S.new()
	var route=economy.nav.get_id_path(Vector2i(28,21),Vector2i(33,26))
	check(not route.is_empty() and route.all(func(tile):return not economy.nav.is_point_solid(tile)),"navegação em células caminháveis")
	economy.add_building("Mercado",Vector2i(23,25),Vector2i(3,3),true)
	economy.stock.wool=10
	var gold:float=economy.stock.gold
	check(economy.sell_wool()=="Lã vendida." and economy.stock.wool==5 and economy.stock.gold==gold+18,"comércio de lã")
	check(economy.sell_wool()!="Lã vendida." and economy.stock.wool==5,"espera entre caravanas")
	var herd_before=economy.herd().size()
	for i in range(70):
		economy.day+=1;economy.animal_day()
	check(economy.herd().size()>herd_before and economy.herd().size()<=economy.pen_capacity(),"reprodução animal limitada ao curral")
	var migrants=S.new()
	days(migrants,18)
	check(migrants.living().size()==12,"acolhimento de viajantes e população crescente")
	var baseline=S.new()
	days(baseline,120)
	check(baseline.living().size()>=10 and baseline.stock.food>0,"sobrevivência 120 dias com decisões resolvidas")
	print("FINAL ",errors," falhas; população ",baseline.living().size(),"; alimentos ",baseline.stock.food,"; ouro ",baseline.stock.gold,"; mapa ",S.MAP)
	quit(errors)
