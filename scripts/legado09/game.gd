extends Control
const Sim=preload("res://scripts/legado09/sim.gd")
const MapView=preload("res://scripts/legado09/map.gd")
const DISPLAY=preload("res://assets/fonts/GenesisDisplay.ttf")
const BG=Color("#1c2827")
const PANEL=Color("#263532")
const GOLD=Color("#d8bc82")
const TEXT=Color("#eee7d7")
const MUTED=Color("#aebbb0")
var sim=Sim.new(randi())
var map_view
var sidebar:VBoxContainer
var sidebar_scroll:ScrollContainer
var resource_line:HBoxContainer
var resources:Dictionary={}
var chronicle:Label
var objective:Label
var date_label:Label
var status:Label
var alert_label:Label
var play_button:Button
var tab_buttons:Dictionary={}
var world_button:Button
var village_button:Button
var current_tab:="Pessoas"
var chosen_person:=-1
var deck=PanelContainer.new()
var identity:Label
var activity:Label
var orders_open=false
var danger:Button
var chosen_animal:=-1

var inspector:PanelContainer
var live_action:Label
var tool_buttons:Dictionary={}

var job_mode:=""
var chosen_building:=-1
var chosen_region:=0
var choice_kind:=""
var paused:=true
var elapsed:=0.0
var speed:=1
var show_event:=false
var search_text:=""
var new_dialog:ConfirmationDialog
var stage_label:Label
var save_button:Button

