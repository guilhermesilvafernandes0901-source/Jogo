class_name WorldArt
extends RefCounted
## Original, deterministic 32x32 pixel art. World geography and visual variation are separate.
const TILE:=32
const SPRITE:=32
const WATER:=Color("#356b83")
const GRASS:=Color("#83a35b")
const WOOD:=Color("#567b47")
const ROCK:=Color("#878a78")
const INK:=Color("#344039")
const SHADOW:=Color("#243a2f75")
const EARTH:=Color("#785738")
const PLASTER:=Color("#dcbf8e")
const TIMBER:=Color("#5d4838")
const STONE:=Color("#a2a59a")

static func h(x:int,y:int,salt:int=0)->int:
	return (absi(x*13763+y*23971+salt*571+x*y*37) ^ (x*97+y*199)) & 65535

static func box(img:Image,x:int,y:int,w:int,hh:int,color:Color)->void:
	var r:=Rect2i(x,y,w,hh).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	if r.has_area():img.fill_rect(r,color)

static func pix(img:Image,x:int,y:int,color:Color)->void:
	if x>=0 and y>=0 and x<img.get_width() and y<img.get_height():img.set_pixel(x,y,color)

static func poly(img:Image,points:PackedVector2Array,color:Color)->void:
	if points.is_empty():return
	var lo:=points[0];var hi:=points[0]
	for p in points:
		lo=lo.min(p);hi=hi.max(p)
	for y in range(maxi(0,floori(lo.y)),mini(img.get_height(),ceili(hi.y)+1)):
		for x in range(maxi(0,floori(lo.x)),mini(img.get_width(),ceili(hi.x)+1)):
			if Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),points):img.set_pixel(x,y,color)

static func oval(img:Image,x:int,y:int,rx:int,ry:int,color:Color)->void:
	for yy in range(-ry,ry+1):
		var half:=floori(rx*sqrt(maxf(0.0,1.0-pow(float(yy)/maxi(1,ry),2))))
		box(img,x-half,y+yy,half*2+1,1,color)

static func tree(img:Image,x:int,y:int,variant:int)->void:
	var leaf:=Color("#456e43").lightened(float(variant%9-4)*.025)
	var rx:=5+variant%3
	var ry:=5+int(variant/11.0)%3
	oval(img,x+2,y+6,rx+2,3,Color("#456540"))
	box(img,x-1,y+1,3,9,Color("#694c32"))
	box(img,x-1,y+2,1,7,Color("#a47b4e"))
	oval(img,x,y,rx+1,ry+1,Color("#345537"))
	oval(img,x-1,y-1,rx,ry,leaf)
	oval(img,x-3,y-3,maxi(2,rx-2),maxi(2,ry-2),leaf.lightened(.18))
	oval(img,x+3,y+1,maxi(2,rx-3),maxi(2,ry-2),leaf.darkened(.12))
	for i in range(6):
		var k:=h(x+i,y,variant)
		pix(img,x-3+k%6,y-4+int(k/9.0)%5,leaf.lightened(.24))

static func mountain(img:Image,x:int,y:int,variant:int)->void:
	var w:=9+variant%3
	var height:=19+int(variant/13.0)%5
	oval(img,x+3,y+height-1,w+3,4,Color("#667568"))
	for row in range(height):
		var half:=mini(w,1+int(row*.53))
		box(img,x-half,y+row,half*2+1,1,Color("#59665c"))
		box(img,x-half,y+row,half+1,1,Color("#a9ab99"))
		if row<5+variant%3:box(img,x-half,y+row,half+2,1,Color("#e2e0cc"))
		if row%7==0 and row>6:box(img,x-2,y+row,3,1,Color("#8c9080"))
		if row>8 and row%4==0:pix(img,x-half+2,y+row,Color("#c0bfab"))

