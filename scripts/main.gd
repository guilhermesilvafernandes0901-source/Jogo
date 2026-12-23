extends Control
const SAVE_PATH:="user://genesis_world_v3.dat"
const LEGACY_SAVE_PATH:="user://genesis_world_v2.dat"
const MONTH_DURATION:=2.2
const R=preload("res://scripts/society_rules.gd")
const DISPLAY_FONT=preload("res://assets/fonts/GenesisDisplay.ttf")
const C_BG:=Color("#152321")
const C_PANEL:=Color("#202e2a")
const C_SURFACE:=Color("#2b3933")
const C_EDGE:=Color("#46554a")
const C_TEXT:=Color("#eee8d8")
const C_MUTED:=Color("#b8c4af")
const C_GOLD:=Color("#dfc28a")
const C_GREEN:=Color("#83bfa0")
var sim:=WorldSim.new()
var map:WorldMap
var date:Label
var summary:Label
var status:Label
var tabs:TabContainer
var realm_info:RichTextLabel
var person_info:RichTextLabel
var city_info:RichTextLabel
var society_info:RichTextLabel
var diplomacy_info:RichTextLabel
var event_log:RichTextLabel
var event_filter:OptionButton
var realm_select:OptionButton
var citizen_select:OptionButton
var city_select:OptionButton
var target_select:OptionButton
var mode:Button
var run_button:Button
var tax:SpinBox
var priority:OptionButton
var apply_policy:Button
var edit_profile:Button
var revolt_button:Button
var dip_buttons:Array[Button]=[]
var selected:=0
var person_id:=0
var city_id:=0
var army_id:=0
var speed:=1
var elapsed:=0.0
var running:=false
var popup:ConfirmationDialog
var fields:Dictionary={}
var pending:Dictionary={}
var edit_mode:=false
var profile_target:=0
var intervention_button:Button
var intervention_dialog:ConfirmationDialog
var intervention_action:OptionButton
var intervention_resource:OptionButton
var intervention_amount:SpinBox
var intervention_target:Label
var intervention_resource_row:HBoxContainer
var intervention_amount_row:HBoxContainer
var intervention_hint:Label
var intervention_id:=0
var intervention_person:=0
var intervention_city:=0
var surrender_button:Button

var selector_signature: int=0
var citizen_signature:int=0
var city_signature:int=0
var log_signature:int=0
var refresh_pending:=false
var world_stats:Dictionary={}
var realm_stats:Dictionary={}
var stability_bar:ProgressBar
var legitimacy_bar:ProgressBar
var stability_label:Label
var legitimacy_label:Label
var identity_title:Label
var identity_subtitle:Label
var identity_color:ColorRect
var mode_label:Label
var zoom_label:Button
var hover_label:Label
var cancel_button:Button
var citizen_search:LineEdit
var chronicle_body:RichTextLabel
var chronicle_toggle:Button
var event_links:Dictionary={}
var layer_description:Label
var speed_box:OptionButton
var names_toggle:CheckButton
var population_bar:HBoxContainer
var map_toolbar:HBoxContainer
var inspector_panel:PanelContainer
var inspector_column:VBoxContainer
var chronicle_panel:PanelContainer
var focus_button:Button
var map_focus:=false
var person_portrait:TextureRect
var person_heading:Label
var person_subheading:Label
var person_mood_bar:ProgressBar
var person_mood_value:Label
var person_loyalty_bar:ProgressBar
var person_loyalty_value:Label
var city_portrait:TextureRect
var city_heading:Label
var city_subheading:Label
var person_routine_label:Label
var selected_site:=""
var routine_label_time:=0.0

func _ready()->void:
	_build_ui()
	sim.changed.connect(func():refresh_pending=true)
	sim.generate(42)
	sim.demo()
	if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
	status.text="Pequenos povoados · observe as fazendas e os moradores · tempo pausado"
	refresh()
	call_deferred("_initial_village_view")

func _initial_village_view()->void:
	await get_tree().process_frame
	await get_tree().process_frame
	if sim.realms.has(selected):
		map.zoom=8.0
		map.center_at(sim.realms[selected].capital)

func _process(delta:float)->void:
	if running:
		elapsed+=delta*speed
		# Bound work per real frame; simulation time catches up without a render freeze.
		var ticks:=0
		while elapsed>=MONTH_DURATION and ticks<5:
			elapsed-=MONTH_DURATION
			sim.tick()
			ticks+=1
		map.fraction=clampf(elapsed/MONTH_DURATION,0,1)
	else:map.fraction=1.0
	if refresh_pending:refresh()
	routine_label_time+=delta
	if routine_label_time>=.35:
		routine_label_time=0.0
		if is_instance_valid(tabs) and tabs.current_tab==1:_refresh_routine_label()

func _style(bg:Color,border:Color,width:int=1,radius:int=6,pad_x:int=9,pad_y:int=5)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg;s.set_border_width_all(width);s.border_color=border;s.set_corner_radius_all(radius)
	s.content_margin_left=pad_x;s.content_margin_right=pad_x;s.content_margin_top=pad_y;s.content_margin_bottom=pad_y
	return s

func _button(parent:Container,label:String,action:Callable,primary:bool=false)->Button:
	var b:=Button.new()
	b.text=label;b.custom_minimum_size.y=31;b.pressed.connect(action);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if primary:
		b.add_theme_stylebox_override("normal",_style(Color("#b5a06c"),Color("#d9c492"),1,5))
		b.add_theme_stylebox_override("hover",_style(Color("#dac28a"),Color("#ebd5a5"),1,5))
		b.add_theme_stylebox_override("pressed",_style(Color("#9d895a"),Color("#cbb47d"),1,5))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(state,Color("#202a23"))
	parent.add_child(b);return b

func _label(parent:Container,value:String,font_size:int=14,color:Color=C_TEXT)->Label:
	var l:=Label.new();l.text=value;l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l);return l

func _spacer(parent:Container)->Control:
	var n:=Control.new()
	n.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(n)
	return n

func _option(parent:Container,values:Array)->OptionButton:
	var o:=OptionButton.new()
	for s in values:o.add_item(str(s))
	o.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	o.custom_minimum_size.y=30
	o.fit_to_longest_item=false
	o.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	o.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	parent.add_child(o);return o

func _rich(parent:Container,min_height:int=60)->RichTextLabel:
	var t:=RichTextLabel.new();t.bbcode_enabled=true;t.scroll_active=true;t.selection_enabled=true
	t.size_flags_vertical=Control.SIZE_EXPAND_FILL;t.custom_minimum_size.y=min_height
	t.add_theme_constant_override("line_separation",4)
	parent.add_child(t);return t

func _panel(parent:Container,pad:int=10)->VBoxContainer:
	var p:=PanelContainer.new()
	p.add_theme_stylebox_override("panel",_style(C_PANEL,C_EDGE,1,7,pad,pad))
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",8);p.add_child(v);return v

func _tab(name:String)->VBoxContainer:
	var v:=VBoxContainer.new();v.name=name;v.add_theme_constant_override("separation",7)
	tabs.add_child(v);return v

func _metric(parent:Container,key:String,title:String,store_in:Dictionary,accent:Color=C_TEXT)->void:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_style(Color("#293a32"),Color("#405346"),1,5,10,5))
	parent.add_child(panel)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",2);panel.add_child(v)
	_label(v,title,11,C_MUTED)
	var value:=_label(v,"—",21,accent)
	value.add_theme_font_override("font",DISPLAY_FONT)
	store_in[key]=value

func _world_metric(parent:Container,key:String,title:String,accent:Color=C_TEXT)->void:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_style(C_PANEL,C_EDGE,1,5,9,5))
	parent.add_child(panel)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",7);panel.add_child(row)
	var value:=_label(row,"—",20,accent);value.add_theme_font_override("font",DISPLAY_FONT)
	world_stats[key]=value
	_label(row,title,11,C_MUTED)

func _meter(parent:Container,title:String,color:Color)->Array:
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",3);parent.add_child(column)
	var row:=HBoxContainer.new();column.add_child(row)
	_label(row,title,12,C_MUTED);_spacer(row)
	var value:=_label(row,"—",12,C_TEXT)
	var p:=ProgressBar.new()
	p.custom_minimum_size.y=8;p.show_percentage=false;p.max_value=100
	p.add_theme_stylebox_override("background",_style(Color("#172822"),Color("#4c5d50"),1,3,0,0))
	p.add_theme_stylebox_override("fill",_style(color,color,0,3,0,0))
	column.add_child(p)
	return [p,value]