func style(bg:Color,border:Color,rad:=5,pad:=8)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(rad);s.content_margin_left=pad;s.content_margin_right=pad;s.content_margin_top=pad;s.content_margin_bottom=pad;return s
func _ready()->void:
	var theme_custom=Theme.new();theme_custom.default_font_size=14
	theme_custom.set_color("font_color","Label",TEXT);theme_custom.set_color("font_color","Button",TEXT);theme_custom.set_color("font_hover_color","Button",Color.WHITE);theme_custom.set_color("font_pressed_color","Button",Color("#1c2925"));theme_custom.set_color("font_disabled_color","Button",Color("#84938b"));theme_custom.set_color("font_color","OptionButton",TEXT);theme_custom.set_color("font_color","LineEdit",TEXT);theme_custom.set_color("font_placeholder_color","LineEdit",MUTED)
	for state in ["normal","pressed","hover","focus","disabled"]:
		var box=style(Color("#344741"),Color("#4e6255"),4,7)
		if state=="hover":box=style(Color("#44574b"),GOLD,4,7)
		if state=="pressed":box=style(GOLD,Color("#f0d59e"),4,7)
		if state=="focus":box=style(Color.TRANSPARENT,GOLD,4,6)
		if state=="disabled":box=style(Color("#2b3934"),Color("#3d4a40"),4,7)
		theme_custom.set_stylebox(state,"Button",box);theme_custom.set_stylebox(state,"OptionButton",box)
	theme_custom.set_stylebox("normal","LineEdit",style(Color("#1f2d29"),Color("#4f6153"),4,7));theme_custom.set_stylebox("focus","LineEdit",style(Color("#24312d"),GOLD,4,7));theme_custom.set_color("font_color","PopupMenu",TEXT);theme_custom.set_stylebox("panel","PopupMenu",style(PANEL,Color("#667969"),3,4));theme_custom.set_stylebox("hover","PopupMenu",style(Color("#4b5b48"),GOLD,3,3))
	theme_custom.set_stylebox("panel","PanelContainer",style(PANEL,Color("#43574c"),6,12));theme_custom.set_stylebox("panel","Panel",style(PANEL,Color("#43574c"),5,8));theme_custom.set_constant("separation","VBoxContainer",8);theme_custom.set_constant("separation","HBoxContainer",8)
	theme=theme_custom
	var backdrop=ColorRect.new();backdrop.color=BG;backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT);backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(backdrop)
	var outer=MarginContainer.new();outer.set_anchors_and_offsets_preset(PRESET_FULL_RECT);outer.add_theme_constant_override("margin_left",9);outer.add_theme_constant_override("margin_right",9);outer.add_theme_constant_override("margin_top",7);outer.add_theme_constant_override("margin_bottom",7);add_child(outer)
	var layout=VBoxContainer.new();outer.add_child(layout);layout.add_theme_constant_override("separation",5)
	var header=HBoxContainer.new();layout.add_child(header);header.add_theme_constant_override("separation",11)
	var brand=VBoxContainer.new();brand.custom_minimum_size.x=170;brand.add_theme_constant_override("separation",0);header.add_child(brand)
	var t=Label.new();t.text="GENESIS";t.add_theme_font_override("font",DISPLAY);t.add_theme_font_size_override("font_size",28);t.add_theme_color_override("font_color",GOLD);brand.add_child(t)
	var sub=small("LEGADO  ·  v0.9",MUTED);brand.add_child(sub)
	resource_line=HBoxContainer.new();resource_line.size_flags_horizontal=SIZE_EXPAND_FILL;resource_line.add_theme_constant_override("separation",7);header.add_child(resource_line)
	for info in [["food","ALIMENTO"],["wood","MADEIRA"],["stone","PEDRA"],["gold","TESOURO"],["arms","ARMAS"],["wool","LÃ"],["pop","POVO"],["herd","REBANHO"]]:
		var panel=PanelContainer.new();panel.size_flags_horizontal=SIZE_EXPAND_FILL;panel.add_theme_stylebox_override("panel",style(Color("#293933"),Color("#45564a"),4,7));resource_line.add_child(panel)
		var col=VBoxContainer.new();col.add_theme_constant_override("separation",0);panel.add_child(col);col.add_child(small(info[1],MUTED,11));var val=Label.new();val.add_theme_font_size_override("font_size",20);val.add_theme_color_override("font_color",TEXT);col.add_child(val);resources[info[0]]=val
	var bar=HBoxContainer.new();layout.add_child(bar)
	village_button=button(bar,"Povoado",func():switch_view(false));world_button=button(bar,"Mapa regional",func():switch_view(true))
	button(bar,"Interiores",func():map_view.interiors=not map_view.interiors;map_view.queue_redraw());button(bar,"−",func():map_view.zoom_by(.83));button(bar,"+",func():map_view.zoom_by(1.2));button(bar,"Centro",func():map_view.reset_view());button(bar,"Mapa todo",func():map_view.overview())
	var stretch=Control.new();stretch.size_flags_horizontal=SIZE_EXPAND_FILL;bar.add_child(stretch)
	date_label=Label.new();bar.add_child(date_label)
	play_button=button(bar,"▶ Rodar",toggle_play);button(bar,"+1 dia",next_day)
	var sp=OptionButton.new();for n in [1,2,4,8]:sp.add_item("%d×"%n,n)
	sp.item_selected.connect(func(i):speed=sp.get_item_id(i));bar.add_child(sp)
	save_button=button(bar,"Salvar",save_action);button(bar,"Carregar",load_action);button(bar,"Nova",func():new_dialog.popup_centered())
	var target_panel=PanelContainer.new();target_panel.add_theme_stylebox_override("panel",style(Color("#354438"),Color("#877e55"),4,8));layout.add_child(target_panel)
	var target_line=HBoxContainer.new();target_panel.add_child(target_line);target_line.add_child(small("PRÓXIMO OBJETIVO",GOLD,11));objective=Label.new();objective.size_flags_horizontal=SIZE_EXPAND_FILL;objective.clip_text=true;target_line.add_child(objective);stage_label=small("",GOLD,12);target_line.add_child(stage_label)
	var main=HBoxContainer.new();main.size_flags_vertical=SIZE_EXPAND_FILL;layout.add_child(main)
	var map_panel=PanelContainer.new();map_panel.add_theme_stylebox_override("panel",style(Color("#212e28"),Color("#72816c"),3,2));map_panel.size_flags_horizontal=SIZE_EXPAND_FILL;map_panel.size_flags_vertical=SIZE_EXPAND_FILL;main.add_child(map_panel)
	map_view=MapView.new();map_view.sim=sim;map_view.custom_minimum_size=Vector2(480,300);map_panel.add_child(map_view)
	map_view.person_clicked.connect(select_person);map_view.building_clicked.connect(select_building);map_view.region_clicked.connect(select_realm);map_view.tile_clicked.connect(place_order);map_view.animal_clicked.connect(select_animal)
	var right=PanelContainer.new();inspector=right;right.custom_minimum_size.x=306;main.add_child(right)
	var right_col=VBoxContainer.new();right.add_child(right_col);right_col.add_theme_constant_override("separation",9)
	alert_label=small("",Color("#f3cdb1"),13);alert_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right_col.add_child(alert_label)
	sidebar_scroll=ScrollContainer.new();sidebar_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;sidebar_scroll.size_flags_vertical=SIZE_EXPAND_FILL;right_col.add_child(sidebar_scroll)
	sidebar=VBoxContainer.new();sidebar.size_flags_horizontal=SIZE_EXPAND_FILL;sidebar.add_theme_constant_override("separation",8);sidebar_scroll.add_child(sidebar)
	inspector.hide()
	danger=button(layout,"",func():switch_view(false);map_view.focus_at(sim.raid_pos()))
	danger.add_theme_stylebox_override("normal",style(Color("#69352f"),Color("#dc8360"),6,5))
	var tabs=HBoxContainer.new();tabs.add_theme_constant_override("separation",4);layout.add_child(tabs)
	layout.move_child(tabs,3)
	var frame=style(Color("#142523"),Color("#ad915d"),12,9)
	frame.shadow_size=5
	frame.shadow_color=Color("#00000055")
	deck.add_theme_stylebox_override("panel",frame)
	layout.add_child(deck)
	var command_row=HBoxContainer.new()
	deck.add_child(command_row)
	var bio=VBoxContainer.new()
	bio.custom_minimum_size.x=174
	bio.alignment=BoxContainer.ALIGNMENT_CENTER
	bio.add_theme_constant_override("separation",1)
	command_row.add_child(bio)
	bio.add_child(small("MORADOR  /  ORDENS",MUTED,10))
	identity=small("",GOLD,17)
	identity.clip_text=true
	bio.add_child(identity)
	activity=small("",TEXT,12)
	activity.clip_text=true
	bio.add_child(activity)
	for task in [["Lenhador","Madeira"],["Pedreiro","Pedra"],["Coletor","Frutos"],["Agricultor","Cultivar"],["Construtor","Construir"],["Caçador","Caçar"],["Pastor","Domesticar"]]:
		var job=task[0]
		var bt=button(command_row,task[1],func():start_job(job));bt.custom_minimum_size=Vector2(85,66);bt.size_flags_horizontal=SIZE_EXPAND_FILL;tool_buttons[job]=bt
		bt.icon=job_icon(tool_buttons.size()-1)
		bt.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		bt.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		bt.add_theme_font_size_override("font_size",13)
		bt.add_theme_stylebox_override("hover",style(Color("#405749"),GOLD,9,6))
		bt.tooltip_text=["Escolha uma árvore","Escolha uma rocha","Escolha um arbusto","Escolha uma lavoura ou horta","Escolha uma obra em andamento","Escolha um animal selvagem","Escolha uma ovelha, vaca ou galinha"][tool_buttons.size()-1]
	var project=OptionButton.new();project.custom_minimum_size.x=145;project.add_item("+ Nova obra")
	for k in Sim.ITEMS:project.add_item(k)
	project.item_selected.connect(func(i):
		if i>0:begin_project(project.get_item_text(i));project.select(0))
	command_row.add_child(project)
	button(command_row,"Fechar  ×",close_orders)

	for name in ["Pessoas","Governo","Obras","Animais","Marcos","Guerra","Dipl."]:
		var key=name;var b=button(tabs,key,func():open_tab(key));b.add_theme_font_size_override("font_size",13);b.size_flags_horizontal=SIZE_EXPAND_FILL;tab_buttons[key]=b
	button(tabs,"Painel",func():inspector.visible=not inspector.visible)

	layout.move_child(bar,1)
	var bottom=PanelContainer.new();bottom.add_theme_stylebox_override("panel",style(Color("#25332e"),Color("#47594a"),4,5));layout.add_child(bottom)
	var bc=VBoxContainer.new();bottom.add_child(bc);bc.add_theme_constant_override("separation",1)
	var bottom_line=HBoxContainer.new();bc.add_child(bottom_line);status=small("Selecione um morador, escolha uma ordem e clique no mapa. Espaço inicia o tempo.",GOLD,12);status.size_flags_horizontal=SIZE_EXPAND_FILL;status.clip_text=true;bottom_line.add_child(status);button(bottom_line,"Histórico",open_history)
	chronicle=Label.new();chronicle.add_theme_font_size_override("font_size",11);chronicle.clip_text=true;bc.add_child(chronicle)
	new_dialog=ConfirmationDialog.new();new_dialog.title="Novo senhorio";new_dialog.dialog_text="Iniciar uma nova história? A partida atual não salva será descartada.";new_dialog.confirmed.connect(reset_game);add_child(new_dialog)
	refresh()
