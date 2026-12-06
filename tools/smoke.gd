extends SceneTree
# Runs on source and release packs. Send the same keyboard events a player uses.
var game
var failures := 0
var keys: Array[String] = []
const STEPS := {Vector2i.UP: KEY_W, Vector2i.LEFT: KEY_A, Vector2i.DOWN: KEY_S, Vector2i.RIGHT: KEY_D, Vector2i.ZERO: KEY_SPACE}
const TEXT_KEYS := {KEY_W:"w",KEY_A:"a",KEY_S:"s",KEY_D:"d",KEY_SPACE:"Space",KEY_E:"e",KEY_F:"f",KEY_R:"r",KEY_N:"n"}

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func key(code: Key) -> void:
	keys.append(TEXT_KEYS[code])
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)

func hot(p: Vector2i, t: int) -> bool:
	if t % 4 != 3 or game.sheltered(p): return false
	for g in game.guards:
		if game.gap(p,g.path[(t / 4 + g.offset) % 4]) <= 1: return true
	return false

func go(goal: Vector2i) -> void:
	var from := Vector3i(game.at().x, game.at().y, game.beat % 16)
	var states: Array[Vector3i] = [from]
	var prior := {from: from}
	var last := from
	var i := 0
	while i < states.size():
		last = states[i]
		i += 1
		var pos := Vector2i(last.x,last.y)
		if pos == goal: break
		for d: Vector2i in STEPS:
			var at := pos+d
			var next := Vector3i(at.x,at.y,(last.z+1)%16)
			if not prior.has(next) and game.passable(at,game.aboard) and not hot(at,last.z):
				prior[next] = last
				states.append(next)
	if Vector2i(last.x,last.y) != goal:
		check(false,"No safe route to %s" % goal)
		return
	var route: Array[int] = []
	while last != from:
		var prev: Vector3i = prior[last]
		route.push_front(STEPS[Vector2i(last.x-prev.x,last.y-prev.y)])
		last = prev
	for step in route: key(step)
	check(game.at() == goal and game.outcome.is_empty(),"Routed movement failed to reach %s" % goal)

func recover(index: int) -> void:
	var door: Vector2i = game.CENTERS[index]+Vector2i(0,2)
	var park := door+Vector2i.DOWN
	var core: Vector2i = game.cores[0]
	go(park)
	var before: int = game.beat
	key(KEY_W)
	check(game.mech == park and game.beat == before and "Pilot-only" in game.note,"Walker passed through a narrow door")
	key(KEY_F)
	check(not game.aboard and game.pilot == park,"Failed to disembark on dry ground")
	go(core)
	key(KEY_F)
	check(not game.aboard,"Boarded the walker remotely")
	key(KEY_E)
	check(game.haul == index+1 and not game.cores.has(core),"Pilot failed to recover the core")
	go(door)
	key(KEY_F)
	check(game.aboard and game.mech == park,"Failed to board from one tile away")

func victory() -> void:
	key(KEY_E)
	check(game.outcome.is_empty() and "two amber cores" in game.note,"Departure accepted without two cores")
	recover(0)
	recover(1)
	go(game.GATE)
	key(KEY_E)
	check(game.outcome == "LIFT AWAY" and game.haul == 2,"Two-core extraction failed")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var initial: Array = game.cores.duplicate()
	var initial_field: Dictionary = game.terrain.duplicate()
	var before: int = game.beat
	await process_frame
	await process_frame
	check(game.beat == before,"Time passed without player input")
	victory()
	var win_keys := keys.duplicate()
	key(KEY_R)
	check(game.cores == initial and game.terrain == initial_field and game.beat == 0 and game.aboard,"Retry did not restore the seed")
	key(KEY_N)
	check(game.seed_id == 83 and game.terrain != initial_field,"New seed did not change the field")
	victory()
	key(KEY_R)
	go(Vector2i(13,7))
	key(KEY_D)
	var water := Vector2i(14,7)
	before = game.beat
	key(KEY_F)
	check(game.aboard and game.mech == water and game.beat == before,"Player exited into deep water")
	key(KEY_A)
	key(KEY_F)
	before = game.beat
	key(KEY_D)
	check(not game.aboard and game.pilot == Vector2i(13,7) and game.beat == before,"Walking into deep water was allowed")
	key(KEY_F)
	# Real keyboard route, then wait through enough pulses to lose the suit.
	key(KEY_R)
	keys.clear()
	go(Vector2i(5,8))
	key(KEY_F)
	for i in 53:
		if game.outcome.is_empty(): key(KEY_SPACE)
	check(game.outcome == "RUN LOST" and game.health == 0,"Pulses did not end a deliberately abandoned pilot run")
	var lose_keys := keys.duplicate()
	key(KEY_R)
	check(game.outcome.is_empty() and game.hull == 6 and game.health == 3 and game.haul == 0,"Run did not recover after defeat")
	if failures == 0:
		print("DEADWATER SMOKE PASSED: seeds 82 and 83, clock, pilot-only doors, water, cores, defeat and retry")
		print("REPLAY_WIN=", JSON.stringify(win_keys))
		print("REPLAY_LOSE_83=", JSON.stringify(lose_keys))
	quit(1 if failures else 0)
