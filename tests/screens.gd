extends SceneTree
## NumNom's screens as PNGs (title, a level, the robot, level done) in OUT. Run by tests/screens.sh.

func shot(name:String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("PASS  " + name)

func _init():
	await process_frame
	var Rules = load("res://game/rules.gd")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await shot("1-title")
	m.new_game("medium")
	var right = m.tiles().filter(func(t): return Rules.fits(m.current.rule, t.number))
	for t in right.slice(0, 2):
		m.pick(t.index)
	await shot("2-level")
	m.level = 4
	m.start_level()
	m._on_robot_comes_timeout()
	await shot("3-robot")
	m.level_done()
	await shot("4-done")
	print("SUMMARY  screens")
	quit()