func small(t:String,c:=MUTED,n:=13)->Label:
	var l=Label.new();l.text=t;l.add_theme_color_override("font_color",c);l.add_theme_font_size_override("font_size",n);return l
func button(parent:Node,t:String,fn:Callable,disabled:=false)->Button:
	var b=Button.new();b.text=t;b.disabled=disabled;b.focus_mode=Control.FOCUS_NONE;b.pressed.connect(fn);parent.add_child(b);return b
func para(t:String,c:=TEXT,n:=14,parent:Node=null)->Label:
	if parent==null:parent=sidebar
	var l=small(t,c,n);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=SIZE_EXPAND_FILL;parent.add_child(l);return l
func title(t:String,parent:Node=null)->void:
	if parent==null:parent=sidebar
	var l=para(t,GOLD,22,parent);l.add_theme_font_override("font",DISPLAY)
func heading(t:String,parent:Node=null)->void:
	if parent==null:parent=sidebar
	para(t,GOLD,12,parent)
func rule(parent:Node=null)->void:
	if parent==null:parent=sidebar
	var s=HSeparator.new();parent.add_child(s)
func meter(t:String,value:float,maxval:=100.0)->void:
	var line=HBoxContainer.new();sidebar.add_child(line);var l=small(t,TEXT,13);l.size_flags_horizontal=SIZE_EXPAND_FILL;line.add_child(l);line.add_child(small("%d / %d"%[int(value),int(maxval)],MUTED,12))
	var p=ProgressBar.new();p.max_value=maxval;p.value=value;p.show_percentage=false;p.custom_minimum_size.y=7;p.add_theme_stylebox_override("background",style(Color("#16211f"),Color("#374d41"),3,1));p.add_theme_stylebox_override("fill",style(Color("#aeae78"),Color("#d2c58f"),3,1));sidebar.add_child(p)
func row_action(t:String,sub:String,fn:Callable,disabled:=false):
	var c=PanelContainer.new();c.add_theme_stylebox_override("panel",style(Color("#2d4038"),Color("#435747"),4,8));sidebar.add_child(c);var v=VBoxContainer.new();v.add_theme_constant_override("separation",4);c.add_child(v);button(v,t,fn,disabled);para(sub,MUTED,12,v)
func clear_sidebar():
	for x in sidebar.get_children():sidebar.remove_child(x);x.queue_free()
func open_tab(which:String):
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	current_tab=which;show_event=false;job_mode="";map_view.order_mode=""
	if which=="Dipl.":map_view.regional=true
	elif which!="Guerra":map_view.regional=false
	if which!="Obras":choice_kind="";map_view.placement=""
	if which=="Pessoas":chosen_building=-1
	sidebar_scroll.scroll_vertical=0;refresh()
func switch_view(regional:bool):
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	job_mode="";map_view.order_mode="";map_view.regional=regional;choice_kind="";map_view.placement="";show_event=false
	if regional:current_tab="Dipl."
	elif current_tab=="Dipl.":current_tab="Governo"
	refresh()
func toggle_play():
	if not sim.events.is_empty():paused=true;show_event=true;refresh();return
	if sim.lost:return
	paused=not paused;elapsed=0;refresh(false)
func next_day():
	if not sim.events.is_empty():paused=true;show_event=true;refresh();return
	if not sim.lost:sim.step()
	if not sim.events.is_empty() or sim.lost:paused=true;show_event=true
	map_view.phase=.45;refresh()
