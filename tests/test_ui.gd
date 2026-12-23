extends SceneTree

var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error("FALHA UI: "+msg)
		failures+=1

func _initialize()->void:
	call_deferred("run")

func inside(game:Control,child:Control)->bool:
	var rect:=child.get_global_rect()
	return game.get_global_rect().grow(1).encloses(rect)

func click_map(game:Control,at:Vector2,ctrl:bool=false)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=at;e.ctrl_pressed=ctrl
	game.map._gui_input(e)

func run()->void:
	# Use an actual 16:10 logical viewport instead of headless's 64x64 default.
	root.size=Vector2i(1280,800)
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in range(5):await process_frame
	check(game.sim.realms.size()==4,"mundo inicial")
	check(game.tabs.get_tab_count()==5,"painéis de investigação")
	check(game.realm_select.item_count==4,"seletor de reinos")
	check(game.world_stats.people.text==str(game.sim.live_count()),"indicadores mundiais")
	check(game.realm_stats.population.text==str(game.sim.realms[game.selected].population),"indicadores do reino")
	check(game.map.size.x>=800 and game.map.size.y>=370,"área do mapa em 1280x800")
	check(inside(game,game.inspector_panel) and inside(game,game.map) and inside(game,game.event_log),"limites de viewport")
	check(game.map.hit_cities.size()==4 and game.map.map_tex!=null,"mapa renderizado")
	var before:Vector2=game.map.size
	game.focus_button.pressed.emit()
	for i in range(4):await process_frame
	check(game.map.size.x>before.x and game.map.size.y>before.y and not game.inspector_column.visible,"modo mapa ampliado")
	game.focus_button.pressed.emit()
	await process_frame
	check(game.inspector_column.visible and game.chronicle_panel.visible,"restaurar painéis")
	game.chronicle_toggle.pressed.emit()
	await process_frame
	check(not game.event_log.visible,"recolher crônica")
	game.chronicle_toggle.pressed.emit()
	await process_frame
	check(game.event_log.visible,"expandir crônica")
	game.mode.pressed.emit()
	await process_frame
	check(game.sim.controlled_id==game.selected,"assumir governo")
	game.apply_policy.pressed.emit()
	game.mode.pressed.emit()
	check(game.sim.controlled_id==0,"voltar ao observador")
	var r:Dictionary=game.sim.realms[game.selected]
	game.select_person(r.leader)
	await process_frame
	check(game.tabs.current_tab==1 and not game.person_info.text.is_empty() and game.person_portrait.texture!=null,"ficha individual")
	game.citizen_search.text=game.sim.people[r.leader].name
	game.citizen_search.text_changed.emit(game.citizen_search.text)
	await process_frame
	check(game.citizen_select.item_count>=1 and game.citizen_select.item_count<r.people.size(),"busca por nome")
	game.citizen_search.clear()
	game.citizen_search.text_changed.emit("")
	game.select_city(r.cities[0])
	await process_frame
	check(game.tabs.current_tab==2 and not game.city_info.text.is_empty() and game.city_portrait.texture!=null,"ficha da cidade")
	# Actual hit testing with high zoom and identifiable locations.
	game.map.zoom_at(10.0,game.map.size*.5)
	game.map.center_at(r.capital)
	game.map.queue_redraw()
	for i in range(5):await process_frame
	check(game.map.zoom>=10 and game.map.hit_people.size()>0 and game.map.city_blocks.size()>=1,"zoom e sprites de habitantes")
	var cid:int=r.cities[0]
	check(game.map.hit_cities.has(cid),"cidade localizada")
	if game.map.hit_cities.has(cid):
		click_map(game,game.map.hit_cities[cid],true)
		await process_frame
		check(game.city_id==cid and game.tabs.current_tab==2,"Ctrl+clique inspeciona cidade")
	var pid:int=game.map.hit_people.keys()[0] if not game.map.hit_people.is_empty() else 0
	if pid>0:
		click_map(game,game.map.hit_people[pid])
		await process_frame
		check(game.tabs.current_tab==1 and game.sim.people.has(game.person_id),"clique inspeciona habitante")
	for layer in ["Política","Terreno","Religião","Ideologia","Estabilidade"]:
		game.map.layer=layer;game.map.queue_redraw()
		await process_frame
	game.map.reset_camera()
	for tab in range(game.tabs.get_tab_count()):
		game.tabs.current_tab=tab
		game.refresh()
		await process_frame
		check(inside(game,game.tabs.get_tab_control(tab)),"tab dentro do viewport "+str(tab))
	game.open_form(true)
	await process_frame
	check(game.popup.size.x>=500 and game.popup.size.y<800,"formulário de edição")
	game.popup.confirmed.emit()
	game.popup.hide()
	game.open_form(false)
	await process_frame
	game.fields.name.text="Reino de teste"
	game.popup.confirmed.emit()
	game.popup.hide()
	await process_frame
	check(game.map.founding and game.cancel_button.visible,"modo fundação")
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
	await process_frame
	check(founded and game.sim.realms.size()==5 and not game.cancel_button.visible,"fundação pelo formulário")
	for i in range(30):
		game.sim.tick()
		await process_frame
	game.select_realm(game.sim.realms.keys()[0])
	game.refresh()
	check(not game.event_log.text.is_empty() and not game.event_links.is_empty(),"crônica com eventos investigáveis")
	if not game.event_links.is_empty():
		game.event_log.meta_clicked.emit(game.event_links.keys()[0])
		await process_frame
		check(game.sim.realms.has(game.selected) or game.sim.people.has(game.person_id),"navegação pela crônica")
	for resolution in [Vector2i(1024,640),Vector2i(1600,900),Vector2i(1280,800)]:
		root.size=resolution
		for i in range(3):await process_frame
		check(inside(game,game.inspector_panel) and inside(game,game.map),"layout "+str(resolution))
	# Empty worlds still render and show the correct empty metrics.
	game.sim.generate(93);game.selected=0;game.refresh()
	await process_frame
	check(game.world_stats.realms.text=="0" and game.identity_title.text=="Nenhum reino","estado vazio")
	game.queue_free()
	await process_frame
	print("Teste interface: ",failures," falhas")
	quit(0 if failures==0 else 1)
