extends SceneTree
const Sim = preload("res://scripts/world_sim.gd")
func _initialize() -> void:
	var sim = Sim.new()
	sim.generate(42)
	assert(sim.terrain.size()==Sim.WIDTH*Sim.HEIGHT)
	sim.demo()
	assert(sim.realms.size()==3)
	var initial_tiles:int=0
	for r in sim.realms.values():initial_tiles+=r.tiles.size()
	for m in range(48):sim.tick()
	var after_tiles:int=0
	for r in sim.realms.values():
		assert(r.population>0 and r.food>=0 and r.stability>=0 and r.stability<=100)
		after_tiles+=r.tiles.size()
		for i in r.tiles:assert(sim.owners[i]==r.id)
	assert(after_tiles>initial_tiles)
	assert(sim.chronicle.size()>3)
	sim.controlled_id=1
	sim.set_policy(1,"Alimentos",0.15)
	assert(sim.realms[1].policy=="Alimentos")
	assert(sim.save_to("user://genesis_test.dat")==OK)
	var clone=Sim.new()
	assert(clone.load_from("user://genesis_test.dat")==OK)
	assert(clone.month==sim.month and clone.realms==sim.realms and clone.owners==sim.owners)
	clone.tick()
	sim.tick()
	assert(clone.realms==sim.realms and clone.owners==sim.owners)
	print("OK: três reinos, expansão autônoma, invariantes, políticas, salvamento e continuidade determinística.")
	quit()