func _process(delta:float)->void:
	if paused or sim.lost:return
	elapsed+=delta*speed
	if elapsed>=7.0/Sim.STEPS_PER_DAY:
		var old_day=sim.day
		var steps=0
		while elapsed>=7.0/Sim.STEPS_PER_DAY and steps<12 and sim.events.is_empty() and not sim.lost:
			elapsed-=7.0/Sim.STEPS_PER_DAY;sim.advance_tick();steps+=1
		# Eventos importantes interrompem a simulação antes de perdas continuadas.
		if not sim.events.is_empty() or sim.lost:paused=true;show_event=true;elapsed=0
		refresh(old_day!=sim.day or paused)
func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(play_button):
		paused=true;status.text="Tempo pausado ao sair da janela.";refresh(false)
func _unhandled_key_input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_SPACE:toggle_play();get_viewport().set_input_as_handled()
		elif e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not map_view.regional:
			var shift=Vector2.ZERO
			if e.keycode in [KEY_W,KEY_UP]:shift.y=-100
			elif e.keycode in [KEY_S,KEY_DOWN]:shift.y=100
			elif e.keycode in [KEY_A,KEY_LEFT]:shift.x=-100
			else:shift.x=100
			map_view.focus_at((map_view.camera_center+shift).clamp(Vector2.ZERO,MapView.WORLD));get_viewport().set_input_as_handled()
		elif e.keycode==KEY_ESCAPE:close_orders();get_viewport().set_input_as_handled()
func refresh(full:=true):
	for k in ["food","wood","stone","gold","arms","wool"]:resources[k].text=str(floori(sim.stock[k]));resources[k].add_theme_color_override("font_color",Color("#efab88") if k=="food" and sim.food_days()<4 else TEXT)
	resources.pop.text="%d / %d"%[sim.living().size(),sim.home_capacity()]
	resources.herd.text="%d / %d"%[sim.herd().size(),sim.pen_capacity()]
	date_label.text="Dia %d · Ano %d · %s"%[sim.day,sim.year(),sim.season()];objective.text=sim.target();stage_label.text="Senhorio" if sim.expanse==1 else ("Ducado" if sim.expanse==2 else "Reino")
	play_button.text="▶ Rodar" if paused else "Ⅱ Pausar";map_view.running=not paused and sim.events.is_empty() and not sim.lost
	map_view.selected_person=chosen_person if orders_open else -1;map_view.selected_animal=chosen_animal if current_tab=="Animais" else -1;map_view.selected_building=chosen_building;map_view.selected_region=chosen_region;map_view.queue_redraw()
	for key in tab_buttons:tab_buttons[key].add_theme_color_override("font_color",GOLD if current_tab==key else MUTED)
	village_button.add_theme_color_override("font_color",GOLD if not map_view.regional else MUTED);world_button.add_theme_color_override("font_color",GOLD if map_view.regional else MUTED)
	chronicle.text=sim.log_entries[0] if not sim.log_entries.is_empty() else ""
	update_deck()
	danger.visible=not sim.frontier.raid.is_empty()
	if danger.visible:
		var a=sim.frontier.raid
		danger.text="%s   /   %.1f dias até o saque    ·    Defesa %.1f    /    Força %d    ·    Localizar"%[a.title,2.0-a.ticks/float(Sim.STEPS_PER_DAY),sim.raid_defense(),a.force]
	if show_event or sim.lost:inspector.show()

	if is_instance_valid(live_action):
		var p=sim.person(chosen_person)
		if not p.is_empty():live_action.text="Agora: "+p.state+(" · carga %d %s"%[p.cargo,sim.resource_name(p.cargo_kind)] if p.cargo>0 else "")
	alert_label.visible=not sim.events.is_empty() or sim.lost
	if sim.lost:alert_label.text="O senhorio caiu. Inicie uma nova história."
	elif not sim.events.is_empty():alert_label.text="⚠ Decisão pendente · "+sim.events[0].title+" — tempo pausado"
	if not full:return
	var old_scroll=sidebar_scroll.scroll_vertical;clear_sidebar()
	if not sim.events.is_empty():
		if show_event or current_tab=="Governo":event_panel();return
		button(sidebar,"Responder ao conselho",func():show_event=true;refresh())
	match current_tab:
		"Governo":government_panel()
		"Pessoas":people_panel()
		"Obras":construction_panel()
		"Guerra":military_panel()
		"Dipl.":diplomacy_panel()
		"Animais":animal_panel()
		"Marcos":goals_panel()
	sidebar_scroll.set_deferred("scroll_vertical",old_scroll)
func event_panel():
	var e=sim.events[0];title(e.title);para(e.body,TEXT,15);rule();heading("DECISÃO DO GOVERNANTE")
	var options:Dictionary={"food":["Comprar provisões · 20 moedas","Reorganizar produção"],"tribute":["Pagar tributo","Recusar exigência"],"raid":["Negociar · 55 moedas","Enviar a defesa"],"coup":["Negociar · 35 moedas","Ceder ao conselho"],"notice":["Reconhecer novo governo"],"traveler":["Acolher · 18 alimentos","Deixar seguir"]}
	if e.has("options"):options[e.type]=e.options
	for i in range(options[e.type].size()):var n=i;button(sidebar,options[e.type][i],func():event_choice(n))
	button(sidebar,"Examinar povoado antes de decidir",func():current_tab="Pessoas";show_event=false;refresh())
	para("O relógio só avança depois que as decisões pendentes forem resolvidas.",MUTED,12)
