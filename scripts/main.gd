extends Control
const SAVE_PATH := "user://genesis_world.dat"
var sim := WorldSim.new()
var map: WorldMap
var date:Label
var summary:Label
var realm_info:RichTextLabel
var event_log:RichTextLabel
var status:Label
var mode:Button
var speed_box:OptionButton
var tax:SpinBox
var priority:OptionButton
var apply_policy:Button
var edit_profile:Button
var selected := 0
var speed := 1
var elapsed := 0.0
var running := false
var popup: ConfirmationDialog
var fields:Dictionary = {}
var pending:Dictionary = {}
var edit_mode := false

func _ready() -> void:
	_build_ui()
	sim.changed.connect(refresh)
	sim.generate(42)
	sim.demo()
	status.text = "Mundo de demonstração • selecione um reino ou crie outro."
	refresh()

func _process(delta:float) -> void:
	if not running:return
	elapsed+=delta*speed
	while elapsed>=0.8:
		elapsed-=0.8
		sim.tick()

func _button(parent:Container,label:String, action:Callable) -> Button:
	var b:=Button.new()
	b.text=label
	b.custom_minimum_size.y=34
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _label(parent:Container, value:String, font_size:int=15) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	parent.add_child(l)
	return l

func _panel(parent:Container) -> VBoxContainer:
	var p:=PanelContainer.new()
	p.add_theme_stylebox_override("panel",_style(Color("#18282e"),Color("#31464b"),1,8))
	parent.add_child(p)
	var m:=MarginContainer.new()
	for side in ["top","bottom","left","right"]:m.add_theme_constant_override("margin_"+side,12)
	p.add_child(m)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",8)
	m.add_child(v)
	return v

func _style(bg:Color,border:Color, width:int=1,radius:int=6) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_border_width_all(width)
	s.border_color=border
	s.set_corner_radius_all(radius)
	s.content_margin_left=10
	s.content_margin_right=10
	s.content_margin_top=5
	s.content_margin_bottom=5
	return s

