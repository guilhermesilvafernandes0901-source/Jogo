extends Control
const SAVE_PATH:="user://genesis_world_v2.dat"
const R=preload("res://scripts/society_rules.gd")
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
var selector_signature: int=0
var citizen_signature:int=0
var city_signature:int=0
var log_signature:int=0
var refresh_pending:=false

func _ready()->void:
	_build_ui()
	sim.changed.connect(func():refresh_pending=true)
	sim.generate(42)
	sim.demo()
	if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
	status.text="Mundo de demonstração · 4 civilizações autônomas · tempo pausado"
	refresh()

func _process(delta:float)->void:
	if running:
		elapsed+=delta*speed
		# Bound work per real frame; simulation time catches up without a render freeze.
		var ticks:=0
		while elapsed>=0.72 and ticks<5:
			elapsed-=0.72
			sim.tick()
			ticks+=1
		map.fraction=clampf(elapsed/0.72,0,1)
	else:map.fraction=1.0
	if refresh_pending:refresh()

func _style(bg:Color,border:Color,width:int=1,radius:int=6)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg;s.set_border_width_all(width);s.border_color=border;s.set_corner_radius_all(radius)
	s.content_margin_left=9;s.content_margin_right=9;s.content_margin_top=5;s.content_margin_bottom=5
	return s
