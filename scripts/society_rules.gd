class_name SocietyRules
extends RefCounted
## Regras parametrizadas, fictícias e deliberadamente simplificadas.
const JOBS := ["Agricultor", "Lenhador", "Mineiro", "Construtor", "Comerciante", "Sacerdote", "Soldado", "Artesão"]
const TRAITS := ["Ambicioso", "Leal", "Piedoso", "Prudente", "Impulsivo", "Generoso", "Independente", "Sociável"]
const NAMES := ["Ari","Lia","Tomás","Inês","Dário","Mila","Nuno","Eva","Rui","Clara","Artur","Helena","Teo","Sara","Ivo","Luna","Elian","Amara","Davi","Joana","Rafael","Elisa","Gael","Aurora"]
const CLAN_NAMES := ["Vale","Fonte","Pedra","Luar","Bosque","Rio","Monte","Sol","Campo","Mar","Aurora","Vento"]
const BUILDINGS := ["Moradias","Campos","Serraria","Mina","Oficina","Mercado","Templo","Quartel","Muralhas"]
const RELIGIOUS_POLICIES := ["Liberdade de culto","Religião oficial","Culto obrigatório"]
const BUDGETS := ["Equilibrada","Alimentos","Infraestrutura","Defesa","Assistência","Domínio territorial"]
const TERRITORIAL_PRIORITY := "Domínio territorial"
const DIPLO := ["Neutro","Comércio","Aliança","Guerra","Trégua"]
static func economy_model(model: String) -> Dictionary:
	match model:
		"Mercado privado": return {"private":0.85,"redistribution":0.12,"trade":1.13,"planning":0.88}
		"Planejada coletiva": return {"private":0.06,"redistribution":0.83,"trade":0.72,"planning":1.10}
		"Feudal": return {"private":0.76,"redistribution":0.10,"trade":0.80,"planning":0.90}
		"Cooperativa": return {"private":0.42,"redistribution":0.70,"trade":0.96,"planning":1.06}
		_: return {"private":0.58,"redistribution":0.45,"trade":1.0,"planning":1.0}
static func political_model(r: Dictionary) -> Dictionary:
	var central := 0.35
	var rights := 0.70
	var military := 0.08
	match r.government:
		"Democracia": central=0.22; rights=0.90
		"República": central=0.35; rights=0.77
		"Monarquia": central=0.62; rights=0.50
		"Ditadura": central=0.91; rights=0.18
		"Teocracia": central=0.75; rights=0.34
		"Governo militar": central=0.88; rights=0.25; military=0.20
	match r.ideology:
		"Liberalismo": rights+=0.12; central-=0.10
		"Socialismo": central+=0.06
		"Nacionalismo": central+=0.08; military+=0.06
		"Autoritarismo": central+=0.18; rights-=0.18
		"Fascismo": central+=0.24; rights-=0.35; military+=0.14
		"Tradicionalismo": central+=0.08
	match r.stance:
		"Pacifista": military=0.025
		"Defensiva": military+=0.03
		"Militarista": military+=0.12
		"Expansionista": military+=0.16
	return {"centralization":clampf(central,0.0,1.0),"rights":clampf(rights,0.0,1.0),"military":clampf(military,0.025,0.38)}
static func level(population: int, infrastructure: int) -> String:
	if population>=75 and infrastructure>=8:return "Cidade"
	if population>=30 and infrastructure>=4:return "Vila"
	return "Aldeia"