func _portrait(parent:Container)->Array:
	var p:=PanelContainer.new()
	p.add_theme_stylebox_override("panel",_style(Color("#1b2c25"),C_EDGE,1,5,5,5))
	parent.add_child(p)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",7);p.add_child(row)
	var texture:=TextureRect.new()
	texture.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.custom_minimum_size=Vector2(48,48)
	row.add_child(texture)
	var names:=VBoxContainer.new();names.size_flags_horizontal=Control.SIZE_EXPAND_FILL;names.size_flags_vertical=Control.SIZE_SHRINK_CENTER;row.add_child(names)
	var title:=_label(names,"—",16,C_TEXT);title.add_theme_font_override("font",DISPLAY_FONT);title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var subtitle:=_label(names,"",12,C_MUTED);subtitle.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return [texture,title,subtitle]

func _theme_game()->Theme:
	var th:=Theme.new();th.default_font_size=14
	th.set_color("font_color","Label",C_TEXT)
	th.set_color("default_color","RichTextLabel",C_TEXT)
	th.set_color("font_color","Button",C_TEXT)
	th.set_color("font_hover_color","Button",Color.WHITE)
	th.set_color("font_pressed_color","Button",C_GOLD)
	th.set_color("font_focus_color","Button",C_TEXT)
	th.set_color("font_disabled_color","Button",Color("#77867b"))
	for kind in ["Button","OptionButton","CheckButton"]:
		th.set_stylebox("normal",kind,_style(C_SURFACE,C_EDGE,1,5))
		th.set_stylebox("hover",kind,_style(Color("#3b5145"),Color("#81937d"),1,5))
		th.set_stylebox("pressed",kind,_style(Color("#344f40"),Color("#acba8e"),1,5))
		th.set_stylebox("disabled",kind,_style(Color("#23332d"),Color("#3f4a40"),1,5))
		var focus:=_style(Color.TRANSPARENT,C_GOLD,1,5,0,0)
		th.set_stylebox("focus",kind,focus)
		th.set_color("font_color",kind,C_TEXT)
		th.set_color("font_hover_color",kind,Color.WHITE)
		th.set_color("font_disabled_color",kind,Color("#87958b"))
	th.set_stylebox("normal","LineEdit",_style(Color("#172923"),C_EDGE,1,5))
	th.set_stylebox("focus","LineEdit",_style(Color("#172923"),C_GOLD,1,5))
	th.set_stylebox("read_only","LineEdit",_style(Color("#22352c"),C_EDGE,1,5))
	th.set_color("font_color","LineEdit",C_TEXT)
	th.set_color("font_placeholder_color","LineEdit",Color("#91a397"))
	th.set_stylebox("panel","PanelContainer",_style(C_PANEL,C_EDGE,1,6))
	th.set_stylebox("panel","PopupMenu",_style(Color("#26382f"),Color("#718176"),1,6))
	th.set_stylebox("hover","PopupMenu",_style(Color("#425a49"),Color("#425a49"),0,3))
	th.set_color("font_color","PopupMenu",C_TEXT)
	th.set_color("font_hover_color","PopupMenu",Color.WHITE)
	th.set_constant("v_separation","PopupMenu",6)
	th.set_stylebox("panel","TabContainer",_style(Color("#22322b"),C_EDGE,1,5,8,8))
	th.set_stylebox("tab_selected","TabContainer",_style(Color("#334b3d"),Color("#879b77"),1,4,7,7))
	th.set_stylebox("tab_unselected","TabContainer",_style(Color("#24352d"),C_EDGE,1,4,7,7))
	th.set_stylebox("tab_hovered","TabContainer",_style(Color("#405749"),Color("#879b77"),1,4,7,7))
	th.set_color("font_selected_color","TabContainer",C_GOLD)
	th.set_color("font_unselected_color","TabContainer",C_MUTED)
	th.set_color("font_hovered_color","TabContainer",C_TEXT)
	th.set_font_size("font_size","TabContainer",12)
	th.set_constant("side_margin","TabContainer",0)
	th.set_stylebox("scroll","VScrollBar",_style(Color("#1b2c25"),Color("#314237"),1,3,0,0))
	th.set_stylebox("grabber","VScrollBar",_style(Color("#6b876e"),Color("#6b876e"),0,3,0,0))
	th.set_stylebox("grabber_highlight","VScrollBar",_style(Color("#90a58a"),Color("#90a58a"),0,3,0,0))
	th.set_stylebox("grabber_pressed","VScrollBar",_style(C_GOLD,C_GOLD,0,3,0,0))
	th.set_stylebox("panel","AcceptDialog",_style(C_PANEL,C_EDGE,1,7,12,12))
	th.set_stylebox("embedded_border","Window",_style(C_PANEL,Color("#b19d70"),1,7,10,10))
	th.set_color("title_color","Window",C_GOLD)
	return th

func _set_running(value:bool)->void:
	running=value
	map.animating=value
	map.queue_redraw()
	run_button.text="Ⅱ Pausar" if running else "▶ Rodar"
	status.text="Simulação em andamento" if running else "Simulação pausada"
	if not running:map.fraction=1.0

func _toggle_chronicle()->void:
	event_log.visible=not event_log.visible
	chronicle_toggle.text="Recolher" if event_log.visible else "Expandir"

func _toggle_map_focus()->void:
	map_focus=not map_focus
	inspector_column.visible=not map_focus
	chronicle_panel.visible=not map_focus
	focus_button.text="Restaurar painéis" if map_focus else "Ampliar mapa"
	map.queue_redraw()