func _button(parent:Container,label:String,action:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size.y=31;b.pressed.connect(action);parent.add_child(b);return b
func _label(parent:Container,value:String,font_size:int=14)->Label:
	var l:=Label.new();l.text=value;l.add_theme_font_size_override("font_size",font_size);parent.add_child(l);return l
func _option(parent:Container,values:Array)->OptionButton:
	var o:=OptionButton.new()
	for s in values:o.add_item(str(s))
	o.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(o);return o
func _rich(parent:Container,min_height:int=80)->RichTextLabel:
	var t:=RichTextLabel.new();t.bbcode_enabled=true;t.scroll_active=true;t.selection_enabled=true;t.size_flags_vertical=Control.SIZE_EXPAND_FILL;t.custom_minimum_size.y=min_height
	parent.add_child(t);return t
func _panel(parent:Container)->VBoxContainer:
	var p:=PanelContainer.new();p.add_theme_stylebox_override("panel",_style(Color("#19282e"),Color("#354b4b"),1,7))
	p.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var m:=MarginContainer.new()
	for side in ["top","bottom","left","right"]:m.add_theme_constant_override("margin_"+side,9)
	p.add_child(m)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",6);m.add_child(v);return v
func _tab(name:String)->VBoxContainer:
	var v:=VBoxContainer.new();v.name=name;v.add_theme_constant_override("separation",6)
	tabs.add_child(v);return v

func _build_ui()->void:
	var th:=Theme.new();th.default_font_size=13
	th.set_color("font_color","Label",Color("#e6eade"))
	th.set_color("default_color","RichTextLabel",Color("#e6eade"))
	th.set_stylebox("normal","Button",_style(Color("#263d3e"),Color("#46615a")))
	th.set_stylebox("hover","Button",_style(Color("#38544d"),Color("#83b498")))
	th.set_stylebox("pressed","Button",_style(Color("#35766b"),Color("#abcebc")))
	th.set_stylebox("disabled","Button",_style(Color("#222d31"),Color("#354248")))
	th.set_color("font_color","Button",Color("#e6eade"));theme=th
	var bg:=ColorRect.new();bg.color=Color("#101d25");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(bg)
	var root:=MarginContainer.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:root.add_theme_constant_override("margin_"+side,9)
	add_child(root)
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",7);root.add_child(v)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",7);v.add_child(header)
	var brand:=_label(header,"GENESIS",22);brand.add_theme_color_override("font_color",Color("#d7bd83"))
	_label(header,"Mundos & Civilizações",13)
	var sp:=Control.new();sp.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(sp)
	date=_label(header,"Ano 1 · Mês 01",16)
	run_button=_button(header,"▶ Rodar",func():running=not running;run_button.text="Ⅱ Pausar" if running else "▶ Rodar";status.text="Simulação ativa" if running else "Simulação pausada")
	_button(header,"+1 mês",func():sim.tick())
	var speed_box:=_option(header,["1×","4×","12×","36×"])
	speed_box.size_flags_horizontal=Control.SIZE_FILL
	speed_box.item_selected.connect(func(i):speed=[1,4,12,36][i])
	_button(header,"Salvar",func():status.text="Mundo salvo (versão 2)." if sim.save_to(SAVE_PATH)==OK else "Falha ao salvar.")
	_button(header,"Carregar",func():
		running=false;run_button.text="▶ Rodar"
		var err:=sim.load_from(SAVE_PATH)
		if err==OK:
			selected=0;person_id=0;city_id=0;army_id=0;selector_signature=0;citizen_signature=0;city_signature=0;log_signature=0
			if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
		status.text="Mundo carregado." if err==OK else "Não há salvamento v2 válido. O arquivo antigo não é sobrescrito."
	)
	var main:=HBoxContainer.new();main.size_flags_vertical=Control.SIZE_EXPAND_FILL;main.add_theme_constant_override("separation",8);v.add_child(main)
	var left:=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_vertical=Control.SIZE_EXPAND_FILL;main.add_child(left)
	var row:=HBoxContainer.new();left.add_child(row)
	_button(row,"+ Fundar reino",func():open_form(false))
	_button(row,"Novo mundo",confirm_new_world)
	_button(row,"Cancelar",func():map.founding=false;pending.clear();status.text="Fundação cancelada.")
	_button(row,"Centralizar",func():map.zoom=1.0;map.offset=Vector2.ZERO;map.queue_redraw())
	var layer:=_option(row,["Política","Terreno","Religião","Ideologia","Estabilidade"])
	layer.item_selected.connect(func(i):map.layer=layer.get_item_text(i);map.queue_redraw())
	var people_toggle:=CheckButton.new();people_toggle.text="Pessoas";people_toggle.button_pressed=true;row.add_child(people_toggle);people_toggle.toggled.connect(func(b):map.show_people=b;map.queue_redraw())
	summary=_label(left,"",13)
	map=WorldMap.new();map.sim=sim;map.size_flags_horizontal=Control.SIZE_EXPAND_FILL;map.size_flags_vertical=Control.SIZE_EXPAND_FILL;map.custom_minimum_size=Vector2(360,280)
	map.tile_clicked.connect(found);map.realm_selected.connect(select_realm);map.person_selected.connect(select_person);map.city_selected.connect(select_city);map.army_selected.connect(select_army)
	left.add_child(map)
	_label(left,"Roda: zoom · botão direito: arrastar · clique no reino/pessoa · Ctrl+clique na cidade",12)
	var right:=VBoxContainer.new();right.custom_minimum_size.x=365;main.add_child(right)
	var insp:=_panel(right)
	realm_select=_option(insp,["Selecione um reino"])
	realm_select.item_selected.connect(func(i):var id:=realm_select.get_item_id(i);if_valid_select(id))
	tabs=TabContainer.new();tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;insp.add_child(tabs)
	var kingdom:=_tab("Reino")
	realm_info=_rich(kingdom,175)
	mode=_button(kingdom,"Assumir governo",toggle_mode)
	edit_profile=_button(kingdom,"Editar características",func():open_form(true))
	var p_row:=HBoxContainer.new();kingdom.add_child(p_row);_label(p_row,"Prioridade");priority=_option(p_row,R.BUDGETS)
	var t_row:=HBoxContainer.new();kingdom.add_child(t_row);_label(t_row,"Tributo (%)");tax=SpinBox.new();tax.min_value=0;tax.max_value=40;tax.value=10;tax.step=1;tax.size_flags_horizontal=Control.SIZE_EXPAND_FILL;t_row.add_child(tax)
	apply_policy=_button(kingdom,"Aplicar política",func():sim.set_policy(selected,priority.get_item_text(priority.selected),tax.value/100.0);status.text="Política registrada.")
	var individuals:=_tab("Pessoas")
	_label(individuals,"Habitantes do reino selecionado")
	citizen_select=_option(individuals,["Selecione uma pessoa"])
	citizen_select.item_selected.connect(func(i):select_person(citizen_select.get_item_id(i)))
	_button(individuals,"Localizar pessoa no mapa",func():
		if sim.people.has(person_id) and sim.people[person_id].alive:map.zoom=4.0;map.center_at(sim.people[person_id].tile)
	)
	person_info=_rich(individuals,190)
	var cities_tab:=_tab("Cidades")
	city_select=_option(cities_tab,["Selecione uma cidade"])
	city_select.item_selected.connect(func(i):select_city(city_select.get_item_id(i)))
	_button(cities_tab,"Localizar cidade",func():
		if sim.cities.has(city_id):map.zoom=3.4;map.center_at(sim.cities[city_id].tile)
	)
	city_info=_rich(cities_tab,190)
	var society:=_tab("Sociedade")
	society_info=_rich(society,185)
	revolt_button=_button(society,"Intervir: provocar revolta",confirm_revolt)
	var diplomacy:=_tab("Diplomacia")
	_label(diplomacy,"Outro reino")
	target_select=_option(diplomacy,["Selecione"])
	target_select.item_selected.connect(func(_i):refresh_pending=true)
	var acts:=HBoxContainer.new();diplomacy.add_child(acts)
	for action in ["Comércio","Aliança","Guerra","Trégua"]:
		var btn:=_button(acts,action,func():diplomatic_action(action))
		dip_buttons.append(btn)
	diplomacy_info=_rich(diplomacy,190)
	var bottom:=HBoxContainer.new();v.add_child(bottom)
	var log_box:=_panel(bottom)
	log_box.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var log_header:=HBoxContainer.new();log_box.add_child(log_header)
	_label(log_header,"CRÔNICA",16)
	var log_gap:=Control.new();log_gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL;log_header.add_child(log_gap)
	event_filter=_option(log_header,["Todos os eventos","Reino selecionado","Guerras e política","Pessoas e cidades"])
	event_filter.size_flags_horizontal=Control.SIZE_FILL
	event_filter.item_selected.connect(func(_i):log_signature=0;refresh_pending=true)
	event_log=_rich(log_box,122);event_log.size_flags_vertical=Control.SIZE_FILL
	status=_label(v,"",13);status.add_theme_color_override("font_color",Color("#a9caaf"))
	_build_form()

