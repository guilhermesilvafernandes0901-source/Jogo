class_name WorldArt
extends RefCounted
## Original procedural pixel art, independent of the renderer and simulation RNG.
const TILE := 16
const WATER := Color("#32647a")
const GRASS := Color("#719a55")
const WOOD := Color("#426d48")
const ROCK := Color("#777d72")
const INK := Color("#283c38")
const SHADOW := Color("#243c3c70")

static func h(x:int,y:int,salt:int=0)->int:
	return (absi(x*13763+y*23971+salt*571+(x*y*37)) ^ (x*97+y*199)) & 65535

static func box(img:Image,x:int,y:int,w:int,hh:int,color:Color)->void:
	var r:=Rect2i(x,y,w,hh).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	if r.has_area():img.fill_rect(r,color)

static func pix(img:Image,x:int,y:int,color:Color)->void:
	if x>=0 and y>=0 and x<img.get_width() and y<img.get_height():img.set_pixel(x,y,color)

static func tree(img:Image,x:int,y:int,variant:int)->void:
	# Pixel clusters: shadow, trunk, three canopy tones.
	var leaf:=Color("#49794c").lightened(float(variant%7-3)*.025)
	var small:=variant%5==0
	box(img,x-3,y+2,8,2,Color("#365742"))
	box(img,x-1,y,2,4,Color("#715440"))
	if small:
		box(img,x-2,y-3,5,5,Color("#345940"))
		box(img,x-3,y-1,7,3,Color("#345940"))
		box(img,x-2,y-3,4,4,leaf)
		box(img,x-1,y-4,3,2,leaf.lightened(.16))
	else:
		box(img,x-3,y-3,6,5,Color("#345940"))
		box(img,x-4,y-1,8,3,Color("#345940"))
		box(img,x-2,y-5,4,2,Color("#3b6545"))
		box(img,x-3,y-3,6,3,leaf)
		box(img,x-2,y-4,4,2,leaf.lightened(.14))
		box(img,x-3,y-2,3,2,leaf.lightened(.17))
		box(img,x+1,y-3,2,2,leaf.darkened(.08))
		if variant%3==0:box(img,x-1,y-4,2,1,Color("#83a45b"))

static func mountain(img:Image,x:int,y:int,variant:int)->void:
	for row in range(10):
		var half:=mini(6,1+int(row*.66))
		box(img,x-half,y+row,half*2+1,1,Color("#555f5f"))
		box(img,x-half,y+row,half+1,1,Color("#92968b"))
		if row<4:box(img,x-half,y+row,half+2,1,Color("#d3d1bb"))
		if row in [4,5] and variant%2==0:box(img,x-1,y+row,2,1,Color("#b8b8a6"))
	box(img,x-6,y+10,14,2,Color("#626f65"))

