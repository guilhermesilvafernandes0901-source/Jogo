extends SceneTree
var failures:=0
func check(ok:bool,what:String):
	if ok:print("PASS UI: "+what)
	else:printerr("FAIL UI: "+what);failures+=1
func _initialize():call_deferred("run")
func run():
	root.size=Vector2i(1280,800)
	var game=load("res://legado09.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame;await process_frame
	print("Layout: ",root.size," viewport ",game.size," map ",game.map_view.size," bar ",game.tool_buttons["Lenhador"].get_global_rect())
	check(game.paused and game.sim.living().size()==10,"início pausado")
	check(game.map_view.size.x>=480 and game.map_view.size.y>=300,"mapa visível")
	check(not game.deck.visible,"sem barra inicial")
	game.select_person(2);await process_frame;await process_frame
	print("deck ",game.deck.get_global_rect()," map ",game.map_view.get_global_rect())
	check(game.tool_buttons.size()==7 and game.tool_buttons["Lenhador"].global_position.y>game.map_view.global_position.y+game.map_view.size.y-8,"sete ordens na barra inferior")
	check(game.deck.visible and game.deck.get_global_rect().end.x<=1280,"barra cabe na tela")
	for job in game.tool_buttons:
		game.tool_buttons[job].pressed.emit()
		check(game.job_mode==job and game.tool_buttons[job].icon.get_width()==32,"ordem e ícone "+job)
	game.select_person(2);game.tool_buttons["Lenhador"].pressed.emit()
	game.map_view.tile_clicked.emit(game.sim.nodes[0].tile)
	check(game.sim.person(2).target==0 and game.job_mode=="","ordem física por botão e alvo")
	game.tool_buttons["Caçador"].pressed.emit()
	var a=game.sim.animals.filter(func(a):return a.kind=="Cervo")[0]
	game.map_view.animal_clicked.emit(a.id)
	check(game.sim.person(2).role=="Caçador" and game.sim.person(2).target==a.id,"ordem animal na barra")
	game.open_tab("Animais");game.select_animal(a.id)
	check(game.chosen_animal==a.id and game.current_tab=="Animais","ficha animal")
	game.open_tab("Marcos")
	check(game.sidebar.get_child_count()>5,"marcos visíveis")
	game.begin_project("Poço")
	var tile=Vector2i(2,2)
	for y in range(20,30):
		for x in range(23,40):
			if not game.sim.blocked(Vector2i(x,y),Vector2i(2,2)):tile=Vector2i(x,y)
	var size=game.sim.buildings.size()
	game.map_view.tile_clicked.emit(tile)
	check(game.sim.buildings.size()==size+1,"posicionamento de nova obra")
	game.map_view.overview()
	check(game.map_view.zoom==1.0 and game.map_view.camera_center==game.map_view.WORLD*.5,"visão total")
	game.map_view.reset_view()
	game.next_day()
	check(game.sim.day==2,"dia manual")
	game.toggle_play()
	game._process(1.0)
	check(game.sim.tick>=5,"avanço em vários subticks")
	game.toggle_play()
	check(game.paused,"pausa")
	game.switch_view(true);game.select_realm(2)
	check(game.chosen_region==2 and game.map_view.regional,"reinos preservados")
	game.map_view.tile_clicked.emit(Vector2i.ZERO)
	check(not game.deck.visible,"fechar")
	game.sim.incident("pirates");game.show_event=true;game.refresh();game.event_choice(0);game.switch_view(false);await process_frame;await process_frame
	check(game.danger.visible,"aviso")
	print("FINAL UI ",failures," falhas")
	quit(failures)