static func terrain_image(terrain:Array,width:int,height:int,seed:int)->Image:
	var img:=Image.create_empty(width*TILE,height*TILE,false,Image.FORMAT_RGBA8)
	img.fill(WATER)
	var bases:=[WATER,GRASS,WOOD,ROCK]
	for y in range(height):
		for x in range(width):
			var i:=y*width+x;var t:int=terrain[i]
			var ox:=x*TILE;var oy:=y*TILE
			var b:Color=bases[t].lightened(float(h(x,y,seed)%9-4)*.012)
			var near_water:Array=[]
			var near_land:=false
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
				var nx:int=x+d.x;var ny:int=y+d.y
				var value:int=terrain[ny*width+nx] if nx>=0 and nx<width and ny>=0 and ny<height else 0
				if value!=0:near_land=true
				elif d.x==0 or d.y==0:near_water.append(d)
			if t==0 and near_land:b=Color("#4b93a0").lightened(float(h(x,y,seed)%5-2)*.016)
			box(img,ox,oy,TILE,TILE,b)
			for q in range(26):
				var n:=h(x*37+q,y*61+q,seed+q)
				var xx:=n%30;var yy:=int(n/31.0)%31
				box(img,ox+xx,oy+yy,1+q%3,1,b.lightened(.045 if q%3==0 else -.035))
			if t==0:
				for q in range(3):
					var k:=h(x*4+q,y,seed+9)
					if k%3==0:
						var wx:=ox+2+k%19;var wy:=oy+3+int(k/17.0)%26
						box(img,wx,wy,5+k%5,1,b.lightened(.13))
						box(img,wx+2,wy+1,3,1,b.lightened(.07))
				continue
			for d in near_water:
				var sand:=Color("#d6bf8d");var foam:=Color("#b3d8bf")
				if d==Vector2i.UP:box(img,ox,oy,32,4,sand);box(img,ox,oy,32,1,foam)
				elif d==Vector2i.DOWN:box(img,ox,oy+28,32,4,sand);box(img,ox,oy+31,32,1,foam)
				elif d==Vector2i.LEFT:box(img,ox,oy,4,32,sand);box(img,ox,oy,1,32,foam)
				else:box(img,ox+28,oy,4,32,sand);box(img,ox+31,oy,1,32,foam)
				var k:=h(x,y,seed+int(d.x*31+d.y*17))
				var near:=5+k%19
				if d==Vector2i.UP:box(img,ox+near,oy+4,4,1,Color("#b6b281"))
				elif d==Vector2i.DOWN:box(img,ox+near,oy+27,4,1,Color("#b6b281"))
				elif d==Vector2i.LEFT:box(img,ox+4,oy+near,1,4,Color("#b6b281"))
				else:box(img,ox+27,oy+near,1,4,Color("#b6b281"))
			if t==2:
				var k:=h(x,y,seed)
				tree(img,ox+8+k%5,oy+8+int(k/17.0)%5,k)
				tree(img,ox+20+int(k/23.0)%5,oy+18+int(k/9.0)%4,h(y,x,seed))
				if k%3==0:tree(img,ox+8,oy+22,k+3)
			elif t==3:
				var k:=h(x,y,seed)
				mountain(img,ox+15+k%3,oy+3+int(k/15.0)%3,k)
			elif h(x,y,seed+11)%14==0:
				tree(img,ox+15,oy+13,h(x,y,seed))
			else:
				for q in range(5):
					var k:=h(x+q*23,y,seed+8)
					var xx:=ox+5+k%22;var yy:=oy+5+int(k/11.0)%22
					box(img,xx,yy,1,3,Color("#62894c"));pix(img,xx+1,yy+1,Color("#98b56a"))
					if k%11==0:pix(img,xx,yy,Color("#e6cf83"))
				if h(x,y,seed+4)%19==0:
					oval(img,ox+16,oy+23,3,2,Color("#697b66"));box(img,ox+14,oy+21,3,1,Color("#babca3"))
	return img

static func _sprite()->Image:
	var i:=Image.create_empty(SPRITE,SPRITE,false,Image.FORMAT_RGBA8)
	i.fill(Color.TRANSPARENT)
	return i