static func terrain_image(terrain:Array,width:int,height:int,seed:int)->Image:
	var img:=Image.create_empty(width*TILE,height*TILE,false,Image.FORMAT_RGBA8)
	img.fill(WATER)
	var bases:=[WATER,GRASS,WOOD,ROCK]
	# Entire ground layer is cached. Pixel texture is deterministic, not gameplay RNG.
	for y in range(height):
		for x in range(width):
			var i:=y*width+x
			var t:int=terrain[i]
			var ox:=x*TILE
			var oy:=y*TILE
			var b:Color=bases[t]
			var v:=float(h(x,y,seed)%9-4)*.014
			b=b.lightened(v)
			if t==0:
				var shore:=false
				for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
					var nx:int=x+d.x;var ny:int=y+d.y
					if nx>=0 and nx<width and ny>=0 and ny<height and terrain[ny*width+nx]!=0:shore=true
				if shore:b=Color("#4d8790").lightened(v)
			box(img,ox,oy,TILE,TILE,b)
			for q in range(14):
				var n:=h(x*17+q,y*31+q,seed+q)
				var xx:=n%15;var yy:=int(n/17.0)%15
				var tone:=b.lightened(.045 if q%3==0 else -.035)
				box(img,ox+xx,oy+yy,1+q%3,1,tone)
			if t==0:
				if h(x,y,seed+7)%4==0:
					var wy:=oy+4+h(x,y,seed)%8
					box(img,ox+4,wy,6,1,b.lightened(.14))
					box(img,ox+6,wy+1,3,1,b.lightened(.07))
				continue
			# Beach ribbons only where land meets actual water.
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var nx:int=x+d.x;var ny:int=y+d.y
				if nx>=0 and nx<width and ny>=0 and ny<height and terrain[ny*width+nx]!=0:continue
				if d==Vector2i.UP:
					box(img,ox,oy,TILE,2,Color("#d3bc87"));box(img,ox,oy,16,1,Color("#a2c9b1"))
				elif d==Vector2i.DOWN:
					box(img,ox,oy+14,TILE,2,Color("#d3bc87"));box(img,ox,oy+15,16,1,Color("#a2c9b1"))
				elif d==Vector2i.LEFT:
					box(img,ox,oy,2,TILE,Color("#d3bc87"));box(img,ox,oy,1,16,Color("#a2c9b1"))
				else:
					box(img,ox+14,oy,2,TILE,Color("#d3bc87"));box(img,ox+15,oy,1,16,Color("#a2c9b1"))
			# Broken sand/gravel transitions: more organic edge while retaining the tile topology.
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var nx:int=x+d.x;var ny:int=y+d.y
				if nx>=0 and nx<width and ny>=0 and ny<height and terrain[ny*width+nx]!=0:continue
				var k:=h(x,y,seed+int(d.x*31+d.y*17))
				var near:=3+k%9
				if d==Vector2i.UP:box(img,ox+near,oy+2,2,1,Color("#b3b188"))
				elif d==Vector2i.DOWN:box(img,ox+near,oy+13,2,1,Color("#b3b188"))
				elif d==Vector2i.LEFT:box(img,ox+2,oy+near,1,2,Color("#b3b188"))
				else:box(img,ox+13,oy+near,1,2,Color("#b3b188"))
			if t==2:
				var k:=h(x,y,seed)
				tree(img,ox+4+k%4,oy+6+int(k/17.0)%4,k)
				if h(x,y,seed+9)%4!=0:tree(img,ox+9+int(k/23.0)%4,oy+10+int(k/9.0)%3,h(y,x,seed))
			elif t==3:
				var k:=h(x,y,seed)
				mountain(img,ox+7+k%3,oy+2+int(k/15.0)%3,k)
			elif h(x,y,seed+11)%13==0:
				tree(img,ox+8,oy+8,h(x,y,seed))
			else:
				for q in range(2):
					var k:=h(x+q*23,y,seed+8)
					var xx:=ox+3+k%10;var yy:=oy+3+int(k/11.0)%10
					box(img,xx,yy,1,2,Color("#5b8149"))
					pix(img,xx+1,yy,Color("#b3b86e") if k%9==0 else Color("#86a75d"))
	return img

static func _sprite()->Image:
	var i:=Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
	i.fill(Color.TRANSPARENT)
	return i

static func roof(img:Image,c:Color,y:int=3)->void:
	# Roof silhouette in stepped pixel-art rows.
	for row in range(6):
		var w:=3+row*2
		box(img,8-int(w/2.0),y+row,w,1,c.darkened(.28) if row==5 else c.lightened(.10 if row<2 else -.06))
	box(img,3,y+3,2,2,c.lightened(.2))

