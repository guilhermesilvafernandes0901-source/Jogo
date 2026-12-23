extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	if ok:print("PASS UI: "+label)
	else:printerr("FAIL UI: "+label);failures+=1
func _initialize():call_deferred("run")
func run():
	root.size=Vector2i(1280,800)
	var game=load("res://legado07.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame
	check(game.paused and game.sim.living().size()==10,"início pausado e dez fundadores")
	check(game.map_view.size.x>=480 and game.sidebar_scroll.size.y>250,"mapa e painel visíveis")
	game.map_view.person_clicked.emit(2)
	await process_frame
	check(game.chosen_person==2 and game.current_tab=="Pessoas","seleção individual")
	game.job_mode="Lenhador";game.map_view.order_mode=game.job_mode
	game.map_view.tile_clicked.emit(game.sim.nodes[0].tile)
	check(game.sim.person(2).target==0 and game.job_mode=="","ordem por clique no mapa")
	game.open_tab("Obras");game.choice_kind="Casa";game.map_view.placement="Casa"
	game.map_view.tile_clicked.emit(Vector2i(17,15))
	check(game.sim.buildings.size()==8 and game.chosen_building==7,"projeto por clique")
	game.next_day()
	check(game.sim.day==2,"avanço manual de um dia")
	game.toggle_play();check(not game.paused,"rodar")
	game._process(0.2);check(game.sim.tick>0,"simulação em subticks")
	game.toggle_play();check(game.paused,"pausar")
	game.switch_view(true);game.map_view.region_clicked.emit(2)
	check(game.chosen_region==2 and game.map_view.regional,"mapa regional preservado")
	print("UI FINAL ",failures," falhas")
	quit(failures)