func if_valid_select(id:int)->void:
	if id>0:select_realm(id)
func _build_form()->void:
	popup=ConfirmationDialog.new();popup.title="Fundar civilização";popup.ok_button_text="Confirmar";popup.min_size=Vector2i(470,550);add_child(popup)
	var form:=VBoxContainer.new();form.add_theme_constant_override("separation",5);popup.add_child(form)
	_label(form,"Nome")
	var name_input:=LineEdit.new();form.add_child(name_input);fields["name"]=name_input
	for def in [["government","Forma de governo",WorldSim.REGIMES],["economy","Sistema econômico",WorldSim.ECONOMIES],["ideology","Ideologia política",WorldSim.IDEOLOGIES],["religion","Religião oficial",WorldSim.FAITHS],["religious_policy","Política de culto",R.RELIGIOUS_POLICIES],["stance","Orientação militar",WorldSim.STANCES]]:
		_label(form,def[1]);fields[def[0]]=_option(form,def[2])
	_label(form,"População inicial")
	var pop:=SpinBox.new();pop.min_value=5;pop.max_value=200;pop.value=36;fields.population=pop;form.add_child(pop)
	popup.confirmed.connect(func():
		var spec:Dictionary={"name":fields.name.text,"population":int(fields.population.value)}
		for k in ["government","economy","ideology","religion","religious_policy","stance"]:
			var o:OptionButton=fields[k];spec[k]=o.get_item_text(o.selected)
		if edit_mode:sim.set_profile(selected,spec);status.text="Características alteradas; crenças individuais preservadas."
		else:pending=spec;map.founding=true;status.text="Clique em uma planície ou floresta livre."
	)
