extends SceneTree
## NumNom's headless tests: the rules, saved progress, and the real scene played as a child would. No server.
## Run by tests/run.sh.
var fails = 0
func ok(what, cond, detail = ""):
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, str(detail)])
	if !cond: fails += 1

func key(code:int) -> InputEventKey:
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e

func _init():
	await process_frame
	var Rules = load("res://game/rules.gd")
	ok("odd, even, count by", Rules.fits({"kind": "odd"}, 7) and !Rules.fits({"kind": "odd"}, 8) and Rules.fits({"kind": "even"}, 8)
		and Rules.fits({"kind": "count_by", "n": 3}, 9) and !Rules.fits({"kind": "count_by", "n": 3}, 10))
	ok("sums and differences fit their answer", Rules.fits({"kind": "equals", "n": 12}, 12) and !Rules.fits({"kind": "equals", "n": 12}, 11))
	var all_ok = true
	var rng = RandomNumberGenerator.new()
	rng.seed = 3
	for i in 300:
		var r = Rules.rule(10, rng)
		if r.kind == "equals":
			var e = r.text.split(" ")
			var v = int(e[0]) + int(e[2]) if e[1] == "+" else int(e[0]) - int(e[2])
			all_ok = all_ok and v == r.n and r.n >= 1 and r.n <= 10 and int(e[2]) >= 1
	ok("every sum or difference shows its answer, within easy's numbers", all_ok)
	var lv = Rules.level(5, "hard", 9)
	ok("a level: 48 cookies up to the difficulty's top, at least one answer", lv.grid.size() == 48 and lv.grid.max() <= 100
		and Rules.answers(lv.rule, lv.grid) > 0 and lv == Rules.level(5, "hard", 9))
	ok("later levels and harder games are worth more", Rules.points(3, "hard") == 90 and Rules.points(1, "easy") == 10)

	var P = load("res://game/progress.gd")
	var f = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	ok("nothing saved at first", P.load_for("u1", f).is_empty())
	P.save_for("u1", {"difficulty": "medium", "level": 4, "lives": 2, "score": 120}, f)
	P.save_for("", {"difficulty": "easy", "level": 2, "lives": 3, "score": 10}, f)
	var u1 = P.load_for("u1", f)
	ok("saved per account (and the guest's apart)", u1.level == 4 and u1.difficulty == "medium" and P.load_for("", f).level == 2, u1)
	P.clear_for("u1", f)
	ok("a game over clears it", P.load_for("u1", f).is_empty() and P.load_for("", f).level == 2)

	var m = load("res://main.tscn").instantiate()
	m.progress_file = f
	root.add_child(m)
	await process_frame
	ok("the guest's saved game shows Continue", m.get_node("%Continue").visible and "level 2" in m.get_node("%Continue").text, m.get_node("%Continue").text)
	m.new_game("easy")
	ok("a new game: the board, the rule, three lives", m.get_node("%Game").visible and m.tiles().size() == 48 and m.lives == 3
		and m.get_node("%Rule").text == m.current.rule.text)
	ok("no robot before level 4", !m.get_node("%Robot").visible)
	var wrong = m.tiles().filter(func(t): return !Rules.fits(m.current.rule, t.number))
	if !wrong.is_empty():
		m.pick(wrong[0].index)
		ok("a cookie that doesn't fit costs a life", m.lives == 2 and m.get_node("%Lives").get_child(2).visible == false)
	var right = m.tiles().filter(func(t): return Rules.fits(m.current.rule, t.number))
	m.pick(right[0].index)
	ok("one that fits scores and is eaten", m.score == 10 and right[0].eaten == "player" and m.left == right.size() - 1)
	m._input(key(KEY_RIGHT))
	m._input(key(KEY_DOWN))
	ok("arrows move the cursor across and down", m.cursor == 9 and m.tiles()[9].get_node("%Cursor").visible)
	for t in right.slice(1):
		m.pick(t.index)
	ok("all found: level done, and saved", m.get_node("%End").visible and m.level == 2 and P.load_for("", f).level == 2 and P.load_for("", f).score == m.score)
	m.level = 4
	m.start_level()
	ok("level 4: the robot comes", m.get_node("%Robot").visible and !m.get_node("%RobotComes").is_stopped())
	m._on_robot_comes_timeout()
	var marked = m.tiles().filter(func(t): return t.targeted)
	ok("it marks right cookies", marked.size() >= 1 and marked.all(func(t): return Rules.fits(m.current.rule, t.number)))
	m.pick(marked[0].index)
	var left_before = m.left
	m._on_robot_eats_timeout()
	ok("NomNum saves the one picked; the robot eats the rest", marked[0].eaten == "player" and marked.slice(1).all(func(t): return t.eaten == "robot")
		and m.taken == marked.size() - 1 and m.left == left_before - (marked.size() - 1))
	m.lives = 1
	var bad = m.tiles().filter(func(t): return t.eaten == "" and !Rules.fits(m.current.rule, t.number))
	if !bad.is_empty():
		m.pick(bad[0].index)
		ok("out of lives: game over, the save cleared, guests told to log in", m.get_node("%End").visible and !m.get_node("%Next").visible
			and P.load_for("", f).is_empty() and "Log in" in m.get_node("%EndText").text)
	m.open_scores()
	m._on_from_peer(1, "scores", {"scores": [{"player": "kim", "score": 300, "created_on": "2026-12-07"}]})
	ok("high scores list the service's", m.get_node("%ScoreList").get_child_count() == 1)
	m.queue_free()
	await process_frame
	print("SUMMARY  numnom %d failed" % fails)
	quit(1 if fails > 0 else 0)