func _build_ui()->void:
	theme=_theme_game()
	var bg:=ColorRect.new();bg.color=C_BG;bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(bg)
	var root:=MarginContainer.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:root.add_theme_constant_override("margin_"+side,10)
	add_child(root)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",8);root.add_child(v)
	# Global time controls share one quiet header.
	var top:=PanelContainer.new();top.add_theme_stylebox_override("panel",_style(C_PANEL,C_EDGE,1,7,12,7));v.add_child(top)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",9);top.add_child(header)
	var brand_box:=VBoxContainer.new();brand_box.add_theme_constant_override("separation",0);header.add_child(brand_box)
	var brand:=_label(brand_box,"Genesis",27,C_GOLD);brand.add_theme_font_override("font",DISPLAY_FONT)
	_label(brand_box,"Mundos & Civilizações",11,C_MUTED)
	_spacer(header)
	mode_label=_label(header,"OBSERVADOR",12,C_GREEN);mode_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;mode_label.custom_minimum_size.x=122
	_spacer(header)
	date=_label(header,"Ano 1 · Mês 01",17,C_GOLD)
	date.add_theme_font_override("font",DISPLAY_FONT)
	run_button=_button(header,"▶ Rodar",func():_set_running(not running),true)
	run_button.tooltip_text="Rodar ou pausar • Espaço"
	_button(header,"+1 mês",func():sim.tick()).tooltip_text="Avançar um mês sem alterar a velocidade"
	speed_box=_option(header,["1×","4×","12×","36×"]);speed_box.size_flags_horizontal=Control.SIZE_FILL;speed_box.custom_minimum_size.x=66
	speed_box.tooltip_text="Velocidade da simulação"
	speed_box.item_selected.connect(func(i):speed=[1,4,12,36][i])
	_button(header,"Salvar",func():status.text="Mundo salvo." if sim.save_to(SAVE_PATH)==OK else "Falha ao salvar.")
	_button(header,"Carregar",func():
		_set_running(false)
		var path:=SAVE_PATH if FileAccess.file_exists(SAVE_PATH) else LEGACY_SAVE_PATH
		var err:=sim.load_from(path)
		if err==OK:
			selected=0;person_id=0;city_id=0;army_id=0;selector_signature=0;citizen_signature=0;city_signature=0;log_signature=0
			map.selected=0;map.selected_person=0;map.founding=false;map.granting=false;pending.clear();map.routine_clock=18.0;map.reset_camera();selected_site=""
			if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
		status.text=("Mundo antigo carregado. Salvar criará um arquivo separado." if path==LEGACY_SAVE_PATH else "Mundo carregado.") if err==OK else "Não há salvamento compatível. O arquivo antigo não é sobrescrito."
	)
	var main:=HBoxContainer.new();main.size_flags_vertical=Control.SIZE_EXPAND_FILL;main.add_theme_constant_override("separation",10);v.add_child(main)
	var left:=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_theme_constant_override("separation",7);main.add_child(left)
	var metrics:=HBoxContainer.new();metrics.add_theme_constant_override("separation",6);left.add_child(metrics)
	_world_metric(metrics,"realms","REINOS",C_GOLD)
	_world_metric(metrics,"cities","CIDADES")
	_world_metric(metrics,"people","HABITANTES",C_GREEN)
	_world_metric(metrics,"armies","EXÉRCITOS",Color("#e6b099"))
	# Map toolbar, canvas and a context-sensitive navigation footer.
	var map_panel:=_panel(left,7)
	map_toolbar=HBoxContainer.new();map_toolbar.add_theme_constant_override("separation",5);map_panel.add_child(map_toolbar)
	_button(map_toolbar,"+ Fundar reino",func():open_form(false),true)
	_button(map_toolbar,"Novo mundo",confirm_new_world)
	cancel_button=_button(map_toolbar,"Cancelar",func():map.founding=false;map.granting=false;pending.clear();status.text="Intervenção cancelada.";refresh_pending=true)
	cancel_button.hide()
	_spacer(map_toolbar)
	var layer:=_option(map_toolbar,["Política","Terreno","Religião","Ideologia","Estabilidade"])
	layer.custom_minimum_size.x=119;layer.size_flags_horizontal=Control.SIZE_SHRINK_END
	layer.tooltip_text="Camada de informação do mapa"
	layer.item_selected.connect(func(i):
		map.layer=layer.get_item_text(i)
		map.queue_redraw()
		_update_layer_description())
	var people_toggle:=CheckButton.new();people_toggle.text="Pessoas";people_toggle.button_pressed=true;people_toggle.tooltip_text="Mostrar ou ocultar moradores";map_toolbar.add_child(people_toggle)
	people_toggle.toggled.connect(func(b):map.show_people=b;map.queue_redraw())
	names_toggle=CheckButton.new();names_toggle.text="Nomes";names_toggle.button_pressed=true;names_toggle.tooltip_text="Mostrar ou ocultar nomes de cidades e reinos";map_toolbar.add_child(names_toggle)
	names_toggle.toggled.connect(func(b):map.show_labels=b;map.queue_redraw())
	map=WorldMap.new();map.sim=sim;map.size_flags_horizontal=Control.SIZE_EXPAND_FILL;map.size_flags_vertical=Control.SIZE_EXPAND_FILL;map.custom_minimum_size=Vector2(350,250)
	map.tile_clicked.connect(found);map.realm_selected.connect(select_realm);map.person_selected.connect(select_person);map.city_selected.connect(select_city);map.army_selected.connect(select_army);map.site_selected.connect(select_site)
	map_panel.add_child(map)
	var nav:=HBoxContainer.new();nav.add_theme_constant_override("separation",5);map_panel.add_child(nav)
	_button(nav,"−",func():map.zoom_at(map.zoom/1.22,map.size*.5)).tooltip_text="Afastar"
	zoom_label=_button(nav,"100%",func():map.reset_camera());zoom_label.custom_minimum_size.x=72;zoom_label.tooltip_text="Voltar à vista geral"
	_button(nav,"+",func():map.zoom_at(map.zoom*1.22,map.size*.5)).tooltip_text="Aproximar"
	_button(nav,"Povoado",func():
		if sim.realms.has(selected):map.zoom=8.0;map.center_at(sim.realms[selected].capital)
		else:map.reset_camera()).tooltip_text="Aproximar a capital para observar casas, fazendas e habitantes"
	hover_label=_label(nav,"Roda: zoom  ·  Arraste com botão direito",11,C_MUTED);hover_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;hover_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	focus_button=_button(nav,"Ampliar mapa",_toggle_map_focus);focus_button.tooltip_text="Ocultar ou restaurar os painéis de inspeção e crônica"
	map.hover_changed.connect(func(message):hover_label.text=message;hover_label.tooltip_text=message)
	map.view_changed.connect(func(z):zoom_label.text="%d%%"%roundi(z*100))
	layer_description=_label(map_panel,"",11,C_MUTED);layer_description.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_update_layer_description()
	layer_description.hide()
	# Chronology is part of the exploration pane, not a separate wall of text.
	var log_box:=_panel(left,7);log_box.get_parent().size_flags_vertical=Control.SIZE_FILL
	chronicle_panel=log_box.get_parent()
	var log_header:=HBoxContainer.new();log_header.add_theme_constant_override("separation",6);log_box.add_child(log_header)
	_label(log_header,"Crônica",17,C_GOLD).add_theme_font_override("font",DISPLAY_FONT)
	_spacer(log_header)
	event_filter=_option(log_header,["Todos os eventos","Reino selecionado","Guerras e política","Pessoas e cidades"])
	event_filter.custom_minimum_size.x=157;event_filter.size_flags_horizontal=Control.SIZE_FILL
	event_filter.item_selected.connect(func(_i):log_signature=0;refresh_pending=true)
	chronicle_toggle=_button(log_header,"Expandir",_toggle_chronicle)
	event_log=_rich(log_box,86);event_log.size_flags_vertical=Control.SIZE_FILL
	event_log.hide()
	event_log.meta_clicked.connect(_open_event)
	# The inspector spans the usable height and uses compact, consistently styled tabs.
	var right:=VBoxContainer.new();right.custom_minimum_size.x=382;right.add_theme_constant_override("separation",7);main.add_child(right)
	inspector_column=right
	var insp:=_panel(right,10);inspector_panel=insp.get_parent()
	var inspector_head:=HBoxContainer.new();insp.add_child(inspector_head)
	_label(inspector_head,"Inspecionar",18,C_GOLD).add_theme_font_override("font",DISPLAY_FONT);_spacer(inspector_head)
	realm_select=_option(inspector_head,["Selecione um reino"]);realm_select.custom_minimum_size.x=172;realm_select.size_flags_horizontal=Control.SIZE_FILL
	realm_select.item_selected.connect(func(i):var id:=realm_select.get_item_id(i);if_valid_select(id))
	var identity:=HBoxContainer.new();identity.add_theme_constant_override("separation",9);insp.add_child(identity)
	identity_color=ColorRect.new();identity_color.custom_minimum_size=Vector2(6,44);identity_color.color=C_GOLD;identity.add_child(identity_color)
	var names:=VBoxContainer.new();names.add_theme_constant_override("separation",2);names.size_flags_horizontal=Control.SIZE_EXPAND_FILL;identity.add_child(names)
	identity_title=_label(names,"Selecione um reino",23);identity_title.add_theme_font_override("font",DISPLAY_FONT);identity_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	identity_subtitle=_label(names,"",12,C_MUTED);identity_subtitle.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	intervention_button=_button(identity,"Intervir",open_intervention,true)
	intervention_button.tooltip_text="Poderes do observador: doar recursos, adicionar habitantes, abençoar, nomear líderes, expandir fronteiras."
	tabs=TabContainer.new();tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;insp.add_child(tabs)
	var kingdom:=_tab("Reino")
	var numbers:=GridContainer.new();numbers.columns=2;numbers.add_theme_constant_override("h_separation",5);numbers.add_theme_constant_override("v_separation",5);kingdom.add_child(numbers)
	_metric(numbers,"population","POPULAÇÃO",realm_stats,C_GREEN)
	_metric(numbers,"territory","TERRITÓRIO",realm_stats)
	_metric(numbers,"food","ALIMENTOS",realm_stats)
	_metric(numbers,"gold","TESOURO",realm_stats,C_GOLD)
	var meter1:=_meter(kingdom,"Estabilidade",C_GREEN);stability_bar=meter1[0];stability_label=meter1[1]
	var meter2:=_meter(kingdom,"Legitimidade",C_GOLD);legitimacy_bar=meter2[0];legitimacy_label=meter2[1]
	realm_info=_rich(kingdom,75)
	var actions:=HBoxContainer.new();actions.add_theme_constant_override("separation",5);kingdom.add_child(actions)
	mode=_button(actions,"Assumir governo",toggle_mode,true);mode.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	edit_profile=_button(actions,"Editar reino",func():open_form(true));edit_profile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var p_row:=HBoxContainer.new();kingdom.add_child(p_row);_label(p_row,"Prioridade",12,C_MUTED);priority=_option(p_row,R.BUDGETS)
	priority.tooltip_text="Domínio territorial: ocupa terra livre mensalmente se houver recursos e favorece novos assentamentos. Não declara guerras automaticamente."
	var t_row:=HBoxContainer.new();kingdom.add_child(t_row);_label(t_row,"Tributo (%)",12,C_MUTED);tax=SpinBox.new();tax.min_value=0;tax.max_value=40;tax.value=10;tax.step=1;tax.size_flags_horizontal=Control.SIZE_EXPAND_FILL;t_row.add_child(tax)
	apply_policy=_button(kingdom,"Aplicar política",func():sim.set_policy(selected,priority.get_item_text(priority.selected),tax.value/100.0);status.text="Política registrada.")
	var individuals:=_tab("Pessoas")
	citizen_search=LineEdit.new();citizen_search.placeholder_text="Buscar habitante pelo nome";citizen_search.custom_minimum_size.y=32;individuals.add_child(citizen_search)
	citizen_search.text_changed.connect(func(_t):citizen_signature=0;refresh_pending=true)
	citizen_select=_option(individuals,["Selecione uma pessoa"])
	citizen_select.item_selected.connect(func(i):select_person(citizen_select.get_item_id(i)))
	_button(individuals,"Localizar no mapa",func():
		if sim.people.has(person_id) and sim.people[person_id].alive:map.zoom=10.0;map.center_person(person_id))
	var portrait:=_portrait(individuals);person_portrait=portrait[0];person_heading=portrait[1];person_subheading=portrait[2]
	person_routine_label=_label(individuals,"Atividade atual: —",12,C_GOLD);person_routine_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var pm:=_meter(individuals,"Satisfação",C_GREEN);person_mood_bar=pm[0];person_mood_value=pm[1]
	var pl:=_meter(individuals,"Lealdade",C_GOLD);person_loyalty_bar=pl[0];person_loyalty_value=pl[1]
	person_info=_rich(individuals,90)
	var cities_tab:=_tab("Cidades")
	city_select=_option(cities_tab,["Selecione uma cidade"])
	city_select.item_selected.connect(func(i):select_city(city_select.get_item_id(i)))
	_button(cities_tab,"Localizar no mapa",func():
		if sim.cities.has(city_id):map.zoom=8.5;map.center_at(sim.cities[city_id].tile))
	var cp:=_portrait(cities_tab);city_portrait=cp[0];city_heading=cp[1];city_subheading=cp[2]
	city_info=_rich(cities_tab,120)
	var society:=_tab("Sociedade")
	society_info=_rich(society,115)
	revolt_button=_button(society,"Intervir: provocar revolta",confirm_revolt)
	var diplomacy:=_tab("Diplomacia")
	_label(diplomacy,"Outro reino",12,C_MUTED)
	target_select=_option(diplomacy,["Selecione"])
	target_select.item_selected.connect(func(_i):refresh_pending=true)
	var acts:=GridContainer.new();acts.columns=2;acts.add_theme_constant_override("h_separation",5);diplomacy.add_child(acts)
	for action in ["Comércio","Aliança","Guerra","Trégua"]:
		var btn:=_button(acts,action,func():diplomatic_action(action));btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		dip_buttons.append(btn)
	surrender_button=_button(diplomacy,"Capitular para o reino escolhido",confirm_surrender)
	diplomacy_info=_rich(diplomacy,100)
	var foot:=HBoxContainer.new();v.add_child(foot)
	var dot:=ColorRect.new();dot.color=C_GREEN;dot.custom_minimum_size=Vector2(6,13);dot.size_flags_vertical=Control.SIZE_SHRINK_CENTER;foot.add_child(dot)
	status=_label(foot,"",12,C_MUTED);status.size_flags_horizontal=Control.SIZE_EXPAND_FILL;status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	summary=_label(foot,"",12,C_MUTED)
	_build_form()
	_build_intervention()

