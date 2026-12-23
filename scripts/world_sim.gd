class_name WorldSim
extends RefCounted
## Core da simulação: independente da interface e testável sem janela.
signal changed
const WIDTH := 64
const HEIGHT := 42
const COLORS := ["#5cbdc1", "#ddae5c", "#ce7789", "#9dbb75", "#a994df", "#e29b6e", "#7da8e7", "#d2ce82"]
const REGIMES := ["Monarquia", "República", "Democracia", "Ditadura", "Teocracia", "Governo militar"]
const ECONOMIES := ["Mercado privado", "Planejada coletiva", "Mista", "Feudal", "Cooperativa"]
const IDEOLOGIES := ["Tradicionalismo", "Liberalismo", "Socialismo", "Nacionalismo", "Autoritarismo", "Fascismo", "Personalizada"]
const FAITHS := ["Cristianismo", "Islamismo", "Politeísmo", "Nenhuma", "Personalizada"]
const STANCES := ["Pacifista", "Defensiva", "Militarista", "Expansionista"]
var rng := RandomNumberGenerator.new()
var seed_value := 42
var month := 0
var terrain: Array = []
var owners: Array = []
var realms: Dictionary = {}
var chronicle: Array = []
var next_id := 1
var controlled_id := 0

func generate(world_seed: int = 42) -> void:
	seed_value = world_seed
	rng.seed = world_seed
	month = 0
	terrain.clear()
	owners.clear()
	realms.clear()
	chronicle.clear()
	next_id = 1
	controlled_id = 0
	var noise := FastNoiseLite.new()
	noise.seed = world_seed
	noise.frequency = 0.077
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var dx := (float(x) - WIDTH * 0.5) / (WIDTH * 0.5)
			var dy := (float(y) - HEIGHT * 0.5) / (HEIGHT * 0.5)
			var elevation := noise.get_noise_2d(x, y) * 0.58 + 0.30 - (dx * dx + dy * dy) * 0.54
			var tile := 0
			if elevation > -0.05:
				tile = 1
			if elevation > 0.21:
				tile = 2
			if elevation > 0.46:
				tile = 3
			terrain.append(tile)
			owners.append(0)
	changed.emit()

func index(pos: Vector2i) -> int:
	return pos.y * WIDTH + pos.x