func _build_ui() -> void:
	var th:=Theme.new()
	th.default_font_size=14
	th.set_color("font_color","Label",Color("#e3e9df"))
	th.set_color("default_color","RichTextLabel",Color("#e3e9df"))
	th.set_stylebox("normal","Button",_style(Color("#24393c"),Color("#42605b")))
	th.set_stylebox("hover","Button",_style(Color("#38534f"),Color("#7baa97")))
	th.set_stylebox("pressed","Button",_style(Color("#39776a"),Color("#a0ccbb")))
	th.set_color("font_color","Button",Color("#e3e9df"))
	theme=th
	var bg:=ColorRect.new()
	bg.color=Color("#101c24")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var root:=MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:root.add_theme_constant_override("margin_"+side,12)
	add_child(root)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	root.add_child(v)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	v.add_child(header)
	var brand:=_label(header,"GENESIS",23)
	brand.add_theme_color_override("font_color",Color("#d6bc82"))
	var spacer:=Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	date=_label(header,"Ano 1 · Mês 01",17)
	_button(header,"Pausar / Rodar",func():running=not running;status.text="Simulação ativa" if running else "Simulação pausada")
	_button(header,"+1 mês",func():sim.tick())
	speed_box=OptionButton.new()
	for i in [1,4,12]:
		speed_box.add_item("%d×" % i,i)
	speed_box.item_selected.connect(func(i):speed=speed_box.get_item_id(i))
	header.add_child(speed_box)
	_button(header,"Salvar",func():status.text="Mundo salvo." if sim.save_to(SAVE_PATH)==OK else "Não foi possível salvar.")
	_button(header,"Carregar",func():
		var err:=sim.load_from(SAVE_PATH)
		if err==OK:
			selected=sim.controlled_id
			map.selected=selected
			refresh()
		status.text="Mundo carregado." if err==OK else "Nenhum salvamento válido.")
	var content:=HBoxContainer.new()
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	v.add_child(content)
	var left:=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(left)
	var toolbar:=HBoxContainer.new()
	left.add_child(toolbar)
	_button(toolbar,"+ Fundar reino",func():open_form(false))
	_button(toolbar,"Fronteiras",func():map.layers=not map.layers;map.queue_redraw())
	_button(toolbar,"Centralizar",func():map.zoom=1.0;map.offset=Vector2.ZERO;map.queue_redraw())
	_button(toolbar,"Novo mapa",_confirm_new_world)
	_button(toolbar,"Cancelar fundação",func():map.founding=false;pending.clear();map.queue_redraw();status.text="Fundação cancelada.")
	summary=_label(left,"",13)
	map=WorldMap.new()
	map.sim=sim
	map.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map.size_flags_vertical=Control.SIZE_EXPAND_FILL
	map.custom_minimum_size=Vector2(400,300)
	map.tile_clicked.connect(_found)
	map.realm_selected.connect(_select)
	left.add_child(map)
	_label(left,"Clique em terra de um reino para consultar • roda do mouse: zoom • botão direito: mover",12)
	var side:=VBoxContainer.new()
	side.custom_minimum_size.x=310
	content.add_child(side)
	var inspect:=_panel(side)
	_label(inspect,"REINO SELECIONADO",16)
	realm_info=RichTextLabel.new()
	realm_info.bbcode_enabled=true
	realm_info.fit_content=false
	realm_info.custom_minimum_size=Vector2(250,270)
	realm_info.scroll_active=true
	inspect.add_child(realm_info)
	mode=_button(inspect,"Assumir governo",_toggle_mode)
	edit_profile=_button(inspect,"Editar características",func():open_form(true))
	var p_row:=HBoxContainer.new()
	inspect.add_child(p_row)
	_label(p_row,"Prioridade")
	priority=OptionButton.new()
	for p in ["Equilibrada","Alimentos"]:priority.add_item(p)
	priority.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p_row.add_child(priority)
	var t_row:=HBoxContainer.new()
	inspect.add_child(t_row)
	_label(t_row,"Tributo (%)")
	tax=SpinBox.new()
	tax.min_value=0
	tax.max_value=40
	tax.value=10
	tax.step=1
	tax.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	t_row.add_child(tax)
	apply_policy=_button(inspect,"Aplicar política",func():
		sim.set_policy(selected,priority.get_item_text(priority.selected),tax.value/100.0)
		status.text="Política registrada.")
	var log_box:=_panel(side)
	log_box.get_parent().size_flags_vertical=Control.SIZE_EXPAND_FILL
	log_box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_label(log_box,"CRÔNICA DO MUNDO",16)
	event_log=RichTextLabel.new()
	event_log.bbcode_enabled=true
	event_log.custom_minimum_size.y=126
	event_log.size_flags_vertical=Control.SIZE_EXPAND_FILL
	event_log.scroll_active=true
	log_box.add_child(event_log)
	status=_label(v,"",13)
	status.add_theme_color_override("font_color",Color("#aac9af"))
	_build_form()

func _build_form() -> void:
	popup=ConfirmationDialog.new()
	popup.title="Fundar civilização"
	popup.ok_button_text="Confirmar"
	popup.min_size=Vector2i(440,440)
	add_child(popup)
	var form:=VBoxContainer.new()
	form.add_theme_constant_override("separation",6)
	popup.add_child(form)
	var name_input:=LineEdit.new()
	_label(form,"Nome")
	form.add_child(name_input)
	fields["name"]=name_input
	for def in [["government","Forma de governo",WorldSim.REGIMES],["economy","Sistema econômico",WorldSim.ECONOMIES],["ideology","Ideologia política",WorldSim.IDEOLOGIES],["religion","Religião oficial",WorldSim.FAITHS],["stance","Orientação militar",WorldSim.STANCES]]:
		_label(form,def[1])
		var opt:=OptionButton.new()
		for item in def[2]:opt.add_item(item)
		fields[def[0]]=opt
		form.add_child(opt)
	_label(form,"População inicial")
	var pop:=SpinBox.new()
	pop.min_value=5
	pop.max_value=200
	pop.value=30
	fields["population"]=pop
	form.add_child(pop)
	popup.confirmed.connect(func():
		var spec:Dictionary={"name":fields.name.text,"population":int(fields.population.value)}
		for k in ["government","economy","ideology","religion","stance"]:
			var o:OptionButton=fields[k]
			spec[k]=o.get_item_text(o.selected)
		if edit_mode:
			sim.set_profile(selected,spec)
			status.text="Características atualizadas. Consulte a crônica."
		else:
			pending=spec
			map.founding=true
			map.queue_redraw()
			status.text="Clique em uma planície ou floresta livre."
	)

