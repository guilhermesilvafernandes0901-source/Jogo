extends SceneTree

var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error("FALHA UI: "+msg)
		failures+=1

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	check(game.sim.realms.size()==4,"mundo inicial")
	check(game.tabs.get_tab_count()==5,"painéis de investigação")
	check(game.realm_select.item_count==4,"seletor de reinos")
	game.mode.pressed.emit()
	await process_frame
	check(game.sim.controlled_id==game.selected,"assumir governo")
	game.apply_policy.pressed.emit()
	game.mode.pressed.emit()
	check(game.sim.controlled_id==0,"voltar ao observador")
	var r:Dictionary=game.sim.realms[game.selected]
	game.select_person(r.leader)
	await process_frame
	check(game.tabs.current_tab==1 and not game.person_info.text.is_empty(),"ficha individual")
	game.select_city(r.cities[0])
	await process_frame
	check(game.tabs.current_tab==2 and not game.city_info.text.is_empty(),"ficha da cidade")
	for tab in range(game.tabs.get_tab_count()):
		game.tabs.current_tab=tab
		game.refresh()
		await process_frame
	game.open_form(true)
	await process_frame
	game.popup.confirmed.emit()
	game.popup.hide()
	game.open_form(false)
	await process_frame
	game.fields.name.text="Reino de teste"
	game.popup.confirmed.emit()
	game.popup.hide()
	var founded:=false
	for y in range(game.sim.HEIGHT):
		for x in range(game.sim.WIDTH):
			var p:=Vector2i(x,y)
			if game.sim.terrain[y*game.sim.WIDTH+x] in [1,2] and game.sim.owners[y*game.sim.WIDTH+x]==0:
				game.found(p)
				if not game.map.founding:
					founded=true
					break
		if founded:break
	check(founded and game.sim.realms.size()==5,"fundação pelo formulário")
	for i in range(30):
		game.sim.tick()
		await process_frame
	game.select_realm(game.sim.realms.keys()[0])
	game.refresh()
	check(not game.event_log.text.is_empty(),"crônica")
	check(game.map.size.x>300 and game.map.size.y>200,"dimensões do mapa")
	game.queue_free()
	await process_frame
	print("Teste interface: ",failures," falhas")
	quit(0 if failures==0 else 1)