func valid(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < WIDTH and pos.y < HEIGHT

func adjacent(idx: int) -> Array:
	var pos := Vector2i(idx % WIDTH, int(idx / float(WIDTH)))
	var result: Array = []
	for delta in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var p: Vector2i = pos + delta
		if valid(p):
			result.append(index(p))
	return result

func date_label(m: int = -1) -> String:
	var v := month if m < 0 else m
	return "Ano %d · Mês %02d" % [int(v / 12.0) + 1, v % 12 + 1]

func add_event(category: String, subject: String, reason: String, affected: Array = []) -> void:
	chronicle.push_front({"month": month, "category":category,"subject":subject,"reason":reason,"affected":affected})
	if chronicle.size() > 500:
		chronicle.resize(500)

func create_realm(pos: Vector2i, spec: Dictionary) -> int:
	if not valid(pos):
		return 0
	var idx := index(pos)
	if terrain[idx] == 0 or terrain[idx] == 3 or owners[idx] != 0:
		return 0
	var id := next_id
	next_id += 1
	var pop := clampi(int(spec.get("population", 30)), 5, 200)
	var name := str(spec.get("name", "")).strip_edges()
	if name.is_empty():
		name = "Reino %d" % id
	var r := {"id":id,"name":name,"color":COLORS[(id - 1) % COLORS.size()],
		"population":pop,"food":pop * 5.0,"wood":20.0,"gold":25.0,"stability":70.0,
		"government":str(spec.get("government", REGIMES[0])),
		"economy":str(spec.get("economy", ECONOMIES[2])),
		"ideology":str(spec.get("ideology", IDEOLOGIES[0])),
		"religion":str(spec.get("religion", FAITHS[3])),
		"stance":str(spec.get("stance", STANCES[1])),
		"capital":idx,"tiles":[idx],"houses":maxi(2, ceili(pop / 8.0)),
		"last_food":0.0,"last_growth":0,"tax":0.10,"policy":"Equilibrada"}
	realms[id] = r
	owners[idx] = id
	for i in adjacent(idx):
		if terrain[i] in [1,2] and owners[i] == 0:
			owners[i] = id
			r.tiles.append(i)
	add_event("Fundação", "%s foi fundado" % name, "%d colonos estabeleceram um território com %s, religião oficial: %s." % [pop,r.government,r.religion],[id])
	changed.emit()
	return id

func demo() -> void:
	for spec in [
		{"name":"Valória","government":"Monarquia","economy":"Mista","ideology":"Tradicionalismo","religion":"Cristianismo","stance":"Defensiva","population":36},
		{"name":"Irídia","government":"República","economy":"Mercado privado","ideology":"Liberalismo","religion":"Nenhuma","stance":"Expansionista","population":32},
		{"name":"Auren","government":"Democracia","economy":"Planejada coletiva","ideology":"Socialismo","religion":"Politeísmo","stance":"Pacifista","population":28}]:
		var spots: Array = []
		for i in range(terrain.size()):
			if terrain[i] != 1 or owners[i] != 0:
				continue
			var far := true
			for r in realms.values():
				var p := Vector2i(i % WIDTH, int(i / float(WIDTH)))
				var c := Vector2i(r.capital % WIDTH, int(r.capital / float(WIDTH)))
				if p.distance_to(c) < 15.0:
					far = false
			if far:
				spots.append(i)
		if not spots.is_empty():
			var i: int = spots[rng.randi_range(0, spots.size() - 1)]
			create_realm(Vector2i(i % WIDTH, int(i / float(WIDTH))), spec)

func tick() -> void:
	month += 1
	for id in realms.keys():
		var r: Dictionary = realms[id]
		if r.population <= 0:
			continue
		var pop: int = r.population
		var land: Array = r.tiles
		var plains := 0
		var woods := 0
		for i in land:
			if terrain[i] == 1: plains += 1
			if terrain[i] == 2: woods += 1
		var old_food: float = r.food
		var season := 0.65 if month % 12 in [0,1,11] else 1.12
		var labor_factor := 1.14 if r.policy == "Alimentos" else 1.0
		var produced := minf(float(pop) * 1.55, plains * 12.0 + woods * 5.0 + 10.0) * season * labor_factor
		var needed := float(pop)
		var deficit := maxf(0.0, needed - (old_food + produced))
		r.food = clampf(old_food + produced - needed, 0.0, pop * 12.0)
		r.last_food = produced - needed
		r.wood += woods * 1.8 + 1.0
		r.gold += pop * float(r.tax)
		var pressure := 3.0 if r.tax > 0.25 else (0.5 if r.tax > 0.15 else -0.3)
		r.stability = clampf(float(r.stability) + (0.65 if deficit == 0 else -5.0) - pressure, 0, 100)
		var growth := 0
		if deficit > 0:
			growth = -mini(pop - 1, maxi(1, int(deficit / 5.0)))
			if month % 3 == 0:
				add_event("Escassez", "%s enfrenta falta de alimento" % r.name, "Produção %.0f, consumo %.0f, déficit %.0f; estabilidade caiu." % [produced,needed,deficit],[id])
		elif r.food > pop * 2 and r.stability > 45 and month % 3 == 0:
			growth = maxi(1, int(pop * 0.025))
		r.population = maxi(1, pop + growth)
		r.last_growth = growth
		if r.houses * 8 < r.population and r.wood >= 10.0:
			r.houses += 1
			r.wood -= 10.0
			add_event("Construção", "%s construiu moradias" % r.name, "Número de habitantes superou a capacidade das casas; 10 unidades de madeira usadas.",[id])
		if month % 2 == 0 and r.food > r.population * 1.5 and r.wood >= 4 and r.stability > 35:
			expand(id)
		if month % 12 == 0:
			add_event("Relatório", "%s encerrou o ano com %d habitantes" % [r.name,r.population], "Território: %d células; estoque de alimento: %.0f; estabilidade: %.0f." % [land.size(),r.food,r.stability],[id])
	changed.emit()

func expand(id: int) -> bool:
	if not realms.has(id): return false
	var r: Dictionary = realms[id]
	var frontier: Array = []
	for i in r.tiles:
		for j in adjacent(i):
			if owners[j] == 0 and terrain[j] in [1,2] and not frontier.has(j):
				frontier.append(j)
	if frontier.is_empty(): return false
	var preferred := frontier.filter(func(i):return terrain[i] == 1)
	var available := preferred if not preferred.is_empty() else frontier
	var idx: int = available[rng.randi_range(0,available.size()-1)]
	owners[idx] = id
	r.tiles.append(idx)
	r.wood = maxf(0, r.wood - 4.0)
	add_event("Expansão", "%s expandiu suas fronteiras" % r.name, "Reserva alimentar e estabilidade permitiram ocupar uma região adjacente (%s)." % ("planície" if terrain[idx] == 1 else "floresta"),[id])
	return true

func set_policy(id: int, policy: String, tax: float) -> void:
	if not realms.has(id) or controlled_id != id: return
	var r: Dictionary = realms[id]
	r.policy = policy
	r.tax = clampf(tax,0,0.4)
	add_event("Governo", "%s alterou suas políticas" % r.name, "Prioridade: %s; tributo: %.0f%%." % [policy, r.tax * 100.0],[id])
	changed.emit()

func set_profile(id: int, spec: Dictionary) -> void:
	if not realms.has(id): return
	var r: Dictionary = realms[id]
	for key in ["government","economy","ideology","religion","stance"]:
		r[key] = str(spec.get(key,r[key]))
	add_event("Intervenção", "Perfil de %s foi alterado" % r.name, "O observador definiu %s, %s e religião oficial %s." % [r.government,r.ideology,r.religion],[id])
	changed.emit()

func save_to(path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return FileAccess.get_open_error()
	# store_var preserves integer dictionary keys and RNG state.
	f.store_var({"version":1,"seed":seed_value,"month":month,"terrain":terrain,"owners":owners,"realms":realms,"chronicle":chronicle,"next_id":next_id,"controlled_id":controlled_id,"rng_state":rng.state})
	return OK

func load_from(path: String) -> Error:
	if not FileAccess.file_exists(path): return ERR_FILE_NOT_FOUND
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null: return FileAccess.get_open_error()
	var data = f.get_var(false)
	if not data is Dictionary or data.get("version") != 1: return ERR_FILE_UNRECOGNIZED
	if not data.get("terrain") is Array or not data.get("owners") is Array or data.terrain.size() != WIDTH * HEIGHT or data.owners.size() != WIDTH * HEIGHT or not data.get("realms") is Dictionary or not data.get("chronicle") is Array: return ERR_FILE_CORRUPT
	for key in ["seed","month","next_id","controlled_id","rng_state"]:
		if not data.has(key): return ERR_FILE_CORRUPT
	seed_value = data.seed
	month = data.month
	terrain = data.terrain
	owners = data.owners
	realms = data.realms
	chronicle = data.chronicle
	next_id = data.next_id
	controlled_id = data.controlled_id
	rng.seed = seed_value
	rng.state = data.rng_state
	changed.emit()
	return OK