func open_form(edit:bool) -> void:
	if edit and not sim.realms.has(selected):return
	edit_mode=edit
	popup.title="Editar características" if edit else "Fundar civilização"
	fields.name.editable=not edit
	fields.population.editable=not edit
	fields.name.text="" if not edit else sim.realms[selected].name
	fields.population.value=30 if not edit else sim.realms[selected].population
	for key in ["government","economy","ideology","religion","stance"]:
		var opt:OptionButton=fields[key]
		opt.select(0)
		if edit:
			for i in range(opt.item_count):
				if opt.get_item_text(i)==sim.realms[selected][key]:opt.select(i)
	popup.popup_centered()

func _found(pos:Vector2i) -> void:
	var id:=sim.create_realm(pos,pending)
	if id==0:
		status.text="Escolha terra livre, sem montanha ou água."
		return
	map.founding=false
	pending.clear()
	_select(id)
	status.text="Reino fundado. A civilização evoluirá sozinha."
	map.queue_redraw()

func _select(id:int) -> void:
	selected=id
	map.selected=id
	if sim.realms.has(id):
		var r:Dictionary=sim.realms[id]
		tax.value=r.tax*100
		priority.select(1 if r.policy=="Alimentos" else 0)
	refresh()

func _toggle_mode() -> void:
	if sim.controlled_id!=0:
		sim.controlled_id=0
		status.text="Modo observador. O reino voltou ao controle autônomo."
	elif sim.realms.has(selected):
		sim.controlled_id=selected
		status.text="Modo governante: "+sim.realms[selected].name
	refresh()

func _confirm_new_world() -> void:
	var d:=ConfirmationDialog.new()
	d.title="Novo mundo?"
	d.dialog_text="Esta ação substitui a simulação atual. Salve antes se quiser preservá-la."
	add_child(d)
	d.confirmed.connect(func():
		running=false
		selected=0
		map.selected=0
		map.founding=false
		pending.clear()
		sim.generate(randi_range(1,9999999))
		status.text="Mundo vazio gerado: crie suas civilizações."
		d.queue_free()
	)
	d.canceled.connect(d.queue_free)
	d.popup_centered()

func _safe(value:Variant) -> String:
	return str(value).replace("[","［").replace("]","］")

func refresh() -> void:
	if map==null:return
	date.text=sim.date_label()
	var total:=0
	for r in sim.realms.values():total+=int(r.population)
	summary.text="%d reinos  •  %d habitantes  •  %s" % [sim.realms.size(),total,"Observador" if sim.controlled_id==0 else "Governante de "+sim.realms[sim.controlled_id].name]
	map.queue_redraw()
	mode.disabled=selected==0 and sim.controlled_id==0
	mode.text="Voltar ao observador" if sim.controlled_id!=0 else "Assumir governo"
	edit_profile.disabled=not sim.realms.has(selected)
	var govern:=selected!=0 and sim.controlled_id==selected
	apply_policy.disabled=not govern
	tax.editable=govern
	priority.disabled=not govern
	if sim.realms.has(selected):
		var r:Dictionary=sim.realms[selected]
		realm_info.text="[font_size=20][color=%s][b]%s[/b][/color][/font_size]\n%s · %s\n%s\nReligião: %s\nPostura: %s\n\n[b]População[/b]  %d\n[b]Território[/b]  %d células\n[b]Moradias[/b]  %d\n[b]Alimentos[/b]  %.0f  (saldo %.1f)\n[b]Madeira[/b]  %.0f\n[b]Tesouro[/b]  %.0f\n[b]Estabilidade[/b]  %.0f/100\nTributo: %.0f%%" % [r.color,_safe(r.name),_safe(r.government),_safe(r.economy),_safe(r.ideology),_safe(r.religion),_safe(r.stance),r.population,r.tiles.size(),r.houses,r.food,r.last_food,r.wood,r.gold,r.stability,r.tax*100]
	else:realm_info.text="Selecione um território no mapa para investigar sua civilização."
	var lines:PackedStringArray=[]
	for i in range(mini(30,sim.chronicle.size())):
		var e:Dictionary=sim.chronicle[i]
		lines.append("[color=#9eaf99]%s · %s[/color]\n[b]%s[/b]\n%s" % [sim.date_label(e.month),_safe(e.category),_safe(e.subject),_safe(e.reason)])
	event_log.text="\n\n".join(lines)