static func window(img:Image,x:int,y:int)->void:
	box(img,x-1,y-1,6,7,TIMBER)
	box(img,x,y,4,5,Color("#779ba2"))
	box(img,x,y,4,2,Color("#acc7c1"))
	box(img,x+1,y,1,5,TIMBER)

static func roof(img:Image,c:Color,y:int=4)->void:
	poly(img,PackedVector2Array([Vector2(2,y+13),Vector2(14,y),Vector2(18,y),Vector2(30,y+13)]),c.darkened(.32))
	poly(img,PackedVector2Array([Vector2(4,y+12),Vector2(15,y+1),Vector2(17,y+1),Vector2(28,y+12)]),c)
	poly(img,PackedVector2Array([Vector2(16,y+1),Vector2(28,y+12),Vector2(17,y+12)]),c.darkened(.26))
	for row in [4,7,10]:
		var half:int=row
		box(img,16-half,y+row,half*2,1,c.lightened(.10))
	box(img,3,y+13,26,2,c.darkened(.38))

static func house(img:Image,c:Color)->void:
	oval(img,17,28,14,3,SHADOW)
	box(img,5,15,23,13,TIMBER);box(img,6,16,20,11,PLASTER)
	box(img,22,16,5,11,Color("#ad9066"))
	box(img,6,24,20,2,Color("#a48c64"))
	box(img,4,27,25,2,Color("#59635a"))
	roof(img,c,2)
	box(img,14,20,5,8,TIMBER);box(img,15,21,3,7,Color("#936646"));pix(img,17,24,Color("#e2bd66"))
	window(img,8,19)
	window(img,21,19)

static func farm(img:Image,season:int)->void:
	box(img,1,3,30,27,Color("#6e5339"));box(img,2,4,28,24,Color("#98714a"))
	var crop:Color= [Color("#9fbf50"),Color("#cbd46a"),Color("#e5b64c"),Color("#b79b63")][clampi(season,0,3)]
	for x in range(4,29,5):
		box(img,x,5,3,22,Color("#735239"))
		for y in range(6,26,3):
			if season==3:
				pix(img,x+1,y,crop)
			else:
				box(img,x+1,y,1,2,crop.darkened(.34))
				box(img,x,y,3,1,crop)
				pix(img,x+1,y-1,crop.lightened(.25))
	# Posts and split-rail fence; a south gate leaves a walkable entrance.
	for y in [3,28]:
		box(img,1,y,30,1,Color("#b89a6a"))
		for x in [1,7,13,19,25,30]:box(img,x,y-2,1,4,TIMBER);pix(img,x,y-2,Color("#e2bd83"))
	box(img,1,3,1,26,TIMBER);box(img,30,3,1,26,TIMBER)
	for y in [8,14,20,26]:box(img,0,y,3,2,Color("#b09264"));box(img,29,y,3,2,Color("#b09264"))
	box(img,13,28,6,2,Color("#ae9063"))

