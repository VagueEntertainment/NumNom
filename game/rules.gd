extends RefCounted

## NumNom's rules: a board of 8 x 6 number cookies and a rule ("Find even numbers", "Count by 3", "7 + 5", "9 - 4").
## Eat every cookie that fits it to finish the level; a cookie that doesn't fit costs a life. From level 4 a robot
## comes for the right cookies too.

const COLUMNS = 8
const ROWS = 6
const LIVES = 3
const ROBOT_LEVEL = 4
## The biggest number on a cookie, by difficulty.
const DIFFICULTY = {"easy": 10, "medium": 50, "hard": 100}

static func max_value(difficulty:String) -> int:
	return int(DIFFICULTY.get(difficulty, 10))

## COLUMNS * ROWS numbers from 1 to top.
static func grid(top:int, rng:RandomNumberGenerator) -> Array:
	var g = []
	for i in COLUMNS * ROWS:
		g.append(rng.randi_range(1, top))
	return g

## A rule for numbers up to top: {kind, text, n (count by, or the answer)}.
static func rule(top:int, rng:RandomNumberGenerator) -> Dictionary:
	var half = maxi(2, top / 2)
	match rng.randi_range(1, 6):
		1:
			return {"kind": "odd", "text": "Find odd numbers", "n": 0}
		2:
			return {"kind": "even", "text": "Find even numbers", "n": 0}
		3:
			var k = rng.randi_range(2, maxi(2, mini(half, 12)))
			return {"kind": "count_by", "text": "Count by %d" % k, "n": k}
		4:
			var k = rng.randi_range(1, half)
			return {"kind": "equals", "text": "%d + %d" % [k, k], "n": k * 2}
		5:
			var answer = rng.randi_range(2, top)
			var a = rng.randi_range(1, answer - 1)
			return {"kind": "equals", "text": "%d + %d" % [a, answer - a], "n": answer}
		_:
			var answer = rng.randi_range(1, top - 1)
			var a = rng.randi_range(answer + 1, top)
			return {"kind": "equals", "text": "%d - %d" % [a, a - answer], "n": answer}

static func fits(r:Dictionary, n:int) -> bool:
	match str(r.kind):
		"odd":
			return n % 2 == 1
		"even":
			return n % 2 == 0
		"count_by":
			return n % int(r.n) == 0
		_:
			return n == int(r.n)

static func answers(r:Dictionary, g:Array) -> int:
	return g.filter(func(n): return fits(r, n)).size()

## A level: {grid, rule} with at least one answer on the board. The same seed and level give the same board.
static func level(lvl:int, difficulty:String, seed:int) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([seed, lvl, difficulty])
	var top = max_value(difficulty)
	var g = grid(top, rng)
	for tries in 100:
		var r = rule(top, rng)
		if answers(r, g) > 0:
			return {"grid": g, "rule": r}
		if tries % 6 == 5:
			g = grid(top, rng)
	var even = {"kind": "even", "text": "Find even numbers", "n": 0}
	g[0] = 2
	return {"grid": g, "rule": even}

## Points for a cookie: bigger numbers and later levels are worth more.
static func points(lvl:int, difficulty:String) -> int:
	return 10 * lvl * {"easy": 1, "medium": 2, "hard": 3}.get(difficulty, 1)
