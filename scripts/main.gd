extends Node2D

const WORLD_END := 3200.0
const FLOOR := 470.0
const SPEED := 285.0
const JUMP := -590.0
const GRAVITY := 1450.0

var player := Vector2(100, FLOOR - 48)
var velocity := Vector2.ZERO
var facing := 1
var health := 5
var shards := 0
var camera_x := 0.0
var attack_time := 0.0
var hurt_time := 0.0
var jump_pressed := false
var attack_pressed := false
var fingers := {}
var enemies := []
var pickups := []
var won := false
var clock := 0.0

func _ready():
	for x in [520.0, 960.0, 1430.0, 1920.0, 2460.0, 2860.0]:
		enemies.append({"x": x, "hp": 2, "dir": -1})
	for x in [320.0, 760.0, 1190.0, 1680.0, 2180.0, 2670.0, 3070.0]:
		pickups.append(Vector2(x, FLOOR - 95.0))
	queue_redraw()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			jump_pressed = true
		if event.keycode in [KEY_J, KEY_K]:
			attack_pressed = true
	if event is InputEventScreenTouch:
		if event.pressed:
			var p = event.position
			var w = get_viewport_rect().size.x
			var action = ""
			if p.y > 300:
				if p.x < 145: action = "left"
				elif p.x < 280: action = "right"
				elif p.x > w - 140: action = "jump"
				elif p.x > w - 285: action = "attack"
			fingers[event.index] = action
			if action == "jump": jump_pressed = true
			if action == "attack": attack_pressed = true
		else:
			fingers.erase(event.index)

func held(action):
	return action in fingers.values()

