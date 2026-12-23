extends SceneTree
const Sim=preload("res://scripts/legacy_reform/sim.gd")
var failures:=0
func check(condition:bool,message:String):
	if not condition:failures+=1;push_error(message)
func _initialize():call_deferred("run")
func run():
	var s=Sim.new()
	check(s.living().size()==28,"Initial residents")
	check(s.realms.size()==4 and s.realms[0].pop>500,"Larger independent realms")
	check(s.count_build("Lavoura")==2 and s.ruler==0 and s.heir==2,"Initial scenario")
	var before=s.stock.wood
	check(s.order("Lavoura",Vector2i(3,18)).begins_with("Obra"),"Place farming work")
	check(s.stock.wood==before-Sim.ITEMS.Lavoura.wood,"Materials actually charged")
	check(s.order("Casa",Vector2i(3,18)).begins_with("Escolha"),"Overlap rejected")
	for i in range(4):s.step()
	check(s.count_build("Lavoura")==3,"Workers complete construction")
	check(s.order("Igreja",Vector2i(16,3)).begins_with("Obra"),"Church can be funded after production")
	for i in range(7):s.step()
	check(s.count_build("Igreja")==1,"Church built")
	check(s.events.size()==1 and s.events[0].type=="tribute","First geopolitical event")
	var today=s.day;s.step();check(s.day==today,"Unresolved event pauses simulation")
	s.resolve(1);check(s.crisis_day==today+10,"Refusal schedules threat")
	check(s.set_role(4,"Soldado")=="Ordem registrada.","Actual citizen recruited")
	check(s.person(4).equipped and s.stock.arms==3,"Equipment reserved")
	var soldier=s.person(4).training;s.step();check(s.person(4).training>soldier,"Training progresses")
	for i in range(9):s.step()
	check(s.events.size()==1 and s.events[0].type=="raid","Raid follows announced warning")
	s.resolve(1);check(s.events.is_empty() and s.living().size()==28,"Defensive outcome")
	var snapshot=s.stock.duplicate();var save_day=s.day
	check(s.save_game(),"Save")
	var restored=Sim.new(42);check(restored.load_game() and restored.day==save_day and restored.stock==snapshot,"Save roundtrip")
	check(restored.rng.state==s.rng.state and restored.people==s.people and restored.buildings==s.buildings,"Persistent identities")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sim.SAVE_PATH))
	var successor=Sim.new();successor.person(0).alive=false;successor.succession();check(successor.ruler==2 and successor.person(2).role=="Governante","Dynastic succession")
	var diplomacy=Sim.new();diplomacy.diplomacy(2,"Presente");check(diplomacy.realms[2].relation==50,"Gift improves relationship");check(diplomacy.diplomacy(2,"Aliança")=="Decisão executada.","Alliance negotiable")
	var stable=Sim.new();var paid=0
	for i in range(240):
		if not stable.events.is_empty():
			var e=stable.events[0];var answer=stable.resolve(0)
			if answer!="Decisão registrada.":stable.resolve(1)
			if e.type=="tribute":paid+=1
		stable.step()
	check(stable.day>=200 and stable.living().size()>=27 and not stable.lost,"Balanced start over two years")
	var hunger=Sim.new();hunger.stock.food=0;for p in hunger.living():
		if p.role=="Agricultor":p.role="Servo"
	hunger.step();check(not hunger.events.is_empty() and hunger.events[0].type=="food","Automatic food crisis pause")
	print("Legado: ",failures," failures; day ",stable.day,", population ",stable.living().size(),", stock ",stable.stock,"; tribute decisions ",paid)
	quit(failures)