func _update_layer_description()->void:
	if not is_instance_valid(layer_description):return
	var descriptions:Dictionary={"Política":"CORES  •  Fronteiras e soberania de cada reino","Terreno":"TERRENO  •  Mar, planícies, florestas e montanhas","Religião":"CORES  •  Religião oficial dos reinos","Ideologia":"CORES  •  Ideologia oficial dos reinos","Estabilidade":"ESTABILIDADE  •  Vermelho: crítica   →   Verde: alta"}
	layer_description.text=descriptions.get(map.layer,"")
	if is_instance_valid(hover_label):
		hover_label.text=layer_description.text
		hover_label.tooltip_text=layer_description.text

func _open_event(meta:Variant)->void:
	var key:=str(meta)
	if not event_links.has(key):return
	var e:Dictionary=event_links[key]
	for pid in e.persons:
		if sim.people.has(pid):
			select_person(pid)
			if sim.people[pid].alive:map.zoom=9.0;map.center_person(pid)
			return
	for id in e.affected:
		if sim.realms.has(id):
			select_realm(id);map.center_at(sim.realms[id].capital);return
	status.text="O acontecimento pertence a uma civilização que já não existe."

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if not is_instance_valid(map) or (is_instance_valid(popup) and popup.visible) or (is_instance_valid(intervention_dialog) and intervention_dialog.visible):return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:return
	if event.keycode==KEY_SPACE:
		_set_running(not running);get_viewport().set_input_as_handled()
	elif event.keycode==KEY_ESCAPE and map.founding:
		map.founding=false;map.granting=false;pending.clear();refresh_pending=true;status.text="Intervenção cancelada.";get_viewport().set_input_as_handled()
	elif event.keycode==KEY_ESCAPE and map_focus:
		_toggle_map_focus();get_viewport().set_input_as_handled()
	elif event.keycode==KEY_EQUAL or event.keycode==KEY_KP_ADD:
		map.zoom_at(map.zoom*1.22,map.size*.5);get_viewport().set_input_as_handled()
	elif event.keycode==KEY_MINUS or event.keycode==KEY_KP_SUBTRACT:
		map.zoom_at(map.zoom/1.22,map.size*.5);get_viewport().set_input_as_handled()

func if_valid_select(id:int)->void:
	if id>0:select_realm(id)
func _build_form()->void:
	popup=ConfirmationDialog.new();popup.title="Fundar civilização";popup.ok_button_text="Confirmar";popup.cancel_button_text="Cancelar";popup.min_size=Vector2i(540,440);add_child(popup)
	var form:=VBoxContainer.new();form.add_theme_constant_override("separation",10);popup.add_child(form)
	var instruction:=_label(form,"Configure a identidade e as instituições do reino.",14,C_MUTED)
	instruction.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",10);form.add_child(grid)
	_label(grid,"Nome",13,C_MUTED)
	var name_input:=LineEdit.new();name_input.placeholder_text="Nome da civilização";name_input.max_length=40;name_input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_child(name_input);fields["name"]=name_input
	for def in [["government","Forma de governo",WorldSim.REGIMES],["economy","Sistema econômico",WorldSim.ECONOMIES],["ideology","Ideologia política",WorldSim.IDEOLOGIES],["religion","Religião oficial",WorldSim.FAITHS],["religious_policy","Política de culto",R.RELIGIOUS_POLICIES],["stance","Orientação militar",WorldSim.STANCES],["recruitment","Recrutamento",R.RECRUITMENT]]:
		_label(grid,def[1],13,C_MUTED);fields[def[0]]=_option(grid,def[2])
	_label(grid,"Nome da fé personalizada",13,C_MUTED)
	var custom_faith:=LineEdit.new();custom_faith.max_length=40;custom_faith.placeholder_text="Opcional";grid.add_child(custom_faith);fields.custom_faith=custom_faith
	_label(grid,"Nome da ideologia personalizada",13,C_MUTED)
	var custom_ideology:=LineEdit.new();custom_ideology.max_length=40;custom_ideology.placeholder_text="Opcional";grid.add_child(custom_ideology);fields.custom_ideology=custom_ideology
	_label(grid,"População inicial",13,C_MUTED)
	var pop:=SpinBox.new();pop.min_value=5;pop.max_value=WorldSim.MAX_FOUNDERS;pop.value=WorldSim.DEFAULT_FOUNDERS;pop.size_flags_horizontal=Control.SIZE_EXPAND_FILL;fields.population=pop;grid.add_child(pop)
	fields.government.item_selected.connect(func(i):
		if not edit_mode:fields.recruitment.select(1 if WorldSim.REGIMES[i] in ["Ditadura","Governo militar"] else 0))
	popup.confirmed.connect(func():
		var spec:Dictionary={"name":fields.name.text,"population":int(fields.population.value)}
		for k in ["government","economy","ideology","religion","religious_policy","stance","recruitment"]:
			var o:OptionButton=fields[k];spec[k]=o.get_item_text(o.selected)
		if spec.religion=="Personalizada" and not fields.custom_faith.text.strip_edges().is_empty():spec.religion=fields.custom_faith.text.strip_edges()
		if spec.ideology=="Personalizada" and not fields.custom_ideology.text.strip_edges().is_empty():spec.ideology=fields.custom_ideology.text.strip_edges()
		if edit_mode:sim.set_profile(profile_target,spec);selector_signature=0;status.text="Características alteradas; crenças individuais preservadas."
		else:pending=spec;map.founding=true;map.granting=false;status.text="Clique em planície ou floresta livre para fundar."
		refresh_pending=true
	)
