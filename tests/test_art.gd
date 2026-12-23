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
	check(img.get_size()==Vector2i(1152,736),"resolução da textura")
	check(img.get_pixel(0,0).a>.99,"terreno opaco")
	var again:=Art.terrain_image(world.terrain,world.WIDTH,world.HEIGHT,world.seed_value)
	check(img.get_data()==again.get_data(),"arte procedural determinística")
	var different:=Art.terrain_image(world.terrain,world.WIDTH,world.HEIGHT,world.seed_value+1)
	check(img.get_data()!=different.get_data(),"variação visual por seed")
	var atlas:=Image.create_empty(16*12,16*2,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("#263b34"))
	var idx:=0
	for b in SocietyRules.BUILDINGS:
		var sprite:=Art.building(b,Color("#64b2c1"))
		check(sprite.get_size()==Vector2i(16,16) and sprite.get_used_rect().has_area(),"construção "+b)
		atlas.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(idx*16,0))
		idx+=1
	idx=0
	for j in SocietyRules.JOBS:
		var sprite:=Art.person(Color("#e2b45a"),j,idx%2,idx%4,false)
		check(sprite.get_size()==Vector2i(16,16) and sprite.get_used_rect().has_area(),"personagem "+j)
		atlas.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(idx*16,16))
		idx+=1
	if "--preview" in OS.get_cmdline_user_args():
		img.save_png("user://genesis_terrain_preview.png")
		atlas.resize(atlas.get_width()*5,atlas.get_height()*5,Image.INTERPOLATE_NEAREST)
		atlas.save_png("user://genesis_sprite_preview.png")
	print("Teste arte: ",failures," falhas")
	quit(0 if failures==0 else 1)