func event_choice(i:int):
	status.text=sim.resolve(i);show_event=not sim.events.is_empty();paused=true;refresh()
func government_panel():
	var ruler=sim.person(sim.ruler);title(ruler.get("name","Sem governante"));para("Governa Vale de Auren · %d anos"%int(ruler.get("age",0)),MUTED)
	var heir=sim.person(sim.heir);para("Herdeiro: "+heir.get("name","Não designado"),TEXT,13);if_advisor();button(sidebar,"Ver ficha do governante",func():select_person(sim.ruler));rule()
	meter("Legitimidade",sim.legitimacy);meter("Satisfação do povo",sim.morale)
	para("Estoque cobre %.1f dias · saldo diário %+.1f"%[sim.food_days(),sim.last_food_net],GOLD if sim.food_days()>5 else Color("#eeb38e"),13)
	heading("PRIORIDADE DE GOVERNO")
	var option=OptionButton.new();for v in ["Equilíbrio","Abastecimento","Obras","Defesa","Domínio territorial"]:option.add_item(v)
	option.select(["Equilíbrio","Abastecimento","Obras","Defesa","Domínio territorial"].find(sim.policy));option.item_selected.connect(func(i):sim.policy=option.get_item_text(i);sim.add_log("Prioridade de governo: "+sim.policy);status.text="Prioridade atualizada.";refresh());sidebar.add_child(option)
	heading("TRIBUTAÇÃO · %d%%"%sim.tax);var tax_row=HBoxContainer.new();sidebar.add_child(tax_row)
	for v in [5,10,20,30]:var amount=v;var b=button(tax_row,"%d%%"%v,func():sim.tax=amount;sim.add_log("Tributação definida em %d%%."%amount);refresh());b.size_flags_horizontal=SIZE_EXPAND_FILL
	para("Tributos maiores financiam obras, mas reduzem lealdade e satisfação.",MUTED,12)
	rule();heading("CONSELHO DE DESENVOLVIMENTO")
	for s in [["Quarta casa",sim.count_build("Casa")>=4],["Primeira igreja",sim.count_build("Igreja")>=1],["Quartel e quatro soldados",sim.count_build("Quartel")>0 and sim.count_role("Soldado")>=4],["Primeiro aliado",sim.realms.any(func(r):return r.treaty=="Aliança")],["Novo domínio",sim.expanse>1]]:para(("✓  " if s[1] else "○  ")+s[0],TEXT if s[1] else MUTED,13)
func if_advisor():
	var a=sim.person(sim.advisor)
	if not a.is_empty() and a.alive:para("Conselheiro: "+a.name,MUTED,12)
func select_person(id:int):
	status.text="Escolha uma ordem e clique no alvo. Esc fecha a seleção."
	orders_open=true;inspector.show()
	job_mode="";map_view.order_mode="";chosen_person=id;chosen_building=-1;current_tab="Pessoas";show_event=false;choice_kind="";map_view.placement="";map_view.regional=false;sidebar_scroll.scroll_vertical=0;refresh()
func select_building(id:int):
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	chosen_building=id;current_tab="Obras";show_event=false;choice_kind="";map_view.placement="";sidebar_scroll.scroll_vertical=0;refresh()
func people_panel():
	var p=sim.person(chosen_person)
	if not p.is_empty():
		title(p.name);para("%d anos · %s · %s · %s"%[int(p.age),"Homem" if p.sex=="M" else "Mulher",p.role,p.trait],MUTED,14);para("Família %s · Fé %s"%[Sim.FAMILY[p.family%Sim.FAMILY.size()],p.faith],TEXT,12);para("Ambição: "+p.ambition,TEXT,13)
		meter("Saúde",p.health);meter("Fome",p.hunger);meter("Cansaço",p.fatigue);meter("Necessidade social",p.social);meter("Lealdade",p.loyalty)
		live_action=para("Agora: "+p.state,GOLD,14)
		if p.cargo>0:para("Carga: %d %s"%[p.cargo,sim.resource_name(p.cargo_kind)],GOLD,13)
		if p.pregnancy>=0:para("Gestação · previsão dia %d"%p.pregnancy,GOLD,13)
		for q in sim.living():
			if q.id!=p.id and p.bonds.get(q.id,0)>0:
				para("Afinidade com %s: %d%%"%[q.name,int(p.bonds[q.id])],MUTED,12)
		var partner=sim.person(p.partner)
		if not partner.is_empty():button(sidebar,"Cônjuge: "+partner.name,func():select_person(partner.id))
		for q in sim.people:
			if q.id!=p.id and (q.id in p.parents or p.id in q.parents):var person_id=q.id;button(sidebar,("Filho(a): " if p.id in q.parents else "Ascendente: ")+q.name,func():select_person(person_id))
		if p.alive and p.age>=18 and p.id!=sim.ruler :
			para("Ordens rápidas na barra inferior. Escolha o alvo no mapa.",GOLD,12)
			heading("OFÍCIO AUTOMÁTICO")
			var role=OptionButton.new();for q in Sim.ROLES:role.add_item(q)
			role.select(maxi(0,Sim.ROLES.find(p.role)));sidebar.add_child(role);button(sidebar,"Confirmar ofício",func():status.text=sim.set_role(p.id,role.get_item_text(role.selected));refresh())
			button(sidebar,"Nomear conselheiro",func():sim.advisor=p.id;sim.add_log(p.name+" foi nomeado conselheiro.");status.text="Conselheiro nomeado.";refresh())
		if p.alive and p.id!=sim.ruler:button(sidebar,"Conceder favor · 8 moedas",func():status.text=sim.grant_favor(p.id);refresh())
		var candidates=sim.marriage_candidates(p.id)
		if not candidates.is_empty():
			heading("CASAMENTO DINÁSTICO / FAMILIAR")
			var spouse=OptionButton.new();sidebar.add_child(spouse)
			for q in candidates:spouse.add_item(q.name,q.id)
			button(sidebar,"Celebrar casamento · 12 moedas",func():status.text=sim.marry(p.id,spouse.get_selected_id());refresh())
		if p.alive and p.id!=sim.ruler and p.family==sim.person(sim.ruler).get("family",-1):button(sidebar,"Designar herdeiro",func():status.text=sim.designate_heir(p.id);refresh())
		var home=sim.building(p.home);var work=sim.work_target(p)
		para("Moradia: %s · Trabalho: %s"%[home.get("kind","Sem casa"),work.get("kind","Sem trabalho")],MUTED,12)
		button(sidebar,"Localizar no mapa",func():map_view.focus_at(map_view.person_pos(p));map_view.regional=false)
	rule();heading("MORADORES · %d"%sim.living().size());var search=LineEdit.new();search.placeholder_text="Buscar nome ou profissão";search.text=search_text;sidebar.add_child(search)
	var holder=VBoxContainer.new();sidebar.add_child(holder);populate_people(holder,search_text)
	search.text_changed.connect(func(q):search_text=q;populate_people(holder,q))