func open_form(edit:bool)->void:
	if edit and not sim.realms.has(selected):return
	edit_mode=edit;popup.title="Editar características" if edit else "Fundar civilização"
	fields.name.editable=not edit;fields.population.editable=not edit
	fields.name.text="" if not edit else sim.realms[selected].name
	fields.population.value=36 if not edit else sim.realms[selected].population
	for key in ["government","economy","ideology","religion","religious_policy","stance"]:
		var opt:OptionButton=fields[key];opt.select(0)
		if edit:
			for i in range(opt.item_count):
				if opt.get_item_text(i)==sim.realms[selected][key]:opt.select(i)
	popup.popup_centered()
func found(p:Vector2i)->void:
	var id:=sim.create_realm(p,pending)
	if id==0:status.text="Escolha terra habitável livre (limite de população: 2400).";return
	map.founding=false;pending.clear();select_realm(id);status.text="Civilização fundada; a população já pode evoluir sozinha."
func select_realm(id:int)->void:
	if not sim.realms.has(id):return
	if selected!=id:
		selected=id;army_id=0
		map.selected=id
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
	city_id=cid;tabs.current_tab=2;refresh_pending=true
func select_army(aid:int)->void:
	if not sim.armies.has(aid):return
	select_realm(sim.armies[aid].realm);army_id=aid;tabs.current_tab=4;refresh_pending=true
func toggle_mode()->void:
	if sim.controlled_id!=0:sim.controlled_id=0;status.text="Modo observador: o reino voltou ao governo autônomo."
	elif sim.realms.has(selected):sim.controlled_id=selected;status.text="Assumiu o governo de "+sim.realms[selected].name
	refresh_pending=true
