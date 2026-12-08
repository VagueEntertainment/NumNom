extends Control

## NumNom: pick a difficulty (or carry on a saved game), eat the cookies that fit the rule, keep going level by level.
## High scores are kept per difficulty for players who log in; the game is saved after every level, per account, on
## this device.

const Rules = preload("res://game/rules.gd")
const Progress = preload("res://game/progress.gd")
const Pads = preload("res://game/pads.gd")
const Tile = preload("res://components/number_tile.tscn")
const ScoreRow = preload("res://components/score_row.tscn")
const MODE_ORDER = ["easy", "medium", "hard"]  # %ScoreMode's order
const WON = preload("res://assets/img/won.png")
const LOST = preload("res://assets/img/lose.png")

var difficulty := "easy"
var level := 1
var lives := Rules.LIVES
var score := 0
var seed := 0
var current := {}     # Rules.level()
var left := 0         # right cookies still on the board
var taken := 0        # eaten by the robot this level
var cursor := 0
var playing := false
var progress_file := Progress.FILE  # tests use their own

func _ready() -> void:
	Config.ensure_loaded()
	Service.from_peer.connect(_on_from_peer)
	show_screen("Title")
	if !OS.has_feature("headless"):
		%Music.play()

func show_screen(which:String) -> void:
	for s in [%Title, %Game, %End, %Scores]:
		s.visible = s.name == which
	if which != "Game":
		playing = false
		%RobotComes.stop()
		%RobotEats.stop()
	if which == "Title":
		show_continue()
		%Easy.grab_focus()

func account() -> String:
	return str(Service.network_data.get("id", ""))

## Continue shows when this account (or the guest) has a saved game.
func show_continue() -> void:
	var saved = Progress.load_for(account(), progress_file)
	%Continue.visible = !saved.is_empty()
	if !saved.is_empty():
		%Continue.text = "Continue: level %d, %s" % [int(saved.level), str(saved.difficulty)]

func _on_login_changed(_account:String) -> void:
	show_continue()

#### Playing

func new_game(diff:String) -> void:
	difficulty = diff
	level = 1
	lives = Rules.LIVES
	score = 0
	seed = randi()
	start_level()

func continue_game() -> void:
	var saved = Progress.load_for(account(), progress_file)
	if saved.is_empty():
		return
	difficulty = str(saved.difficulty)
	level = int(saved.level)
	lives = int(saved.lives)
	score = int(saved.score)
	seed = randi()
	start_level()

func start_level() -> void:
	current = Rules.level(level, difficulty, seed)
	left = Rules.answers(current.rule, current.grid)
	taken = 0
	cursor = 0
	for c in %Grid.get_children():
		%Grid.remove_child(c)
		c.queue_free()
	for i in current.grid.size():
		var t = Tile.instantiate()
		%Grid.add_child(t)
		t.load_tile(i, int(current.grid[i]))
		t.picked.connect(pick)
	tiles()[0].set_cursor(true)
	%Rule.text = current.rule.text
	%Robot.visible = level >= Rules.ROBOT_LEVEL
	%Taken.text = ""
	playing = true
	show_bar()
	show_screen("Game")
	if level >= Rules.ROBOT_LEVEL:
		_robot_later()

func tiles() -> Array:
	return %Grid.get_children()

func show_bar() -> void:
	%Level.text = "Level %d" % level
	%Score.text = str(score)
	%Left.text = "%d to find" % left
	var lifes = %Lives.get_children()
	for i in lifes.size():
		lifes[i].visible = i < lives

## Eats cookie i: one that fits scores (and saves it from the robot); one that doesn't costs a life.
func pick(i:int) -> void:
	if !playing:
		return
	var t = tiles()[i]
	if t.eaten != "":
		return
	if Rules.fits(current.rule, t.number):
		t.eat("player")
		left -= 1
		score += Rules.points(level, difficulty)
		%Yum.play()
	else:
		t.wrong()
		lives -= 1
		%Wrong.play()
	show_bar()
	if lives <= 0:
		game_over()
	elif left <= 0:
		level_done()

func level_done() -> void:
	playing = false
	%RobotComes.stop()
	%RobotEats.stop()
	level += 1
	Progress.save_for(account(), {"difficulty": difficulty, "level": level, "lives": lives, "score": score}, progress_file)
	%EndImage.texture = WON
	%EndText.text = "Level done! %d points so far." % score + ("\nMechaheart took %d." % taken if taken > 0 else "")
	%Next.show()
	%Won.play()
	show_screen("End")
	%Next.grab_focus()

func game_over() -> void:
	playing = false
	Progress.clear_for(account(), progress_file)
	%EndImage.texture = LOST
	var kept = account() != ""
	if kept:
		Service.submit_score(difficulty, str(Service.network_data.get("username", "")), score)
	%EndText.text = "Out of lives at level %d: %d points.\n%s" % [level, score,
		"Your score is on the high score list." if kept else "Log in to put your score on the list."]
	%Next.hide()
	show_screen("End")

func _on_next_pressed() -> void:
	start_level()

#### The robot (from level 4): it marks a few right cookies, and eats those still there 3 seconds later.

func _robot_later() -> void:
	%RobotComes.start(randf_range(5.0, 13.0))

func _on_robot_comes_timeout() -> void:
	if !playing:
		return
	var free = tiles().filter(func(t): return t.eaten == "" and Rules.fits(current.rule, t.number))
	free.shuffle()
	for t in free.slice(0, randi_range(1, 3)):
		t.target(true)
	%Attack.play()
	%RobotEats.start()

func _on_robot_eats_timeout() -> void:
	if !playing:
		return
	for t in tiles():
		if t.targeted:
			t.eat("robot")
			left -= 1
			taken += 1
	%Taken.text = "Mechaheart took %d!" % taken if taken > 0 else ""
	show_bar()
	if left <= 0:
		level_done()
	else:
		_robot_later()

#### Keys and controllers

func _input(event:InputEvent) -> void:
	if !playing or (get_viewport().gui_get_focus_owner() is LineEdit and event is InputEventKey):
		return
	var r = Pads.read(event)
	if r.is_empty():
		return
	var cols = Rules.COLUMNS
	var n = tiles().size()
	var was = cursor
	match r[1]:
		"left":
			cursor = posmod(cursor - 1, n)
		"right":
			cursor = posmod(cursor + 1, n)
		"up":
			cursor = posmod(cursor - cols, n)
		"down":
			cursor = posmod(cursor + cols, n)
		"accept":
			pick(cursor)
		"back":
			show_screen("Title")
			return
	if was != cursor:
		tiles()[was].set_cursor(false)
		tiles()[cursor].set_cursor(true)
	get_viewport().set_input_as_handled()

#### High scores

func open_scores() -> void:
	show_screen("Scores")
	_on_score_mode_item_selected(%ScoreMode.selected)

func _on_score_mode_item_selected(i:int) -> void:
	%ScoresNote.text = "Loading…"
	Service.request_scores(MODE_ORDER[maxi(i, 0)], 10)

func _on_from_peer(_id, type, data) -> void:
	if type != "scores" or !%Scores.visible:
		return
	for c in %ScoreList.get_children():
		%ScoreList.remove_child(c)
		c.queue_free()
	var list = data.get("scores", [])
	for i in list.size():
		var r = ScoreRow.instantiate()
		%ScoreList.add_child(r)
		r.load_row(str(i + 1), str(list[i].get("player", "")), str(list[i].get("created_on", "")).left(10), str(list[i].get("score", 0)))
	%ScoresNote.text = "" if !list.is_empty() else "No scores yet."

func _on_quit_pressed() -> void:
	get_tree().quit()