func open_form(edit:bool)->void:
	if edit and (not sim.realms.has(selected) or (sim.controlled_id!=0 and sim.controlled_id!=selected)):return
	_set_running(false)
	profile_target=selected
	edit_mode=edit;popup.title="Editar características" if edit else "Fundar civilização"
	fields.name.editable=true;fields.population.editable=not edit
	fields.custom_faith.clear();fields.custom_ideology.clear()
	fields.name.text="" if not edit else sim.realms[selected].name
	fields.population.max_value=maxi(WorldSim.MAX_FOUNDERS,sim.realms[selected].population) if edit else WorldSim.MAX_FOUNDERS
	fields.population.value=WorldSim.DEFAULT_FOUNDERS if not edit else sim.realms[selected].population
	for key in ["government","economy","ideology","religion","religious_policy","stance","recruitment"]:
		var opt:OptionButton=fields[key];opt.select(0)
		if edit:
			for i in range(opt.item_count):
				if opt.get_item_text(i)==sim.realms[selected][key]:opt.select(i)
			if key=="religion" and sim.realms[selected].religion not in WorldSim.FAITHS:
				opt.select(WorldSim.FAITHS.find("Personalizada"));fields.custom_faith.text=sim.realms[selected].religion
			if key=="ideology" and sim.realms[selected].ideology not in WorldSim.IDEOLOGIES:
				opt.select(WorldSim.IDEOLOGIES.find("Personalizada"));fields.custom_ideology.text=sim.realms[selected].ideology
	popup.popup_centered()
func found(p:Vector2i)->void:
	if map.granting:
		if sim.valid(p) and sim.grant_land(int(pending.get("land_realm",0)),sim.index(p)):
			status.text="Terra incorporada; clique em outra região livre da fronteira ou Cancele."
		else:status.text="Selecione terra habitável livre adjacente ao reino."
		return
	var id:=sim.create_realm(p,pending)
	if id==0:status.text="Escolha terra habitável livre (limite de população: 1200).";return
	map.founding=false;map.granting=false;pending.clear();select_realm(id);map.zoom=8.0;map.center_at(sim.realms[id].capital);status.text="Civilização fundada; observe as primeiras famílias e lavouras."
func select_realm(id:int)->void:
	if not sim.realms.has(id):return
	if selected!=id:
		selected=id;army_id=0;selected_site=""
		map.selected=id
		map.selected_person=0
		if is_instance_valid(citizen_search):citizen_search.clear()
		citizen_signature=0;city_signature=0;selector_signature=0;log_signature=0
		var r:Dictionary=sim.realms[id]
		person_id=r.leader
		city_id=r.cities[0] if not r.cities.is_empty() else 0
		tax.value=r.tax*100
		priority.select(maxi(0,R.BUDGETS.find(r.policy)))
	tabs.current_tab=0
	refresh_pending=true
func select_person(pid:int)->void:
	if not sim.people.has(pid):return
	var p:Dictionary=sim.people[pid]
	if sim.realms.has(p.realm) and selected!=p.realm:select_realm(p.realm)
	person_id=pid;map.selected_person=pid;tabs.current_tab=1;refresh_pending=true
func select_city(cid:int)->void:
	if not sim.cities.has(cid):return
	var c:Dictionary=sim.cities[cid]
	if selected!=c.realm:select_realm(c.realm)
	city_id=cid;selected_site="";tabs.current_tab=2;refresh_pending=true

func select_site(key:String)->void:
	var plan:=sim.get_settlements()
	if not plan.sites.has(key):return
	var site:Dictionary=plan.sites[key]
	select_city(site.cid)
	selected_site=key
	status.text="Inspecionando "+("lavoura" if site.kind=="Campos" else str(site.kind).to_lower())
	refresh_pending=true

func select_army(aid:int)->void:
	if not sim.armies.has(aid):return
	select_realm(sim.armies[aid].realm);army_id=aid;tabs.current_tab=4;refresh_pending=true
func toggle_mode()->void:
	if map.founding:map.founding=false;map.granting=false;pending.clear()
	if sim.controlled_id!=0:sim.controlled_id=0;status.text="Modo observador: o reino voltou ao governo autônomo."
	elif sim.realms.has(selected):sim.controlled_id=selected;status.text="Assumiu o governo de "+sim.realms[selected].name
	refresh_pending=true
func confirm_new_world()->void:
	_set_running(false)
	var d:=ConfirmationDialog.new();d.title="Novo mundo";d.min_size=Vector2i(490,170)
	d.ok_button_text="Criar mundo";d.cancel_button_text="Cancelar";add_child(d)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",8);d.add_child(box)
	var description:=_label(box,"Escolha o cenário. O mundo atual será substituído; salve antes se quiser preservá-lo.",13,C_MUTED)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;description.custom_minimum_size.x=420
	var scenario:=_option(box,["Mundo vazio","Quatro reinos de demonstração","Cinco reinos em disputa"])
	scenario.select(2)
	d.confirmed.connect(func():start_world(scenario.selected);d.queue_free())
	d.canceled.connect(d.queue_free);d.popup_centered()

func start_world(scenario:int)->void:
	_set_running(false);selected=0;person_id=0;city_id=0;army_id=0;map.selected=0;map.selected_person=0;map.founding=false;map.granting=false;pending.clear();selected_site="";map.reset_camera()
	selector_signature=0;citizen_signature=0;city_signature=0;log_signature=0
	sim.generate(randi_range(1,9999999) if scenario==0 else 42)
	if scenario==1:sim.demo()
	elif scenario==2:sim.conflict_scenario()
	if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
	status.text="Mundo vazio: funde suas civilizações." if scenario==0 else "Cenário pronto: rode o tempo ou assuma um dos governos."
	refresh_pending=true
func confirm_revolt()->void:
	if not sim.realms.has(selected):return
	var id:=selected
	var d:=ConfirmationDialog.new();d.title="Provocar revolta?";d.dialog_text="Uma facção poderá criar um novo reino e iniciar guerra civil em "+sim.realms[id].name+". A crônica registrará a intervenção.";add_child(d)
	d.confirmed.connect(func():
		var successor:=sim.start_revolt(id,"Intervenção explícita do observador.")
		status.text="Revolta iniciada." if successor>0 else "Ainda não há população ou território suficiente."
		d.queue_free())
	d.canceled.connect(d.queue_free);d.popup_centered()
func diplomatic_action(action:String)->void:
	if not sim.realms.has(selected) or target_select.selected<0:return
	var target:=target_select.get_item_id(target_select.selected)
	if not sim.realms.has(target):return
	if sim.controlled_id!=0 and sim.controlled_id!=selected:status.text="Assuma esse governo ou volte ao observador.";return
	var reason:="Intervenção do observador." if sim.controlled_id==0 else "Decisão do governante controlado pelo jogador."
	if action=="Guerra":
		status.text="Conflito iniciado." if sim.declare_war(selected,target,reason) else "A guerra exige fronteira terrestre e ausência de conflito ativo."
	else:status.text="Relação diplomática atualizada." if sim.set_relation(selected,target,action,reason) else "Relação já está nesse estado."
	refresh_pending=true
func safe(v:Variant)->String:return str(v).replace("[","［").replace("]","］")
func label_person(pid:int)->String:
	if pid<=0 or not sim.people.has(pid):return "—"
	return safe(sim.people[pid].name)+(" †" if not sim.people[pid].alive else "")
func _select_id(o:OptionButton,id:int)->void:
	for i in range(o.item_count):
		if o.get_item_id(i)==id:o.select(i);return

