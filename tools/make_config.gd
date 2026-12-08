extends SceneTree
## Writes res://thicket_config.dat: the game's Thicket identity and its store text. Run from the project folder:
##   godot --headless --path . -s tools/make_config.gd
## The SDK's tabs in the editor change the same file afterwards (store images, network).

func _init():
	await process_frame
	var Config = root.get_node("Config")
	Config.open_config()
	var p = Config.data.project
	p.name = "NumNom"
	p.company = "vagueentertainment"
	p.tld = "com"
	p.rdns = "com.vagueentertainment.numnom"
	p.version = "2.0.0"
	p.genre = ["Education", "Puzzle"]
	p.type = 0  # game
	Config.data.input = {"perfered": "mouse", "available": ["mouse", "touch", "keyboard", "gamepad"]}
	Config.data.shared = {}
	Config.data.store.display_name = "NumNom"
	Config.data.store.about = "A maths game for children. Eat the number cookies that fit the rule (odd numbers, count by 3, 7 + 5...) before Mechaheart the robot gets them. Three difficulties; your game is saved after every level."
	Config.write_config()
	print("wrote thicket_config.dat")
	quit()