func populate_people(holder:VBoxContainer,query:String):
	for child in holder.get_children():holder.remove_child(child);child.queue_free()
	for p in sim.living():
		if query!="" and (p.name+" "+p.role).to_lower().find(query.to_lower())<0:continue
		var id=p.id;button(holder,"%s  ·  %s"%[p.name,p.role],func():select_person(id))
func construction_panel():
	if chosen_building>=0:
		var b=sim.building(chosen_building)
		if not b.is_empty():
			title(b.kind);para("Em funcionamento" if b.built else "Construção em andamento",MUTED)
			if not b.built:
				para("Entregue: %d/%d madeira · %d/%d pedra"%[b.materials.wood,Sim.ITEMS[b.kind].wood,b.materials.stone,Sim.ITEMS[b.kind].stone],MUTED,12);meter("Execução",b.progress,b.required);button(sidebar,"Remover prioridade" if b.priority else "Tornar obra prioritária",func():b.priority=not b.priority;refresh())
			else:
				var workers=sim.living().filter(func(p):return sim.work_target(p).get("id",-1)==b.id)
				para("Pessoas associadas: %d"%workers.size(),MUTED,12)
				for p in workers:var id=p.id;button(sidebar,p.name,func():select_person(id))
			button(sidebar,"Voltar aos projetos",func():chosen_building=-1;refresh());rule()
	title("Projetos do senhorio");para("Escolha uma construção e clique no terreno. Materiais são reservados; construtores executam aos poucos.",MUTED,13)
	if choice_kind!="":para("Posicionando: "+choice_kind,GOLD,14);button(sidebar,"Cancelar posicionamento",func():choice_kind="";map_view.placement="";refresh())
	var queue=sim.buildings.filter(func(b):return not b.built)
	if not queue.is_empty():
		heading("OBRAS EM CURSO")
		for b in queue:var id=b.id;button(sidebar,"%s · %d%%"%[b.kind,int(b.progress/b.required*100)],func():select_building(id))
	var cats={"Infraestrutura":["Casa","Armazém","Mercado","Poço","Enfermaria"],"Produção":["Lavoura","Horta","Curral","Serraria","Pedreira","Ferraria"],"Comunidade e defesa":["Igreja","Quartel","Muralha"]}
	for cat in cats:
		heading(cat.to_upper())
		for k in cats[cat]:var kind=k;row_action(kind,sim.cost_text(kind)+" · trabalho %d"%Sim.ITEMS[kind].work,func():choice_kind=kind;map_view.placement=kind;map_view.regional=false;chosen_building=-1;status.text="Clique num terreno livre para posicionar "+kind.to_lower()+".";refresh(),not sim.can_afford(kind))
func place_order(tile:Vector2i):
	if job_mode!="":
		var id=-1
		if job_mode in ["Lenhador","Pedreiro","Coletor"]:
			for n in sim.nodes:
				if n.tile==tile:id=n.id;break
		else:
			for b in sim.buildings:
				if Rect2i(b.tile,b.size).has_point(tile):id=b.id;break
		status.text=sim.assign_target(chosen_person,job_mode,id)
		if status.text.begins_with("Ordem registrada"):job_mode="";map_view.order_mode=""
		refresh();return
	if choice_kind=="":close_orders();return
	var before=sim.buildings.size();status.text=sim.order(choice_kind,tile)
	if sim.buildings.size()>before:
		chosen_building=sim.buildings.back().id
		if choice_kind!="Muralha":choice_kind="";map_view.placement=""
	refresh()
func military_panel():
	title("Defesa do domínio");para("%d soldados · %d armas em estoque"%[sim.count_role("Soldado"),int(sim.stock.arms)],TEXT,15);para("Força defensiva: %.1f · Muralhas: %d"%[sim.power(),sim.count_build("Muralha")],GOLD,14)
	para("Treinamento avança diariamente; um quartel acelera o preparo. As armas são entregues aos habitantes recrutados.",MUTED,13)
	for p in sim.living():
		if p.role=="Soldado":var id=p.id;button(sidebar,"%s · treino %d%%"%[p.name,int(p.training)],func():select_person(id))
	rule();heading("RECRUTAMENTO")
	for p in sim.living():
		if p.age>=18 and p.role not in ["Soldado","Governante","Consorte","Criança"]:var id=p.id;row_action("Recrutar "+p.name.get_slice(" ",0),p.role+" · "+p.trait,func():status.text=sim.set_role(id,"Soldado");refresh(),sim.stock.arms<1)
