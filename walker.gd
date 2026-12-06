extends Node2D

# Every action advances one beat. Rendering and mouse movement never advance the world.
const SIZE := Vector2i(31, 19)
const TILE := 28
const ORIGIN := Vector2(26, 103)
const GATE := Vector2i(3, 15)
const CENTERS := [Vector2i(7, 4), Vector2i(21, 5), Vector2i(25, 13)]
const NAMES := ["PUMP HOUSE", "EXCHANGE", "SEED VAULT"]
const DIRS := [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]
const BG := Color("#101b23")
const PANEL := Color("#172832")
const LINE := Color("#2d464f")
const INK := Color("#edf1e4")
const DIM := Color("#a7bfbc")
const LIME := Color("#d1e786")
const GOLD := Color("#fbc779")
const RED := Color("#ff8889")
const AQUA := Color("#8cdbd9")

var seed_id := 82
var terrain: Dictionary
var cores: Array[Vector2i]
var guards: Array
var mech: Vector2i
var pilot: Vector2i
var aboard := true
var hull := 6
var health := 3
var haul := 0
var beat := 0
var outcome := ""
var note := ""
var note_color := AQUA
var font: Font = ThemeDB.fallback_font

func _ready() -> void:
	new_run(82)

func new_run(n: int) -> void:
	seed_id = n
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	terrain = {}
	cores = []
	guards = []
	for y in SIZE.y:
		for x in SIZE.x:
			var p := Vector2i(x, y)
			if x in [14, 15] and y not in [3, 15]:
				terrain[p] = "water"
			elif x not in [3, 7, 21, 25] and y not in [3, 7, 8, 15, 16] and rng.randf() < 0.095:
				terrain[p] = "brush"
	for c: Vector2i in CENTERS:
		# A dry approach and surrounding alleys are always reserved.
		for y in range(-3, 4):
			for x in range(-3, 4):
				var p := c + Vector2i(x, y)
				terrain.erase(p)
				if abs(x) > 2 or abs(y) > 2: continue
				if x == 0 and y == 2: terrain[p] = "door"
				elif abs(x) == 2 or abs(y) == 2: terrain[p] = "wall"
				else: terrain[p] = "room"
		cores.append(c + Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 0)))
	var paths := [
		[Vector2i(5, 8), Vector2i(8, 8), Vector2i(10, 8), Vector2i(10, 10)],
		[Vector2i(19, 9), Vector2i(21, 9), Vector2i(24, 9), Vector2i(24, 8)],
		[Vector2i(27, 16), Vector2i(25, 17), Vector2i(23, 16), Vector2i(22, 15)]
	]
	for path in paths: guards.append({"path": path, "offset": rng.randi_range(0, path.size() - 1)})
	mech = GATE
	pilot = mech
	aboard = true
	hull = 6
	health = 3
	haul = 0
	beat = 0
	outcome = ""
	say("Recover two amber cores, then bring your walker back to the west lift.", AQUA)

func say(s: String, color: Color = INK) -> void:
	note = s
	note_color = color
	queue_redraw()

func at() -> Vector2i:
	return mech if aboard else pilot