static func building(kind:String,c:Color,season:int=1)->Image:
	var i:=_sprite()
	oval(i,17,28,13,3,SHADOW)
	match kind:
		"Campos":farm(i,season)
		"Serraria":
			box(i,4,14,22,13,TIMBER);box(i,6,16,18,10,Color("#bb9867"));roof(i,Color("#9b784d"),3)
			box(i,7,18,11,9,Color("#493c2f"))
			for x in [3,11,19]:
				box(i,x,25,10,5,Color("#765338"))
				box(i,x+1,25,8,2,Color("#b58853"))
				oval(i,x+9,27,2,2,Color("#ddbd83"));pix(i,x+9,27,EARTH)
			box(i,23,17,2,9,STONE);box(i,21,20,7,1,STONE)
		"Mina":
			poly(i,PackedVector2Array([Vector2(1,27),Vector2(6,9),Vector2(15,3),Vector2(24,8),Vector2(31,27)]),Color("#727d70"))
			poly(i,PackedVector2Array([Vector2(6,9),Vector2(15,3),Vector2(17,20),Vector2(5,24)]),Color("#b2b4a4"))
			box(i,9,15,15,13,TIMBER);box(i,11,16,11,12,Color("#28352e"));box(i,9,14,15,3,Color("#a28054"))
			for y in [24,27,30]:box(i,9,y,15,1,Color("#997c54"))
			box(i,12,24,1,8,STONE);box(i,20,24,1,8,STONE)
		"Oficina":
			house(i,Color("#a36f50"))
			box(i,24,3,4,12,Color("#626e67"));box(i,23,2,6,3,STONE)
			box(i,5,25,8,3,Color("#555e55"));box(i,7,22,4,3,Color("#9ea49a"))
			pix(i,24,1,Color("#b2b9ae70"))
		"Ferraria":
			house(i,Color("#695d50"))
			box(i,22,2,6,15,Color("#626862"));box(i,21,1,8,3,Color("#a1a398"))
			box(i,7,17,10,10,INK);box(i,9,19,6,7,Color("#ae5d36"));box(i,11,22,3,4,Color("#f0bd58"))
			box(i,21,25,9,3,Color("#4f5955"));box(i,23,22,5,3,STONE);box(i,25,28,2,2,INK)
			pix(i,24,0,Color("#bbbdbb88"))
		"Mercado":
			box(i,4,15,24,2,TIMBER);box(i,4,16,2,13,TIMBER);box(i,26,16,2,13,TIMBER)
			poly(i,PackedVector2Array([Vector2(3,15),Vector2(6,7),Vector2(26,7),Vector2(29,15)]),Color("#e5c38d"))
			for x in [7,15,23]:box(i,x,8,4,9,c);box(i,x,15,4,2,c.darkened(.25))
			box(i,7,22,19,4,Color("#9e7048"));box(i,8,20,16,3,Color("#d2a267"))
			for x in [9,14,20]:box(i,x,19,3,3,Color("#d6b64b"));pix(i,x,19,Color("#e5d183"))
			box(i,6,26,2,3,TIMBER);box(i,25,26,2,3,TIMBER)
		"Templo":
			box(i,4,12,24,16,STONE);box(i,5,14,22,13,Color("#d6d3bc"))
			poly(i,PackedVector2Array([Vector2(2,13),Vector2(16,1),Vector2(30,13)]),Color("#b69c68"))
			box(i,8,15,3,11,Color("#eee6cd"));box(i,21,15,3,11,Color("#eee6cd"))
			box(i,13,18,6,10,TIMBER);box(i,14,19,4,9,Color("#8b6d4d"))
			box(i,12,28,8,2,Color("#90998e"));box(i,3,29,26,1,Color("#636f64"))
		"Quartel":
			box(i,4,9,24,19,Color("#8a9388"));box(i,6,12,20,14,STONE)
			for x in [3,12,21]:box(i,x,5,6,6,Color("#b0b3a1"))
			box(i,11,19,10,9,INK);box(i,13,20,6,8,TIMBER)
			box(i,16,1,1,13,TIMBER);box(i,17,2,10,5,c)
			for x in [7,23]:box(i,x,15,2,4,Color("#56665d"))
		"Muralhas":
			box(i,1,10,30,17,STONE);box(i,1,20,30,3,Color("#737e72"))
			for x in [1,9,17,25]:box(i,x,5,5,7,Color("#c0c2b0"))
			for x in [5,14,23]:box(i,x,14,2,4,Color("#5a6860"))
		_:house(i,c)
	return i