func select_realm(index:int):
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	chosen_region=index;current_tab="Dipl.";show_event=false;map_view.regional=true;sidebar_scroll.scroll_vertical=0;refresh()
func diplomacy_panel():
	title("Reinos vizinhos");para("Você não governa o mundo. Estes domínios já existem e têm recursos, populações e exércitos próprios.",MUTED,13)
	var r=sim.realms[chosen_region];heading("%s"%r.title);para("%d habitantes · %d soldados"%[r.pop,r.army]);para("Relação: %+d · %s"%[r.relation,r.treaty],GOLD,14)
	heading("CORRESPONDÊNCIA")
	var pending=sim.frontier.letters.filter(func(l):return l.index==chosen_region)
	if pending.is_empty():
		para("3 moedas por envio · resposta em dois dias",MUTED,12)
		button(sidebar,"Enviar saudação · +6 relação",func():status.text=sim.send_letter(chosen_region,false);refresh())
		button(sidebar,"Solicitar patrulha · relação 30",func():status.text=sim.send_letter(chosen_region,true);refresh())
	else:para("Resposta prevista no dia %d"%pending[0].due,GOLD)
	if sim.frontier.support>sim.day:para("Patrulha até o dia %d · +8 defesa"%sim.frontier.support,GOLD)
	rule()
	for a in [["Presente","20 moedas · melhora relações"],["Comércio","16 moedas · compra 48 alimentos"],["Comprar armas","20 moedas · compra 3 armas"],["Aliança","Exige relação 50 · auxílio em defesa"],["Expandir","90 moedas, 100 madeira e defesa 20 (75/85 com Domínio territorial)"]]:var act=a[0];row_action(act,a[1],func():status.text=sim.diplomacy(chosen_region,act);refresh())
	rule();heading("OUTROS DOMÍNIOS")
	for i in range(sim.realms.size()):var idx=i;button(sidebar,sim.realms[i].name+" · %+d"%sim.realms[i].relation,func():select_realm(idx))
func open_history():
	var dialog=AcceptDialog.new();dialog.title="Crônica do senhorio";dialog.min_size=Vector2i(640,440);var history=RichTextLabel.new();history.text="\n\n".join(sim.log_entries);history.custom_minimum_size=Vector2(610,400);history.fit_content=false;dialog.add_child(history);add_child(dialog);dialog.confirmed.connect(dialog.queue_free);dialog.canceled.connect(dialog.queue_free);dialog.popup_centered()
func save_action():status.text="Partida salva." if sim.save_game() else "Não foi possível salvar a partida."
func load_action():
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	if sim.load_game():job_mode="";map_view.order_mode="";map_view.visual_positions.clear();map_view.animal_visual.clear();paused=true;show_event=not sim.events.is_empty();chosen_person=-1;chosen_building=-1;map_view.reset_view();status.text="Partida carregada. Tempo pausado.";refresh()
	else:status.text="Nenhum salvamento do Legado encontrado."
func reset_game():
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	job_mode="";map_view.order_mode="";map_view.visual_positions.clear();map_view.animal_visual.clear();sim.reset(randi());paused=true;elapsed=0;show_event=false;chosen_person=-1;chosen_building=-1;chosen_animal=-1;choice_kind="";map_view.placement="";map_view.reset_view();map_view.regional=false;current_tab="Pessoas";inspector.hide();status.text="Uma nova história começa.";refresh()


func start_job(job:String):
	var p=sim.person(chosen_person)
	if p.is_empty() or not p.alive or p.age<18 or p.id==sim.ruler:
		status.text="Escolha um trabalhador adulto em Pessoas.";return
	choice_kind="";map_view.placement="";map_view.regional=false;current_tab="Pessoas";job_mode=job;map_view.order_mode=job;status.text="Ordem para "+p.name.get_slice(" ",0)+": clique no alvo.";refresh()
func begin_project(kind:String):
	orders_open=false;inspector.show();job_mode="";map_view.order_mode=""
	job_mode="";map_view.order_mode="";choice_kind=kind;map_view.placement=kind;map_view.regional=false;current_tab="Obras";chosen_building=-1;status.text="Posicione "+kind+" num terreno desocupado.";refresh()
func select_animal(id:int):
	if job_mode in ["Caçador","Pastor"]:
		status.text=sim.assign_target(chosen_person,job_mode,id)
		if status.text.begins_with("Ordem registrada"):job_mode="";map_view.order_mode=""
		refresh();return
	orders_open=false;inspector.show()
	chosen_animal=id;current_tab="Animais";show_event=false;sidebar_scroll.scroll_vertical=0;refresh()