func gap(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func passable(p: Vector2i, in_mech: bool) -> bool:
	if not Rect2i(Vector2i.ZERO, SIZE).has_point(p): return false
	var t: String = terrain.get(p, "")
	if in_mech: return t not in ["wall", "room", "door", "brush"]
	return t not in ["wall", "water"]

func guard_at(i: int) -> Vector2i:
	var g: Dictionary = guards[i]
	return g.path[(beat / 4 + int(g.offset)) % g.path.size()]

func sheltered(p: Vector2i) -> bool:
	return p == GATE or terrain.get(p, "") in ["wall", "room", "door"]

func act() -> void:
	var p := at()
	var struck := false
	if beat % 4 == 3 and not sheltered(p):
		for i in guards.size():
			if gap(p, guard_at(i)) <= 1:
				struck = true
				break
	beat += 1
	if struck:
		if aboard: hull -= 1
		else: health -= 1
		if hull == 0 or health == 0:
			outcome = "RUN LOST"
			say("The walker went dark." if aboard else "You didn't make it back to the walker.", RED)
		else:
			say("Survey pulse hit the hull. Step clear of red cells." if aboard else "Survey pulse hit you. Step clear of red cells.", RED)
	else:
		queue_redraw()

func walk(d: Vector2i) -> void:
	var p := at() + d
	if not passable(p, aboard):
		var t: String = terrain.get(p, "")
		if aboard and t in ["door", "room"]: say("Pilot-only entry. Park outside and press F.", GOLD)
		elif not aboard and t == "water": say("Too deep on foot. Use a bridge or ride the walker.", GOLD)
		else: say("Route blocked. No time passed.", DIM)
		return
	if aboard: mech = p
	pilot = p
	act()

func toggle_board() -> void:
	if aboard:
		if not passable(mech, false):
			say("No dry footing here. Leave the walker on dry ground.", GOLD)
			return
		pilot = mech
		aboard = false
		say("On foot. Enter through a mint doorway; F boards within one tile.", AQUA)
		act()
	elif gap(pilot, mech) <= 1:
		pilot = mech
		aboard = true
		say("Aboard. Floodwater is passable; mint doors and dense brush aren't.", AQUA)
		act()
	else:
		say("Move onto or next to the parked walker before boarding.", GOLD)

func interact() -> void:
	if at() == GATE:
		if not aboard: say("Board the walker before using the lift.", GOLD)
		elif haul < 2: say("The lift needs two amber cores. Explore any two buildings.", GOLD)
		else:
			outcome = "LIFT AWAY"
			say("%d cores recovered in %d turns." % [haul, beat], LIME)
		return
	if not aboard and cores.has(pilot):
		cores.erase(pilot)
		haul += 1
		health = mini(3, health + 1)
		say("Core secured. Suit restored by one." if haul < 2 else "Return to the west lift aboard the walker. A third core is optional.", LIME)
		act()
		return
	say("Stand on an amber core on foot, or use E at the lift.", DIM)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed: return
	var key: Key = e.keycode
	if not e.echo:
		if key == KEY_R: new_run(seed_id); return
		if key == KEY_N: new_run(seed_id + 1); return
	if not outcome.is_empty(): return
	match key:
		KEY_W, KEY_UP: walk(Vector2i.UP)
		KEY_A, KEY_LEFT: walk(Vector2i.LEFT)
		KEY_S, KEY_DOWN: walk(Vector2i.DOWN)
		KEY_D, KEY_RIGHT: walk(Vector2i.RIGHT)
		KEY_F:
			if not e.echo: toggle_board()
		KEY_E:
			if not e.echo: interact()
		KEY_SPACE:
			if not e.echo: say("Waited one turn.", DIM); act()

func tile_at(p: Vector2i) -> Vector2:
	return ORIGIN + Vector2(p) * TILE

func cell(p: Vector2i) -> Vector2:
	return tile_at(p) + Vector2.ONE * (TILE / 2.0)

func label(pos: Vector2, s: String, size: int, color: Color = INK) -> void:
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func rect(x: float, y: float, w: float, h: float, col: Color, filled := true, width := 1.0) -> void:
	draw_rect(Rect2(x, y, w, h), col, filled, -1.0 if filled else width)

func pips(x: int, y: int, count: int, max_count: int, color: Color) -> void:
	for i in max_count:
		rect(x + i * 31, y, 26, 8, color if i < count else LINE)

func draw_tile(p: Vector2i) -> void:
	var q := tile_at(p)
	var t: String = terrain.get(p, "")
	var v := float(posmod(17 * p.x + 29 * p.y + 11 * p.x * p.y, 11)) / 190.0
	var col := Color(0.133 + v, 0.212 + v, 0.219 + v)
	match t:
		"water": col = Color(0.098 + v, 0.235 + v, 0.294 + v)
		"brush": col = Color("#33473a")
		"wall": col = Color("#455667")
		"room": col = Color("#293040")
		"door": col = Color("#47716a")
	var bridge := p.x in [14, 15] and p.y in [3, 15]
	if bridge: col = Color("#5a675c")
	draw_rect(Rect2(q, Vector2(TILE-1, TILE-1)), col)
	match t:
		"water":
			for j in 3:
				draw_line(q + Vector2(3 + j * 2, 7 + j * 6), q + Vector2(24 - j * 3, 7 + j * 6), Color("#3b7381"))
		"brush":
			draw_colored_polygon(PackedVector2Array([q+Vector2(5,22),q+Vector2(14,4),q+Vector2(23,22)]), Color("#70865d"))
			draw_line(q + Vector2(14, 17), q + Vector2(14, 25), DIM)
		"wall":
			rect(q.x + 2,q.y + 2,24,6,LINE)
			rect(q.x + 3,q.y + 13,21,2,Color("#819399"))
		"door":
			rect(q.x + 2,q.y + 1,3,24,AQUA)
			rect(q.x + 22,q.y + 1,3,24,AQUA)
	if bridge: draw_line(q+Vector2(0,13),q+Vector2(28,13),GOLD)
	if t.is_empty() and not bridge:
		draw_circle(q + Vector2(5 + posmod(p.x * 2, 14), 5 + posmod(p.y * 7, 16)),1.0,Color("#566962"))

func _draw() -> void:
	if terrain.is_empty(): return
	rect(0,0,1200,760,BG)
	rect(0,79,1200,1,LINE)
	label(Vector2(26,25),"FIELD SERIES     /     022     /     FLOODED DISTRICT",13,DIM)
	label(Vector2(25,61),"DEADWATER WALKER",32,INK)
	label(Vector2(920,55),"SEED %03d   /   TURN %03d" % [seed_id,beat],17,AQUA)
	for y in SIZE.y:
		for x in SIZE.x: draw_tile(Vector2i(x,y))
	for i in CENTERS.size():
		var a := tile_at(CENTERS[i]+Vector2i(-2,-2))
		label(a + Vector2(3, -5), NAMES[i],13,INK)
	var gate := tile_at(GATE)
	rect(gate.x+2,gate.y+2,23,23,LIME,true)
	rect(gate.x+5,gate.y+5,17,17,BG,true)
	label(gate+Vector2(8,19),"L",15,LIME)
	for core in cores:
		var p := cell(core)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-9),p+Vector2(7,0),p+Vector2(0,9),p+Vector2(-7,0)]), GOLD)
		draw_circle(p,2.4,INK)
	for i in guards.size():
		var p := guard_at(i)
		if beat % 4 == 3:
			for d: Vector2i in DIRS + [Vector2i.ZERO]:
				if sheltered(p+d): continue
				var q := tile_at(p+d)
				rect(q.x+1,q.y+1,25,25,Color(0.85,0.24,0.24,0.44),true)
				rect(q.x+1,q.y+1,25,25,RED,false)
		var q := cell(p)
		draw_circle(q,8,RED)
		draw_circle(q,4,BG)
		draw_line(q+Vector2(-11,0),q+Vector2(11,0),RED,2)
	var m := cell(mech)
	var pilot_col := LIME if aboard else AQUA
	draw_circle(m,12,Color("#172832"))
	rect(m.x-9,m.y-9,18,16,pilot_col,false,2)
	rect(m.x-7,m.y+6,4,5,pilot_col)
	rect(m.x+3,m.y+6,4,5,pilot_col)
	rect(m.x-4,m.y-5,8,5,pilot_col)
	var f := cell(pilot)
	if not aboard:
		if pilot == mech: f += Vector2(9,-8)
		draw_circle(f,6,BG)
		draw_circle(f,4.5,LIME)
	draw_arc(f,14,0,TAU,20,LIME,1.35,true)
	rect(914,103,260,532,PANEL)
	for y in [170,303,423,522]:
		rect(930,y,227,1,LINE)
	label(Vector2(931,133),"RECOVERY MANIFEST",14,DIM)
	label(Vector2(931,158),"%d / 2 cores secured" % haul,22,GOLD)
	label(Vector2(931,199),"WALKER HULL",13,DIM)
	pips(931,208,hull,6,AQUA)
	label(Vector2(931,245),"PILOT SUIT",13,DIM)
	pips(931,254,health,3,LIME)
	label(Vector2(931,287),"ABOARD" if aboard else "ON FOOT",18,LIME)
	label(Vector2(931,332),"WASD / ARROWS   Move",15,INK)
	label(Vector2(931,356),"F   Exit / board nearby",15,INK)
	label(Vector2(931,380),"E   Recover / lift",15,INK)
	label(Vector2(931,404),"SPACE   Wait one turn",15,INK)
	label(Vector2(931,451),"R   Retry this seed",15,DIM)
	label(Vector2(931,475),"N   New seed",15,DIM)
	label(Vector2(931,503),"PULSE NEXT MOVE" if beat % 4 == 3 else "Pulse in %d turns" % (4 - beat % 4),15,RED if beat % 4 == 3 else DIM)
	label(Vector2(931,551),"MINT DOOR   Pilot only",15,AQUA)
	label(Vector2(931,575),"BLUE WATER   Walker only",15,AQUA)
	label(Vector2(931,599),"RED CELLS   Step clear",15,RED)
	label(Vector2(931,623),"L   West lift / extraction",15,LIME)
	rect(26,653,1148,72,PANEL)
	rect(26,653,4,72,note_color)
	label(Vector2(45,679),"RECOVERY RADIO",13,DIM)
	label(Vector2(45,709),note,18,note_color)
	if not outcome.is_empty():
		rect(0,0,1200,760,Color(0.039,0.07,0.095,0.76))
		rect(322,282,556,183,PANEL)
		rect(322,282,556,183,note_color,false,2)
		label(Vector2(354,334),outcome,37,note_color)
		label(Vector2(355,375),note,20,INK)
		label(Vector2(355,422),"R  Retry this seed      /      N  Explore another",17,DIM)