func refresh_selectors()->void:
	var names:Array=[]
	for r in sim.realms.values():names.append(r.name)
	var signature:int=hash([selected,sim.realms.keys(),names])
	if selector_signature!=signature:
		selector_signature=signature
		var existing_target:=target_select.get_item_id(target_select.selected) if target_select.selected>=0 else 0
		realm_select.clear();target_select.clear()
		for id in sim.realms:
			realm_select.add_item(sim.realms[id].name,id)
			if selected!=id:target_select.add_item(sim.realms[id].name,id)
		if realm_select.item_count==0:realm_select.add_item("Nenhum reino",0)
		_select_id(realm_select,selected)
		if target_select.item_count==0:target_select.add_item("Nenhum outro reino",0)
		_select_id(target_select,existing_target)
	if not sim.realms.has(selected):
		citizen_select.clear();citizen_select.add_item("Nenhum habitante",0)
		city_select.clear();city_select.add_item("Nenhuma cidade",0)
		return
	var r:Dictionary=sim.realms[selected]
	var query:=citizen_search.text.strip_edges().to_lower()
	var people_sig:int=hash([selected,r.people,query])
	if citizen_signature!=people_sig:
		citizen_signature=people_sig;citizen_select.clear()
		for pid in r.people:
			if query.is_empty() or query in str(sim.people[pid].name).to_lower():citizen_select.add_item(sim.people[pid].name,pid)
		if citizen_select.item_count==0:
			citizen_select.add_item("Nenhum habitante encontrado",0)
			if not query.is_empty():person_id=0;map.selected_person=0
		elif not query.is_empty():
			var matches:=false
			for i in range(citizen_select.item_count):
				if citizen_select.get_item_id(i)==person_id:matches=true;break
			if not matches:
				person_id=citizen_select.get_item_id(0);map.selected_person=person_id
	if person_id>0:_select_id(citizen_select,person_id)
	var city_sig:int=hash([selected,r.cities])
	if city_signature!=city_sig:
		city_signature=city_sig;city_select.clear()
		for cid in r.cities:city_select.add_item(sim.cities[cid].name,cid)
		if city_select.item_count==0:city_select.add_item("Nenhuma cidade",0)
	if city_id>0:_select_id(city_select,city_id)

func refresh()->void:
	refresh_pending=false
	if map==null:return
	map.plan=sim.get_settlements()
	if selected!=0 and not sim.realms.has(selected):
		selected=0;map.selected=0;selector_signature=0
		if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
	date.text=sim.date_label()
	world_stats.realms.text=str(sim.realms.size())
	world_stats.cities.text=str(sim.cities.size())
	world_stats.people.text=str(sim.live_count())
	world_stats.armies.text=str(sim.armies.size())
	mode_label.text="OBSERVADOR" if not sim.realms.has(sim.controlled_id) else "GOVERNO"
	mode_label.tooltip_text="Modo observador" if not sim.realms.has(sim.controlled_id) else "Governa "+str(sim.realms[sim.controlled_id].name)
	mode_label.add_theme_color_override("font_color",C_GREEN if sim.controlled_id==0 else C_GOLD)
	summary.text="v0.5  •  Espaço: pausar  •  Shift+clique: instalação"
	cancel_button.visible=map.founding
	refresh_selectors()
	var has:=sim.realms.has(selected)
	var governance:=has and sim.controlled_id==selected
	if has:
		var r:Dictionary=sim.realms[selected]
		identity_title.text=r.name
		identity_title.tooltip_text=r.name
		identity_color.color=Color(r.color)
		identity_subtitle.text="%s  •  %s"%[r.government,r.ideology]
		identity_subtitle.tooltip_text=identity_subtitle.text
		realm_stats.population.text=str(r.population)
		realm_stats.territory.text="%d"%r.tiles.size()
		realm_stats.food.text="%d"%roundi(r.food)
		realm_stats.gold.text="%d"%roundi(r.gold)
		stability_bar.value=r.stability;legitimacy_bar.value=r.legitimacy
		stability_label.text="%.0f / 100"%r.stability;legitimacy_label.text="%.0f / 100"%r.legitimacy
	else:
		identity_title.text="Nenhum reino"
		identity_subtitle.text="Funde uma civilização para começar"
		identity_color.color=C_EDGE
		for card in realm_stats.values():card.text="—"
		stability_bar.value=0;legitimacy_bar.value=0
		stability_label.text="—";legitimacy_label.text="—"
	mode.disabled=not has and sim.controlled_id==0;mode.text="Voltar a observar" if sim.controlled_id!=0 else "Assumir governo"
	edit_profile.disabled=not has or (sim.controlled_id!=0 and not governance)
	intervention_button.disabled=not has or sim.controlled_id!=0
	var target_id:int=target_select.get_item_id(target_select.selected) if target_select.selected>=0 else 0
	surrender_button.disabled=not has or not sim.realms.has(target_id) or target_id==selected or (sim.controlled_id!=0 and not governance)
	if not surrender_button.disabled:surrender_button.disabled=sim.relation(selected,target_id).status!="Guerra"
	if has and not governance:
		priority.select(maxi(0,R.BUDGETS.find(sim.realms[selected].policy)))
		tax.value=sim.realms[selected].tax*100
	apply_policy.disabled=not governance;priority.disabled=not governance;tax.editable=governance
	revolt_button.disabled=not has or sim.controlled_id!=0
	for b in dip_buttons:b.disabled=not has or target_select.item_count<1 or target_select.get_item_id(maxi(0,target_select.selected))==0 or (sim.controlled_id!=0 and not governance)
	realm_info.text="Selecione um território ou reino." if not has else realm_text(sim.realms[selected])
	person_info.text=person_text(person_id)
	_refresh_portraits()
	_refresh_routine_label()
	city_info.text=city_text(city_id)
	society_info.text=society_text(selected)
	diplomacy_info.text=diplomacy_text(selected)
	var sig:int=hash([sim.chronicle.size(),sim.chronicle[0] if not sim.chronicle.is_empty() else {},selected,event_filter.selected])
	if sig!=log_signature:
		log_signature=sig
		var lines:PackedStringArray=[]
		event_links.clear()
		for e in sim.chronicle:
			if lines.size()>=65:break
			if event_filter.selected==1 and selected not in e.affected:continue
			if event_filter.selected==2 and e.category not in ["Guerra","Guerra civil","Batalha","Anexação","Conquista","Revolução","Paz","Eleição","Sucessão","Diplomacia","Reforma","Exército","Golpe","Mandato","Rendição","Cerco"]:continue
			if event_filter.selected==3 and e.category not in ["Família","Pessoa","Construção","Colonização","Fundação","Intervenção"]:continue
			var category_color:="#a6c9b1"
			if e.category in ["Guerra","Guerra civil","Batalha","Anexação","Conquista","Revolução","Golpe","Cerco","Rendição"]:category_color="#e6a58c"
			elif e.category in ["Comércio","Diplomacia","Paz"]:category_color="#b4d8d9"
			elif e.category in ["Construção","Colonização","Fundação"]:category_color="#dfc28a"
			var key:=str(lines.size())
			event_links[key]=e
			lines.append("[font_size=12][color=%s]%s  •  %s[/color][/font_size]\n[b]%s[/b]  [url=%s][color=#dfc28a]Investigar[/color][/url]\n[color=#c4cdbb]%s[/color]"%[category_color,sim.date_label(e.month),safe(e.category),safe(e.subject),key,safe(e.reason)])
		event_log.text="\n\n".join(lines) if not lines.is_empty() else "Nenhum acontecimento para este filtro."
	map.queue_redraw()

func _refresh_portraits()->void:
	if sim.people.has(person_id):
		var p:Dictionary=sim.people[person_id]
		var col:=Color(sim.realms[p.realm].color) if sim.realms.has(p.realm) else Color("#938b79")
		person_portrait.texture=map._sprite("pessoa",col,p.job,0,person_id%4,p.age<15*12,p.gear if p.army>0 else {})
		person_heading.text=p.name;person_heading.tooltip_text=p.name
		person_subheading.text="%d anos  •  %s  •  %s"%[int(p.age/12.0),p.job,"Vivo" if p.alive else "Falecido"]
		person_mood_bar.value=p.mood;person_loyalty_bar.value=p.loyalty
		person_mood_value.text="%.0f / 100"%p.mood;person_loyalty_value.text="%.0f / 100"%p.loyalty
	else:
		person_portrait.texture=null;person_heading.text="Nenhuma pessoa";person_subheading.text=""
		person_mood_bar.value=0;person_loyalty_bar.value=0;person_mood_value.text="—";person_loyalty_value.text="—"
	if sim.cities.has(city_id):
		var c:Dictionary=sim.cities[city_id]
		var col:=Color(sim.realms[c.realm].color) if sim.realms.has(c.realm) else Color("#938b79")
		var kind:="Mercado" if c.buildings["Mercado"]>0 else "Moradias"
		city_portrait.texture=map._sprite(kind,col)
		city_heading.text=c.name;city_heading.tooltip_text=c.name
		city_subheading.text="%s  •  %d habitantes"%[c.level,c.population]
	else:
		city_portrait.texture=null;city_heading.text="Nenhuma cidade";city_subheading.text=""