func confirm_new_world()->void:
	var d:=ConfirmationDialog.new();d.title="Novo mundo?";d.dialog_text="Substitui o mundo atual. Salve antes se quiser preservá-lo.";add_child(d)
	d.confirmed.connect(func():
		running=false;run_button.text="▶ Rodar";selected=0;person_id=0;city_id=0;army_id=0;map.selected=0;map.founding=false;pending.clear()
		selector_signature=0;citizen_signature=0;city_signature=0;log_signature=0
		sim.generate(randi_range(1,9999999));status.text="Mundo vazio: funde suas civilizações.";d.queue_free())
	d.canceled.connect(d.queue_free);d.popup_centered()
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
	var signature:int=hash([selected,sim.realms.keys()])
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
	var people_sig:int=hash([selected,r.people])
	if citizen_signature!=people_sig:
		citizen_signature=people_sig;citizen_select.clear()
		for pid in r.people:
			citizen_select.add_item(sim.people[pid].name,pid)
		if citizen_select.item_count==0:citizen_select.add_item("Nenhum habitante",0)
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
	if selected!=0 and not sim.realms.has(selected):
		selected=0;map.selected=0;selector_signature=0
		if not sim.realms.is_empty():select_realm(sim.realms.keys()[0])
	date.text=sim.date_label()
	summary.text="%d reinos  ·  %d cidades  ·  %d habitantes  ·  %d exércitos  |  %s"%[sim.realms.size(),sim.cities.size(),sim.live_count(),sim.armies.size(),"Observador" if not sim.realms.has(sim.controlled_id) else "Governante de "+sim.realms[sim.controlled_id].name]
	refresh_selectors()
	var has:=sim.realms.has(selected)
	var governance:=has and sim.controlled_id==selected
	mode.disabled=not has and sim.controlled_id==0;mode.text="Voltar ao observador" if sim.controlled_id!=0 else "Assumir governo"
	edit_profile.disabled=not has
	apply_policy.disabled=not governance;priority.disabled=not governance;tax.editable=governance
	revolt_button.disabled=not has or sim.controlled_id!=0
	for b in dip_buttons:b.disabled=not has or target_select.item_count<1 or target_select.get_item_id(maxi(0,target_select.selected))==0 or (sim.controlled_id!=0 and not governance)
	realm_info.text="Selecione um território ou reino." if not has else realm_text(sim.realms[selected])
	person_info.text=person_text(person_id)
	city_info.text=city_text(city_id)
	society_info.text=society_text(selected)
	diplomacy_info.text=diplomacy_text(selected)
	var sig:int=hash([sim.chronicle.size(),sim.chronicle[0] if not sim.chronicle.is_empty() else {},selected,event_filter.selected])
	if sig!=log_signature:
		log_signature=sig
		var lines:PackedStringArray=[]
		for e in sim.chronicle:
			if lines.size()>=65:break
			if event_filter.selected==1 and selected not in e.affected:continue
			if event_filter.selected==2 and e.category not in ["Guerra","Guerra civil","Batalha","Anexação","Conquista","Revolução","Paz","Eleição","Sucessão","Diplomacia","Reforma","Exército"]:continue
			if event_filter.selected==3 and e.category not in ["Família","Pessoa","Construção","Colonização","Fundação"]:continue
			lines.append("[color=#a9c2a0]%s · %s[/color]  [b]%s[/b]\n%s"%[sim.date_label(e.month),safe(e.category),safe(e.subject),safe(e.reason)])
		event_log.text="\n\n".join(lines) if not lines.is_empty() else "Nenhum acontecimento para este filtro."
	map.queue_redraw()

func realm_text(r:Dictionary)->String:
	var title:="[font_size=20][color=%s][b]%s[/b][/color][/font_size]"%[r.color,safe(r.name)]
	return title+"\n[b]Líder:[/b] "+label_person(r.leader)+"\n"+safe(r.government)+" · "+safe(r.ideology)+"\n"+safe(r.economy)+" · "+safe(r.stance)+"\nReligião oficial: "+safe(r.religion)+"\n"+safe(r.religious_policy)+"\n\n[b]População[/b] %d  |  [b]Cidades[/b] %d\n[b]Território[/b] %d  |  [b]Moradias[/b] %d\nAlimentos %.0f (%+.1f/mês)\nMadeira %.0f · Pedra %.0f\nFerramentas %.0f · Tesouro %.0f\nEstabilidade %.0f/100 · Legitimidade %.0f/100\nTributo %.0f%%\n\n[b]Por que está assim?[/b]\n%s"%[r.population,r.cities.size(),r.tiles.size(),r.houses,r.food,r.last_food,r.wood,r.stone,r.tools,r.gold,r.stability,r.legitimacy,r.tax*100,safe(r.last_reason)]
