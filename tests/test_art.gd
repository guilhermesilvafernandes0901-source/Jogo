extends SceneTree
const Art=preload("res://scripts/world_art.gd")
var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error("FALHA ARTE: "+msg)
		failures+=1
func _initialize()->void:
	var world:=WorldSim.new();world.generate(42)
	var img:=Art.terrain_image(world.terrain,world.WIDTH,world.HEIGHT,world.seed_value)
	check(img.get_size()==Vector2i(2304,1472),"resolução dobrada da textura")
	check(img.get_pixel(0,0).a>.99,"terreno opaco")
	var again:=Art.terrain_image(world.terrain,world.WIDTH,world.HEIGHT,world.seed_value)
	check(img.get_data()==again.get_data(),"arte procedural determinística")
	var different:=Art.terrain_image(world.terrain,world.WIDTH,world.HEIGHT,world.seed_value+1)
	check(img.get_data()!=different.get_data(),"variação visual por seed")
	var atlas:=Image.create_empty(32*12,32*3,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("#263b34"))
	var idx:=0
	for b in SocietyRules.BUILDINGS:
		var sprite:=Art.building(b,Color("#64b2c1"))
		check(sprite.get_size()==Vector2i(32,32) and sprite.get_used_rect().has_area(),"construção "+b)
		atlas.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(idx*32,0))
		idx+=1
	idx=0
	for j in SocietyRules.JOBS:
		var sprite:=Art.person(Color("#e2b45a"),j,idx%3,idx%4,false)
		check(sprite.get_size()==Vector2i(32,32) and sprite.get_used_rect().has_area(),"personagem "+j)
		atlas.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(idx*32,32))
		idx+=1
	check(Art.building("Campos",Color.WHITE,0).get_data()!=Art.building("Campos",Color.WHITE,3).get_data(),"lavouras sazonais")
	check(Art.person(Color.WHITE,"Agricultor",3,0,false).get_data()!=Art.person(Color.WHITE,"Agricultor",4,0,false).get_data(),"animação de trabalho")
	var archer:=Art.person(Color.WHITE,"Soldado",1,0,false,{"weapon":"Arco","shield":false,"armor":false})
	var swordsman:=Art.person(Color.WHITE,"Soldado",1,0,false,{"weapon":"Espada","shield":true,"armor":true})
	check(archer.get_data()!=swordsman.get_data(),"armas e armadura desenhadas separadamente")
	check(Art.building("Ferraria",Color.WHITE).get_data()!=Art.building("Oficina",Color.WHITE).get_data(),"visual próprio da ferraria")
	idx=0
	for weapon in ["Milícia","Espada","Lança","Machado","Arco","Besta"]:
		for armored in [false,true]:
			var soldier:=Art.person(Color("#dba866"),"Soldado",1,idx%4,false,{"weapon":weapon,"shield":armored and weapon not in ["Arco","Besta"],"armor":armored})
			atlas.blend_rect(soldier,Rect2i(Vector2i.ZERO,soldier.get_size()),Vector2i(idx*32,64))
			idx+=1
	if "--preview" in OS.get_cmdline_user_args():
		img.resize(768,491,Image.INTERPOLATE_NEAREST)
		img.save_png("user://genesis_terrain_preview.png")
		atlas.resize(atlas.get_width()*3,atlas.get_height()*3,Image.INTERPOLATE_NEAREST)
		atlas.save_png("user://genesis_sprite_preview.png")
	print("Teste arte: ",failures," falhas")
	quit(0 if failures==0 else 1)
