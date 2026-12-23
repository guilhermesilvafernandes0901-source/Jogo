extends SceneTree
var failures:=0
func check(condition:bool,message:String):
	if not condition:failures+=1;push_error(message)
func _initialize():call_deferred("run")
func run():
	root.size=Vector2i(1280,800)
	var game=load("res://legacy.tscn").instantiate();root.add_child(game)
	await process_frame;await process_frame;await process_frame
	check(game.paused and game.sim.day==1,"Default paused")
	check(game.map_view.size.x>480 and game.map_view.size.y>340,"Map legible")
	print("Window ",root.size," map ",game.map_view.size," sidebar ",game.sidebar_scroll.size)
	game.select_person(4);await process_frame;check(game.chosen_person==4 and game.current_tab=="Pessoas","Citizen inspection")
	game.open_tab("Obras");game.choice_kind="Lavoura";game.map_view.placement="Lavoura";game.place_order(Vector2i(3,18));await process_frame;check(game.sim.buildings.size()==13,"UI places a building")
	game.next_day();await process_frame;check(game.sim.day==2,"Manual day")
	game.open_tab("Guerra");await process_frame;check(game.sidebar.get_child_count()>8,"Military recruits")
	game.switch_view(true);game.select_realm(2);await process_frame;check(game.map_view.regional and game.chosen_region==2,"Regional map selection")
	game.switch_view(false);game.select_building(12);await process_frame;check(game.chosen_building==12,"Construction inspection")
	for i in range(10):game.next_day()
	await process_frame;check(game.paused and game.show_event and game.sim.events[0].type=="tribute","Game automatically pauses at threat")
	game.event_choice(0);await process_frame;check(game.sim.events.is_empty(),"Resolve from panel")
	game.toggle_play();check(not game.paused,"Run explicitly")
	game.toggle_play();check(game.paused,"Pause explicitly")
	print("UI: ",failures," failures")
	quit(failures)