func person_text(pid:int)->String:
	if not sim.people.has(pid):return "Escolha uma pessoa da lista ou clique em um personagem ao aproximar o mapa."
	var p:Dictionary=sim.people[pid]
	var alive:String="Vivo" if p.alive else "Falecido"
	var friends:PackedStringArray=[]
	for f in p.friends:
		if absf(p.friends[f])>=8:friends.append(label_person(f)+" (%+.0f)"%p.friends[f])
	if friends.size()>8:friends.resize(8)
	var children:PackedStringArray=[]
	for cid in p.children:children.append(label_person(cid))
	var hist:PackedStringArray=[]
	for h in p.history:hist.append(safe(h))
	return "[font_size=18][b]%s[/b][/font_size]\n%d anos · %s · %s\n[b]Traços:[/b] %s\n[b]Clã:[/b] %s  ·  Prestígio %.1f\n[b]Religião:[/b] %s (devoção %.0f)\n[b]Ideologia:[/b] %s\n[b]Atividade:[/b] %s\n\nSaúde %.0f · Descanso %.0f\nFome %.0f · Satisfação %.0f\nLealdade %.0f · Riqueza %.1f\nHabilidade %.2f\n\n[b]Família[/b]\nCônjuge: %s\nPais: %s, %s\nFilhos: %s\n\n[b]Relações[/b]\n%s\n\n[b]Memórias[/b]\n%s"%[safe(p.name),int(p.age/12.0),alive,safe(p.job),", ".join(p.traits),safe(sim.clans[p.clan].name),sim.clans[p.clan].prestige,safe(p.faith),p.devotion,safe(p.ideology),safe(p.activity),p.health,p.rest,p.hunger,p.mood,p.loyalty,p.wealth,p.skill,label_person(p.spouse),label_person(p.parents[0]),label_person(p.parents[1]),", ".join(children) if not children.is_empty() else "—","\n".join(friends) if not friends.is_empty() else "Ainda sem vínculos fortes.","\n".join(hist)]
func city_text(cid:int)->String:
	if not sim.cities.has(cid):return "Escolha um assentamento."
	var c:Dictionary=sim.cities[cid]
	var rows:PackedStringArray=[]
	for key in R.BUILDINGS:rows.append("%s: %d"%[key,c.buildings[key]])
	return "[font_size=18][b]%s[/b][/font_size]\n%s · %d habitantes\nSoberania: %s\nAgitação regional: %.0f/100\n\n[b]Construções[/b]\n%s\n\n[b]História[/b]\n%s"%[safe(c.name),safe(c.level),c.population,safe(sim.realms[c.realm].name) if sim.realms.has(c.realm) else "independente",c.unrest,"\n".join(rows),"\n".join(c.history)]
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
	return "[b]Grupos políticos[/b]\n"+"\n\n".join(f)+"\n\n[b]Crenças individuais[/b]\n"+"\n".join(faith)+"\n\n[b]Profissões[/b]\n"+"\n".join(jobs)+"\n\n[b]Clãs[/b]\n"+"\n".join(cs)+"\n\n[b]Regras institucionais[/b]\nCentralização %.0f%% · direitos %.0f%%\nCapital privado %.0f%% · redistribuição %.0f%%\nMobilização potencial %.0f%%"%[pol.centralization*100,pol.rights*100,eco.private*100,eco.redistribution*100,pol.military*100]
func diplomacy_text(id:int)->String:
	if not sim.realms.has(id):return "Selecione um reino."
	var lines:PackedStringArray=[]
	for other in sim.realms:
		if other==id:continue
		var rel:Dictionary=sim.relation(id,other)
		lines.append("[b]%s[/b] · %s\nOpinião %+.0f · %s\n%s\n%s"%[safe(sim.realms[other].name),safe(rel.status),rel.opinion,sim.date_label(rel.since),safe(rel.reason),"Fronteira comum" if not sim.border(id,other).is_empty() else "Sem fronteira comum"])
	var armies_text:PackedStringArray=[]
	for aid in sim.armies:
		var a:Dictionary=sim.armies[aid]
		if a.realm==id or aid==army_id:armies_text.append("[b]Exército %d[/b] · %d soldados\nMoral %.0f · vitórias %d\nAlvo: %s"%[aid,a.soldiers.size(),a.morale,a.wins,safe(sim.realms[a.enemy].name) if sim.realms.has(a.enemy) else "—"])
	return "[b]Relações internacionais[/b]\n"+"\n\n".join(lines)+"\n\n[b]Forças mobilizadas[/b]\n"+("\n\n".join(armies_text) if not armies_text.is_empty() else "Nenhuma força em campanha.")