func _refresh_routine_label()->void:
	if not is_instance_valid(person_routine_label):return
	if not sim.people.has(person_id) or not sim.people[person_id].alive:
		person_routine_label.text="—";return
	var routine:=map.routine_for(person_id)
	var ass:Dictionary=routine.get("assignment",{})
	var text:="ATIVIDADE  •  "+str(routine.activity)
	if not ass.is_empty():
		var home:Vector2i=sim.pos(ass.home_tile)
		var work:Vector2i=sim.pos(ass.work_tile)
		text+="\nCasa: %d,%d  ·  Trabalho: %d,%d"%[home.x,home.y,work.x,work.y]
	person_routine_label.text=text

func realm_text(r:Dictionary)->String:
	var trend_color:="#9bcaa5" if r.last_food>=0 else "#e6a58c"
	var soldiers:=0
	for a in sim.armies.values():
		if a.realm==r.id:soldiers+=a.soldiers.size()
	var arms:=0
	for item in sim.MIL.ITEMS:arms+=int(r.arsenal[item])
	var out:="[color=#dfc28a][b]GOVERNO[/b][/color]\nLíder: [b]%s[/b] · %s\n%s · %s\nReligião: %s (%s)\nPrioridade: [b]%s[/b]\nApoio popular %.0f/100 · %d militares mobilizados\n"%[label_person(r.leader),safe(r.government),safe(r.economy),safe(r.stance),safe(r.religion),safe(r.religious_policy),safe(r.policy),r.support,soldiers]
	if r.government in ["Democracia","República"]:out+="Próxima eleição: "+sim.date_label(r.last_election+48)+"\n"
	out+="\n[color=#dfc28a][b]O QUE ESTÁ ACONTECENDO?[/b][/color]\n"+safe(r.last_reason)+"\n"
	out+="\n[color=#dfc28a][b]RECURSOS E ECONOMIA[/b][/color]\nCidades %d · Moradias %d\nMadeira %.0f · Pedra %.0f · Ferro %.0f\nFerramentas %.0f · Tributo %.0f%%\nSaldo de alimentos [color=%s]%+.1f/mês[/color]\nComércio interno %.1f · Exportações %.1f\nRiqueza média %.1f · Diferença rico/pobre %.1f\n"%[r.cities.size(),r.houses,r.wood,r.stone,r.iron,r.tools,r.tax*100,trend_color,r.last_food,r.domestic_trade,r.trade_income,r.avg_wealth,r.wealth_gap]
	out+="\n[color=#dfc28a][b]ARSENAL E RECRUTAMENTO[/b][/color]\n%s · %d equipamentos em reserva\n"%[safe(r.recruitment),arms]
	var stocks:PackedStringArray=[]
	for item in sim.MIL.ITEMS:stocks.append(item+" "+str(r.arsenal[item]))
	return out+" · ".join(stocks)
func person_text(pid:int)->String:
	if not sim.people.has(pid):return "Escolha uma pessoa da lista ou clique em um personagem ao aproximar o mapa."
	var p:Dictionary=sim.people[pid]
	var friends:PackedStringArray=[]
	for f in p.friends:
		if absf(p.friends[f])>=8:friends.append(label_person(f)+" (%+.0f)"%p.friends[f])
	if friends.size()>8:friends.resize(8)
	var children:PackedStringArray=[]
	for cid in p.children:children.append(label_person(cid))
	var hist:PackedStringArray=[]
	for h in p.history:hist.append(safe(h))
	var military:=""
	if p.army>0:military="\n[b]Campanha:[/b] %s · %s · treinamento %.0f/100\n"%[sim.MIL.role(p),safe(p.gear.weapon),p.training]
	return military+"[color=#dfc28a][b]IDENTIDADE[/b][/color]\n[b]Traços:[/b] %s\n[b]Clã:[/b] %s  ·  Prestígio %.1f\n[b]Religião:[/b] %s (devoção %.0f)\n[b]Ideologia:[/b] %s\n[b]Atividade:[/b] %s\n\nSaúde %.0f · Descanso %.0f\nFome %.0f · Satisfação %.0f\nLealdade %.0f · Riqueza %.1f\nHabilidade %.2f\n\n[color=#dfc28a][b]Família[/b][/color]\nCônjuge: %s\nPais: %s, %s\nFilhos: %s\n\n[color=#dfc28a][b]Relações[/b][/color]\n%s\n\n[color=#dfc28a][b]Memórias[/b][/color]\n%s"%[", ".join(p.traits),safe(sim.clans[p.clan].name),sim.clans[p.clan].prestige,safe(p.faith),p.devotion,safe(p.ideology),safe(p.activity),p.health,p.rest,p.hunger,p.mood,p.loyalty,p.wealth,p.skill,label_person(p.spouse),label_person(p.parents[0]),label_person(p.parents[1]),", ".join(children) if not children.is_empty() else "—","\n".join(friends) if not friends.is_empty() else "Ainda sem vínculos fortes.","\n".join(hist)]
func city_text(cid:int)->String:
	if not sim.cities.has(cid):return "Escolha um assentamento."
	var c:Dictionary=sim.cities[cid]
	var rows:PackedStringArray=[]
	var plan:=sim.get_settlements()
	var city_plan:Dictionary=plan.by_city.get(cid,{})
	for key in R.BUILDINGS:rows.append("%s: %d"%[key,c.buildings[key]])
	var local:=""
	if not selected_site.is_empty() and plan.sites.has(selected_site):
		var site:Dictionary=plan.sites[selected_site]
		if site.cid==cid:
			var title:="Lavoura" if site.kind=="Campos" else str(site.kind)
			var names:PackedStringArray=[]
			var count:=0
			var working:=0
			for pid in c.people:
				var ass:Dictionary=plan.assignments.get(pid,{})
				if ass.is_empty() or not sim.people.has(pid):continue
				var p:Dictionary=sim.people[pid]
				if (site.kind=="Moradias" and ass.home==selected_site) or (site.kind!="Moradias" and ass.work==selected_site and p.army==0):
					count+=1
					if names.size()<10:names.append(label_person(pid)+" — "+safe(p.job))
					if map.routine_for(pid).phase=="Trabalho":working+=1
			var coord:=sim.pos(site.tile)
			var detail:="Em atividade agora: %d"%working if site.kind!="Moradias" else "Famílias residentes"
			if site.kind=="Campos":detail+="\nSafra: "+["Plantio","Crescimento","Colheita","Entressafra"][map._season()]
			local="[color=#dfc28a][b]%s · %d[/b][/color]\nLocal: %d,%d\n%s: %d\n%s\n%s\n\n"%[title,site.ordinal+1,coord.x,coord.y,"Moradores" if site.kind=="Moradias" else "Trabalhadores",count,detail,"\n".join(names) if not names.is_empty() else "Ainda sem residentes ou trabalhadores atribuídos."]
	var plots:int=city_plan.get("sites",[]).size()
	var unplaced:int=city_plan.get("unplaced",0)
	var note:="Construções exibidas: %d"%plots
	if unplaced>0:note+=" · %d sem espaço no mapa"%unplaced
	return local+"[color=#dfc28a][b]ADMINISTRAÇÃO[/b][/color]\nSoberania: %s\nAgitação regional: %.0f/100\n%s\n\n[color=#dfc28a][b]Construções[/b][/color]\n%s\n\n[color=#dfc28a][b]História[/b][/color]\n%s"%[safe(sim.realms[c.realm].name) if sim.realms.has(c.realm) else "independente",c.unrest,note,"\n".join(rows),"\n".join(c.history)]