func animal_panel():
	title("Animais do vale")
	para("%d domesticados / %d vagas · %d selvagens"%[sim.herd().size(),sim.pen_capacity(),sim.animals.filter(func(a):return a.alive and not a.domestic).size()],GOLD,13)
	para("Selecione um adulto e use Caçar ou Domesticar. Um pastor cuida dos animais e recolhe lã, leite e ovos.",MUTED,13)
	var a=sim.animal(chosen_animal)
	if not a.is_empty() and a.alive:
		rule();title(a.kind)
		para(("Domesticado" if a.domestic else "Selvagem")+" · "+("Fêmea" if a.sex=="F" else "Macho"),TEXT,13)
		meter("Saúde",a.health);meter("Fome",a.hunger)
		if a.domestic:para("Produto disponível: %d"%a.product,GOLD,13)
		button(sidebar,"Localizar animal",func():map_view.focus_at(a.pos))
	rule();heading("CRIAÇÃO E COMÉRCIO")
	button(sidebar,"Construir curral",func():begin_project("Curral"))
	button(sidebar,"Designar selecionado como pastor",func():status.text=sim.set_role(chosen_person,"Pastor");refresh())
	button(sidebar,"Vender 5 lã · 18 moedas",func():status.text=sim.sell_wool();refresh())
	heading("REBANHO")
	for q in sim.herd():
		var id:int=q.id
		button(sidebar,q.kind+" · "+("Fêmea" if q.sex=="F" else "Macho"),func():select_animal(id);map_view.focus_at(sim.animal(id).pos))
	heading("FAUNA SELVAGEM")
	for q in sim.animals:
		if not q.alive or q.domestic:continue
		var id:int=q.id
		button(sidebar,q.kind+" #"+str(id+1),func():select_animal(id);map_view.focus_at(sim.animal(id).pos))
func goals_panel():
	title("Marcos do senhorio")
	para("Cumprir marcos concede recompensas ao tesouro. Não há limite de tempo.",MUTED,13)
	for g in sim.goals:
		para(("✓ " if g.id in sim.milestone else "○ ")+g.label+" · +%d moedas"%g.reward,GOLD if g.id in sim.milestone else TEXT,14)
	rule()
	heading("BALANÇO DA ALDEIA")
	para("Entregas: %d · caças: %d · domesticações: %d · nascimentos: %d"%[sim.metrics.hauls,sim.metrics.get("hunts",0),sim.metrics.get("tames",0),sim.metrics.births],MUTED,13)
	para("Clima: "+sim.season_weather+" · Poços: "+str(sim.count_build("Poço")),TEXT,13)

func close_orders():
	orders_open=false
	chosen_person=-1
	choice_kind=""
	map_view.placement=""
	job_mode=""
	map_view.order_mode=""
	if sim.events.is_empty():inspector.hide()
	status.text="Clique em um morador ou abra Pessoas."
	refresh()

func update_deck():
	if show_event and not sim.events.is_empty():sidebar_scroll.scroll_vertical=0
	var p=sim.person(chosen_person)
	if show_event or sim.lost or not p.get("alive",false):
		orders_open=false
		job_mode=""
		map_view.order_mode=""
	deck.visible=orders_open
	if not orders_open:return
	identity.text=p.name
	activity.text=p.role+" · "+p.state
	for k in tool_buttons:
		var b=tool_buttons[k]
		b.disabled=p.age<18 or p.id==sim.ruler
		var active=k==job_mode
		b.add_theme_stylebox_override("normal",style(Color("#55452c") if active else Color("#243a36"),GOLD if active else Color("#38544c"),9,6))
		b.add_theme_color_override("font_color",GOLD if active else TEXT)
	if p.age<18 or p.id==sim.ruler:activity.text=p.role+" · sem trabalho manual"

func job_icon(i:int)->Texture2D:
	var shapes=[
		'<path fill="#c89158" d="M14 21h4v9h-4z"/><path fill="#68b58a" d="M16 2L6 16h5L3 25h26l-8-9h5z"/><path fill="#b5d793" d="M16 2v21H7l7-9h-4z"/>',
		'<path fill="#879cab" d="M2 23l6-14 13-5 9 13-4 10H6z"/><path fill="#cee0e5" d="M8 9l13-5-4 12-15 7z"/><path fill="#556b80" d="M17 16l13 1-4 10z"/>',
		'<path fill="#95c879" d="M16 13Q4 12 5 2q12 0 11 11Q18 1 29 4q-2 10-13 9"/><circle cx="10" cy="17" r="7" fill="#ee937b"/><circle cx="22" cy="17" r="7" fill="#cc5150"/><circle cx="16" cy="23" r="7" fill="#ad394b"/>',
		'<path stroke="#e0ad57" stroke-width="3" d="M16 30V8"/><path fill="#ffda84" d="M16 12Q9 6 16 1q7 5 0 11M15 19Q5 18 5 8q10 1 10 11M17 19q10-1 10-11-10 1-10 11M15 28Q5 27 5 18q10 1 10 10M17 28q10-1 10-10-10 1-10 10"/>',
		'<path fill="#efcd98" d="M6 14h20v14H6z"/><path fill="#b66446" d="M1 15L16 2l15 13-3 3L16 9 4 18z"/><path fill="#654738" d="M13 18h7v10h-7z"/>',
		'<path fill="none" stroke="#efb66f" stroke-width="3" d="M4 4Q29 3 28 28"/><path stroke="#dfe8d8" stroke-width="2" d="M4 4l24 24M4 28L26 6"/><path fill="#e8ecdc" d="M18 5l10-2-2 10z"/>',
		'<g fill="#f8e9c6"><circle cx="7" cy="15" r="6"/><circle cx="15" cy="11" r="8"/><circle cx="22" cy="16" r="7"/><circle cx="13" cy="18" r="7"/></g><path stroke="#b28b66" stroke-width="3" d="M9 24v6m11-7v7"/><circle cx="24" cy="15" r="6" fill="#8d725d"/><circle cx="26" cy="14" r="1.3" fill="white"/>']
	var img=Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32">'+shapes[i]+'</svg>')
	return ImageTexture.create_from_image(img)