func _process(delta):
	clock += delta
	if won:
		queue_redraw()
		return
	attack_time = maxf(0.0, attack_time - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	var dir = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or held("left"): dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or held("right"): dir += 1.0
	if dir != 0: facing = int(sign(dir))
	velocity.x = dir * SPEED
	velocity.y += GRAVITY * delta
	if jump_pressed and player.y >= FLOOR - 49:
		velocity.y = JUMP
	jump_pressed = false
	player += velocity * delta
	player.x = clampf(player.x, 24, WORLD_END - 24)
	if player.y >= FLOOR - 49:
		player.y = FLOOR - 49
		velocity.y = 0
	if attack_pressed and attack_time <= 0:
		attack_time = 0.32
		for e in enemies:
			if absf(float(e.x) - player.x) < 105 and sign(float(e.x) - player.x) == facing:
				e.hp -= 1
				e.x += facing * 18
		attack_pressed = false
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if e.hp <= 0:
			enemies.remove_at(i)
			continue
		if absf(e.x - player.x) < 330:
			e.dir = sign(player.x - e.x)
		else:
			e.dir = sin(clock + e.x) * 0.35
		e.x += e.dir * 58 * delta
		if hurt_time <= 0 and absf(e.x - player.x) < 43:
			health -= 1
			hurt_time = 0.9
			velocity.y = -250
			velocity.x = -facing * 180
			if health <= 0:
				health = 5
				player = Vector2(maxf(100, player.x - 220), FLOOR - 49)
				enemies.clear()
				for x in [520.0, 960.0, 1430.0, 1920.0, 2460.0, 2860.0]:
					enemies.append({"x": x, "hp": 2, "dir": -1})
	for i in range(pickups.size() - 1, -1, -1):
		if player.distance_to(pickups[i]) < 43:
			pickups.remove_at(i)
			shards += 1
	camera_x = clampf(player.x - get_viewport_rect().size.x * 0.42, 0, WORLD_END - get_viewport_rect().size.x)
	if player.x > WORLD_END - 75: won = true
	queue_redraw()

func wp(p):
	return Vector2(p.x - camera_x, p.y)

func _draw():
	var size = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101c30"))
	for i in range(12):
		var x = float(i) * 220 - fmod(camera_x * 0.2, 220)
		draw_colored_polygon(PackedVector2Array([Vector2(x-80, 390), Vector2(x+65, 145+(i%3)*30), Vector2(x+220,390)]), Color("#20364a"))
	for i in range(40):
		var sx = fposmod(i * 137.0 - camera_x * 0.12, size.x)
		var sy = float((i * 61) % 260) + 20
		draw_circle(Vector2(sx,sy), 1.4, Color("#91b3ba",0.7))
	draw_rect(Rect2(Vector2(-camera_x,FLOOR), Vector2(WORLD_END,150)), Color("#293c3b"))
	draw_rect(Rect2(Vector2(-camera_x,FLOOR), Vector2(WORLD_END,10)), Color("#8b966f"))
	for x in range(0, int(WORLD_END), 90):
		var sx = x - camera_x
		if sx > -90 and sx < size.x + 90:
			draw_line(Vector2(sx,FLOOR+25),Vector2(sx+28,FLOOR+25),Color("#52645a"),2)
	for x in [460.0, 900.0, 1370.0, 1850.0, 2390.0, 2780.0]:
		var sx = x - camera_x
		if sx > -60 and sx < size.x + 60:
			draw_rect(Rect2(sx,FLOOR-110,22,110),Color("#56635d"))
			draw_rect(Rect2(sx-12,FLOOR-117,46,12),Color("#9b9b7b"))
			draw_circle(Vector2(sx+11,FLOOR-140),7,Color("#63dcd0"))
	for p in pickups:
		var q = wp(p)
		draw_colored_polygon(PackedVector2Array([q+Vector2(0,-12),q+Vector2(10,0),q+Vector2(0,12),q+Vector2(-10,0)]),Color("#72e8dd"))
	for e in enemies:
		var q = Vector2(e.x-camera_x,FLOOR-23)
		draw_circle(q,20,Color("#17242d"))
		draw_circle(q+Vector2(0,-5),15,Color("#a65c4b"))
		draw_circle(q+Vector2(-5,-7),3,Color("#f6d58c"))
		draw_circle(q+Vector2(5,-7),3,Color("#f6d58c"))
		draw_rect(Rect2(q+Vector2(-16,-32),Vector2(32,4)),Color("#51353a"))
		draw_rect(Rect2(q+Vector2(-16,-32),Vector2(32*e.hp/2.0,4)),Color("#e17e6a"))
	var p = wp(player)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-10*facing,-38),p+Vector2(-28*facing,7),p+Vector2(10*facing,0),p+Vector2(12*facing,-38)]),Color("#c28a3e"))
	draw_rect(Rect2(p+Vector2(-11,-44),Vector2(22,36)),Color("#263d43"))
	draw_circle(p+Vector2(0,-55),15,Color("#d8a77b"))
	draw_rect(Rect2(p+Vector2(-15,-70),Vector2(30,8)),Color("#285257"))
	draw_circle(p+Vector2(6*facing,-55),2.5,Color("#24313a"))
	draw_circle(p+Vector2(0,-28),5,Color("#6ce4d8"))
	draw_line(p+Vector2(-7,-8),p+Vector2(-10,0),Color("#1d2931"),5)
	draw_line(p+Vector2(7,-8),p+Vector2(10,0),Color("#1d2931"),5)
	if attack_time > 0.16:
		draw_arc(p+Vector2(40*facing,-28),43,-0.8 if facing>0 else 2.35,0.8 if facing>0 else 3.95,18,Color("#c4fff2"),5)
	var font = ThemeDB.fallback_font
	draw_string(font,Vector2(22,32),"NILO  •  LA BRÚJULA DE LOS OLVIDADOS",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#f1e6c9"))
	draw_string(font,Vector2(22,61),"VIDA",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#d9b6a2"))
	for i in range(5):
		draw_circle(Vector2(72+i*22,56),7,Color("#e27669") if i<health else Color("#4b5059"))
	draw_string(font,Vector2(22,88),"FRAGMENTOS: %02d" % shards,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#79e7dc"))
	draw_string(font,Vector2(size.x-20,32),"SIGUE EL CAMINO  →",HORIZONTAL_ALIGNMENT_RIGHT,-1,13,Color("#c0d1c9"))
	button(Vector2(76,size.y-75),"◀")
	button(Vector2(205,size.y-75),"▶")
	button(Vector2(size.x-205,size.y-75),"⚔")
	button(Vector2(size.x-76,size.y-75),"↑")
	if won:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.04,0.06,0.8))
		draw_string(font,Vector2(size.x/2-210,size.y/2-10),"HAS ENCONTRADO EL LUGAR PERDIDO",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#f0dfb3"))
		draw_string(font,Vector2(size.x/2-100,size.y/2+28),"Fragmentos: %d" % shards,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#79e7dc"))

func button(pos,label):
	draw_circle(pos,40,Color(0.12,0.21,0.23,0.72))
	draw_arc(pos,40,0,TAU,36,Color(0.68,0.84,0.78,0.8),2)
	draw_string(ThemeDB.fallback_font,pos+Vector2(-12,8),label,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#f4e8ce"))