static func person(c:Color,job:String,step:int,skin:int,child:bool,gear:Dictionary={})->Image:
	var i:=_sprite()
	var skins:=[Color("#e4ba8c"),Color("#d29f73"),Color("#a57454"),Color("#f0cfaa")]
	var face:Color=skins[skin%skins.size()]
	var hair:Color=[Color("#634b36"),Color("#3e332e"),Color("#967549"),Color("#805d3f")][skin%4]
	var shift:=4 if child else 0
	var working:=step in [3,4]
	var swing:=0 if not working else 1 if step==3 else 4
	var leg:=1 if step==1 else -1 if step==2 else 0
	oval(i,16,28,9,3,SHADOW)
	box(i,11,5+shift,11,10,INK);box(i,12,6+shift,9,8,face);box(i,12,4+shift,9,3,hair)
	box(i,11,6+shift,2,3,hair);pix(i,18,10+shift,Color("#493d34"));pix(i,19,12+shift,face.darkened(.16))
	# Civilian clothes are muted by profession; the kingdom color is a small sash.
	# Soldiers retain the recognizable realm uniform.
	var clothes:Dictionary={"Agricultor":Color("#9a9566"),"Lenhador":Color("#6d8356"),"Mineiro":Color("#78817d"),"Construtor":Color("#a28d67"),"Artesão":Color("#987956"),"Ferreiro":Color("#675e57"),"Comerciante":Color("#78939b"),"Sacerdote":Color("#d1c8aa"),"Criança":Color("#bd9b68"),"Ancião":Color("#928375")}
	var garment:Color=clothes.get(job,c).lightened(float(skin%4-1)*.035)
	box(i,9,15+shift,15,9-shift,INK);box(i,10,15+shift,13,8-shift,garment)
	box(i,10,16+shift,4,7-shift,garment.darkened(.22));box(i,14,21,9,2,TIMBER)
	box(i,18,15+shift,3,4,c.lightened(.05))
	box(i,7,16+shift,3,7-shift,face);box(i,24,16+shift+int(swing/2.0),3,5-int(shift/2.0),face)
	box(i,12,24,4,4+leg,INK);box(i,18,24,4,4-leg,INK)
	box(i,11,27+leg,5,2,TIMBER);box(i,18,27-leg,5,2,TIMBER)
	match job:
		"Agricultor":
			box(i,9,5+shift,15,2,Color("#e2c275"));box(i,13,2+shift,7,4,Color("#bc974e"))
			box(i,25,12+swing,2,13,Color("#8c6945"));box(i,24,24+swing,6,2,STONE)
		"Lenhador":
			box(i,25,9+swing,2,17-swing,Color("#886647"));box(i,23,9+swing,7,4,Color("#a9b4ad"))
		"Mineiro":
			box(i,11,4+shift,11,4,Color("#bc944e"));box(i,18,5+shift,4,2,Color("#eed684"))
			box(i,25,10+swing,1,13,Color("#886647"));box(i,22,10+swing,8,2,STONE)
		"Sacerdote":
			box(i,14,15+shift,5,9-shift,Color("#ece0c4"))
		"Soldado":
			box(i,11,4+shift,11,4,Color("#8a9a91"))
			var weapon:String=gear.get("weapon","Espada")
			if gear.get("armor",false):
				box(i,11,15,11,8,Color("#9ca8a2"));box(i,12,16,2,6,Color("#697872"));pix(i,19,17,c)
			match weapon:
				"Lança":
					box(i,26,3,1,24,TIMBER);box(i,25,2,3,5,Color("#dfddd0"))
				"Arco","Besta":
					box(i,26,7,1,17,Color("#d0b185"));box(i,28,10,2,11,TIMBER);box(i,26,7,3,1,TIMBER);box(i,26,23,3,1,TIMBER)
					if weapon=="Besta":box(i,23,16,9,2,STONE);box(i,27,15,1,7,TIMBER)
				"Machado":
					box(i,26,9,2,16,TIMBER);box(i,23,8,7,5,Color("#b9c0bc"))
				"Milícia":
					box(i,26,10,2,15,TIMBER)
				_:box(i,26,8,2,15,Color("#ddd9c8"));box(i,24,21,6,2,TIMBER)
			if gear.get("shield",gear.is_empty()):
				box(i,6,17,6,9,c.darkened(.35));box(i,8,18,2,5,c.lightened(.2))
		"Comerciante":
			box(i,22,18,7,7,Color("#9f7954"));box(i,23,18,5,2,Color("#d0aa6d"))
		"Construtor","Artesão","Ferreiro":
			box(i,15,17+shift,5,7-shift,Color("#d9b997"))
			box(i,25,16+swing,2,10-swing,Color("#825c3d"));box(i,23,14+swing,7,3,STONE)
	return i