static func building(kind:String,c:Color)->Image:
	var i:=_sprite()
	var stone:=Color("#a9aa91")
	var timber:=Color("#644735")
	var plaster:=Color("#d6bd91")
	box(i,2,13,13,2,SHADOW)
	match kind:
		"Campos":
			box(i,1,6,14,8,Color("#715a3c"))
			for x in [3,6,9,12]:
				box(i,x,7,2,7,Color("#b8974c"))
				for y in [7,10,13]:pix(i,x,y,Color("#e7c76f"))
			box(i,1,5,14,1,Color("#a58d5c"))
		"Templo":
			box(i,3,7,10,7,stone);box(i,2,6,12,2,Color("#e6d9b4"))
			for x in [4,7,10]:box(i,x,8,1,5,Color("#eee2c7"))
			box(i,7,10,2,4,INK);roof(i,Color("#c4ad72"),2)
			box(i,7,0,2,3,Color("#e4d2a4"))
		"Quartel":
			box(i,3,5,10,8,stone);box(i,2,4,12,2,Color("#686c62"))
			for x in [2,6,10]:box(i,x,2,3,3,stone)
			box(i,6,10,4,3,INK);box(i,7,1,1,5,Color("#4a422d"));box(i,8,1,4,3,c)
		"Muralhas":
			box(i,1,6,14,6,stone);box(i,1,9,14,2,Color("#777e75"))
			for x in [1,6,11]:box(i,x,3,3,4,Color("#c1c2a8"))
		"Mercado":
			box(i,2,8,12,1,timber);box(i,2,9,1,5,timber);box(i,13,9,1,5,timber)
			box(i,2,5,12,4,Color("#cda36a"))
			for x in [3,7,11]:box(i,x,5,2,4,c)
			box(i,4,10,8,3,Color("#9e7147"));box(i,5,9,2,2,Color("#dabb62"))
		"Serraria":
			box(i,3,8,10,5,timber);roof(i,Color("#a48653"))
			for x in [4,8,12]:box(i,x,12,3,2,Color("#b38d61"));pix(i,x+1,13,Color("#ead0a0"))
		"Mina":
			box(i,2,7,12,7,Color("#7f8d84"))
			box(i,4,5,8,2,stone);box(i,5,7,6,6,INK)
			box(i,4,7,1,6,timber);box(i,11,7,1,6,timber);box(i,5,6,6,1,timber)
			box(i,2,14,12,1,Color("#bba282"))
		"Oficina":
			box(i,3,8,11,6,plaster);roof(i,Color("#a66e50"))
			box(i,10,2,2,6,Color("#747b70"));box(i,7,10,3,4,INK);pix(i,4,10,Color("#e4c77d"))
		_:
			box(i,3,7,10,7,timber);box(i,4,8,8,5,plaster);roof(i,c)
			box(i,7,10,3,4,timber);box(i,4,9,2,2,Color("#6c8d90"))
			pix(i,12,12,Color("#ebc98b"))
	return i

static func person(c:Color,job:String,step:int,skin:int,child:bool)->Image:
	var i:=_sprite()
	var skins:=[Color("#e3b98a"),Color("#d0a178"),Color("#a97554"),Color("#f1cfaa")]
	var face:Color=skins[skin%skins.size()]
	box(i,4,13,9,2,SHADOW)
	var shift:=2 if child else 0
	box(i,6,3+shift,5,5,face)
	box(i,6,2+shift,5,2,Color("#59483b"))
	pix(i,9,5+shift,Color("#443c35"))
	box(i,5,8+shift,7,4-shift,c)
	box(i,5,8+shift,2,4-shift,c.darkened(.22))
	box(i,4,8+shift,1,3,face);box(i,12,8+shift,1,3,face)
	box(i,6,12,2,1+step,INK);box(i,9,12,2,2-step,INK)
	match job:
		"Agricultor":
			box(i,5,2+shift,7,1,Color("#dbc071"));box(i,7,1+shift,3,1,Color("#c6a45c"))
			pix(i,13,9,Color("#bbaa59"))
		"Lenhador":
			box(i,13,6,1,7,Color("#886647"));box(i,12,6,3,2,Color("#aab6b2"))
		"Mineiro":
			box(i,6,2+shift,5,2,Color("#c69c52"));pix(i,10,3+shift,Color("#f9db8e"))
		"Sacerdote":
			box(i,7,8+shift,3,4-shift,Color("#e2dfc4"))
		"Soldado":
			box(i,6,2+shift,5,2,Color("#8e9995"));box(i,13,5,1,7,Color("#ddd9c8"));box(i,4,8,3,4,c.darkened(.3))
		"Comerciante":
			box(i,11,9,3,3,Color("#9f7954"))
		"Construtor","Artesão":
			box(i,8,9,3,3,Color("#d9b997"))
	return i