func society_text(id:int)->String:
	if not sim.realms.has(id):return "Selecione um reino."
	var r:Dictionary=sim.realms[id]
	var f:PackedStringArray=[]
	for k in r.factions:
		var group:Dictionary=r.factions[k];f.append("[b]%s[/b] %d (%.0f%%)\n%s"%[k,group.support,group.support/maxf(1,r.population)*100,safe(group.reason)])
	var faith:PackedStringArray=[]
	for k in r.faith_counts:faith.append("%s: %d"%[safe(k),r.faith_counts[k]])
	var jobs:PackedStringArray=[]
	for k in r.jobs:jobs.append("%s: %d"%[safe(k),r.jobs[k]])
	var clan_counts:Dictionary={}
	for pid in r.people:
		var p:Dictionary=sim.people[pid];clan_counts[p.clan]=int(clan_counts.get(p.clan,0))+1
	var cs:PackedStringArray=[]
	for c in clan_counts:cs.append("%s — %d membros, prestígio %.1f"%[safe(sim.clans[c].name),clan_counts[c],sim.clans[c].prestige])
	var pol:Dictionary=R.political_model(r);var eco:Dictionary=R.economy_model(r.economy)
	var history:PackedStringArray=[]
	for h in r.leader_history.slice(0,6):history.append(sim.date_label(h.month)+" · "+label_person(h.person)+" — "+safe(h.reason))
	var election_text:=""
	if r.government in ["Democracia","República"]:
		election_text="Próxima eleição: "+sim.date_label(r.last_election+48)
		if not r.election.is_empty():
			election_text+="\nÚltima eleição: %s · %d eleitores\n"%[sim.date_label(r.election.month),r.election.voters]
			for candidate in r.election.candidates:
				election_text+="%s — %d votos (%s)\n"%[label_person(candidate.person),candidate.votes,safe(candidate.ideology)]
	var unrest:=0.0
	for cid in r.cities:unrest=maxf(unrest,sim.cities[cid].unrest)
	return "[color=#dfc28a][b]POLÍTICA INTERNA[/b][/color]\nApoio %.0f/100 · Tensão regional %.0f/100\n"%[r.support,unrest]+election_text+"\n"+"\n".join(history)+"\n\n[color=#dfc28a][b]Grupos políticos[/b][/color]\n"+"\n\n".join(f)+"\n\n[color=#dfc28a][b]Crenças individuais[/b][/color]\n"+"\n".join(faith)+"\n\n[color=#dfc28a][b]Profissões[/b][/color]\n"+"\n".join(jobs)+"\n\n[color=#dfc28a][b]Clãs[/b][/color]\n"+"\n".join(cs)+"\n\n[color=#dfc28a][b]Regras institucionais[/b][/color]\nCentralização %.0f%% · direitos %.0f%%\nCapital privado %.0f%% · redistribuição %.0f%%\nMobilização potencial %.0f%%"%[pol.centralization*100,pol.rights*100,eco.private*100,eco.redistribution*100,pol.military*100]
func diplomacy_text(id:int)->String:
	if not sim.realms.has(id):return "Selecione um reino."
	var lines:PackedStringArray=[]
	for other in sim.realms:
		if other==id:continue
		var rel:Dictionary=sim.relation(id,other)
		var detail:=""
		if rel.status=="Guerra":detail="\nBatalhas %d · baixas %d / %d"%[rel.battles,int(rel.war_losses.get(id,0)),int(rel.war_losses.get(other,0))]
		elif not str(rel.get("trade_detail","")).is_empty() and rel.status in ["Comércio","Aliança"]:detail="\n"+safe(rel.trade_detail)
		lines.append("[b]%s[/b] · %s\nOpinião %+.0f · %s\n%s\n%s%s"%[safe(sim.realms[other].name),safe(rel.status),rel.opinion,sim.date_label(rel.since),safe(rel.reason),"Fronteira comum" if not sim.border(id,other).is_empty() else "Sem fronteira comum",detail])
	var armies_text:PackedStringArray=[]
	for aid in sim.armies:
		var a:Dictionary=sim.armies[aid]
		if a.realm==id or aid==army_id:
			var roles:Dictionary=sim.MIL.roster(sim,a)
			var roster:PackedStringArray=[]
			var training:=0.0
			for kind in roles:roster.append("%s: %d"%[kind,roles[kind]])
			for pid in a.soldiers:training+=sim.people[pid].training
			armies_text.append("[b]Exército %d[/b] · %d soldados\nForça %.1f · Moral %.0f · Treino %.0f\n%s\nVitórias %d · Alvo: %s"%[aid,a.soldiers.size(),sim.army_strength(aid),a.morale,training/maxf(1,a.soldiers.size())," · ".join(roster),a.wins,safe(sim.realms[a.enemy].name) if sim.realms.has(a.enemy) else "—"])
	return "[color=#dfc28a][b]Relações internacionais[/b][/color]\n"+"\n\n".join(lines)+"\n\n[color=#dfc28a][b]Forças mobilizadas[/b][/color]\n"+("\n\n".join(armies_text) if not armies_text.is_empty() else "Nenhuma força em campanha.")

func _build_intervention()->void:
	intervention_dialog=ConfirmationDialog.new()
	intervention_dialog.title="Intervenção do observador";intervention_dialog.min_size=Vector2i(438,260)
	intervention_dialog.ok_button_text="Executar";intervention_dialog.cancel_button_text="Cancelar"
	add_child(intervention_dialog)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",10);intervention_dialog.add_child(v)
	intervention_target=_label(v,"",16,C_GOLD)
	intervention_action=_option(v,["Doar recursos","Adicionar habitantes","Abençoar habitante","Nomear governante","Expandir fronteira"])
	intervention_resource_row=HBoxContainer.new();v.add_child(intervention_resource_row);_label(intervention_resource_row,"Recurso",13,C_MUTED)
	var values:Array=[]
	for key in sim.RESOURCES:values.append(sim.RESOURCE_NAMES[key])
	intervention_resource=_option(intervention_resource_row,values)
	intervention_amount_row=HBoxContainer.new();v.add_child(intervention_amount_row);_label(intervention_amount_row,"Quantidade",13,C_MUTED)
	intervention_amount=SpinBox.new();intervention_amount.min_value=1;intervention_amount.max_value=1000;intervention_amount.value=25;intervention_amount.size_flags_horizontal=Control.SIZE_EXPAND_FILL;intervention_amount_row.add_child(intervention_amount)
	intervention_hint=_label(v,"",13,C_MUTED);intervention_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;intervention_hint.custom_minimum_size.x=380
	intervention_action.item_selected.connect(func(_i):refresh_intervention())
	intervention_dialog.confirmed.connect(apply_intervention)

func open_intervention()->void:
	if sim.controlled_id!=0 or not sim.realms.has(selected):return
	_set_running(false)
	intervention_id=selected;intervention_person=person_id;intervention_city=city_id
	intervention_target.text=sim.realms[selected].name
	intervention_action.select(0)
	refresh_intervention()
	intervention_dialog.popup_centered()

func refresh_intervention()->void:
	var i:int=intervention_action.selected
	intervention_amount_row.visible=i in [0,1];intervention_resource_row.visible=i==0
	intervention_amount.max_value=80 if i==1 else 1000
	intervention_amount.value=5 if i==1 else 25
	var message:=""
	match i:
		0:message="Acrescente um recurso às reservas do reino."
		1:message="Enviará novos adultos para a cidade escolhida. Mantém os limites populacionais."
		2:message="Alvo: "+label_person(intervention_person)+". Restaura saúde, elimina fome e melhora satisfação."
		3:message="Alvo: "+label_person(intervention_person)+". O habitante precisa ser adulto e pertencer ao reino."
		4:message="Após confirmar, clique em regiões livres adjacentes à fronteira; Cancelar encerra."
	intervention_hint.text=message

func apply_intervention()->void:
	if sim.controlled_id!=0 or not sim.realms.has(intervention_id):return
	var ok:=false
	match intervention_action.selected:
		0:ok=sim.grant_resources(intervention_id,sim.RESOURCES[intervention_resource.selected],int(intervention_amount.value))
		1:ok=sim.add_colonists(intervention_id,int(intervention_amount.value),intervention_city)>0
		2:ok=sim.people.has(intervention_person) and sim.people[intervention_person].realm==intervention_id and sim.bless_person(intervention_person)
		3:ok=sim.appoint_leader(intervention_id,intervention_person)
		4:
			selected=intervention_id;map.selected=selected
			pending={"land_realm":intervention_id};map.founding=true;map.granting=true;ok=true
			status.text="Clique em terra livre adjacente para expandir. Cancelar encerra."
			refresh_pending=true;return
	status.text="Intervenção registrada na crônica." if ok else "Não foi possível aplicar: confira o alvo ou os limites populacionais."
	refresh_pending=true

func confirm_surrender()->void:
	if not sim.realms.has(selected) or target_select.selected<0:return
	var a:=selected;var b:=target_select.get_item_id(target_select.selected)
	if not sim.realms.has(b) or sim.relation(a,b).status!="Guerra":return
	if sim.controlled_id!=0 and sim.controlled_id!=a:return
	_set_running(false)
	var d:=ConfirmationDialog.new();d.title="Capitulação";d.dialog_text=sim.realms[a].name+" deixará de ser independente e será incorporado a "+sim.realms[b].name+". Os habitantes serão preservados."
	add_child(d);d.confirmed.connect(func():status.text="Capitulação registrada." if sim.surrender(a,b,"Decisão do jogador.") else "A guerra já terminou.";d.queue_free())
	d.canceled.connect(d.queue_free);d.popup_centered()
