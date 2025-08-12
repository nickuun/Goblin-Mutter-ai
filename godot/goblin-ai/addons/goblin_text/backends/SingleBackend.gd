

extends Node

var model := {}
var order := 3
var grammar := {}
var _rng := RandomNumberGenerator.new()
var _cache := {}
const MAX_CACHE := 512

var start_sentinel := "\u0002"

func _ready() -> void:
	_rng.randomize()
	_load_markov("res://addons/goblin_text/data/markov_model.json")
	_load_grammar("res://addons/goblin_text/data/grammar.json")

func _load_markov(path:String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		var obj = JSON.parse_string(f.get_as_text())
		order = int(obj.get("order", 3))
		model = obj.get("model", {})
		start_sentinel = String(obj.get("start", start_sentinel))


func _load_grammar(path:String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("GoblinText: could not open grammar at: " + path)
		return
	grammar = JSON.parse_string(f.get_as_text())

func _first_token(s: String) -> String:
	s = s.strip_edges()
	if s == "":
		return ""
	var parts: PackedStringArray = s.split(" ", false) # no empty chunks
	if parts.size() == 0:
		return ""
	return parts[0]

func _mk_tags(name: String, title: String, mood: String, quirk: String, haunt: String) -> String:
	var title_short: String = _short_title(title)
	var mood_key: String = _first_token(mood)
	var quirk_key: String = _first_token(quirk)
	return "[n:%s][t:%s][m:%s][q:%s][h:%s] " % [name, title_short, mood_key, quirk_key, haunt]

func _strip_tags(s:String) -> String:
	var re_tags := RegEx.new()
	re_tags.compile("\\[([ntmqh]):[^\\]]+\\]\\s*")
	return re_tags.sub(s, "", true)

func gen(name:String, title:String, mood:String, quirk:String, haunt:String, seed:int, variant:int=0) -> String:
	var key = "%s|%s|%s|%s|%s|%d|v=%d" % [name, title, mood, quirk, haunt, seed, variant]
	if _cache.has(key): return _cache[key]

	_rng.seed = seed
	var prefix := start_sentinel + _mk_tags(name, title, mood, quirk, haunt)
	var text := _sample(prefix, 90, 0.82)
	text = _post(_strip_tags(text))
	if _reject(text):
		text = _grammar_line(name, title, haunt)

	_cache[key] = text
	if _cache.size() > MAX_CACHE:
		_cache.erase(_cache.keys()[0])
	return text

func _sample(prefix:String, max_len:int, temperature:float) -> String:
	var out := ""
	var base_ctx := prefix.substr(max(0, prefix.length() - order), order)
	var ctx := base_ctx

	for i in range(max_len):
		var probs := model.get(ctx, null)

		# n-gram backoff: try shorter contexts if missing
		if probs == null:
			var back := ctx
			var found := false
			while back.length() > 0 and not found:
				back = back.substr(1)  # drop first char
				if back.length() == 0:
					break
				var p := model.get(back, null)
				if p != null:
					probs = p
					ctx = back
					found = true

			# still nothing? reset to the prefix context once
			if not found:
				ctx = base_ctx
				probs = model.get(ctx, null)

			# if STILL nothing, bail out gracefully
			if probs == null:
				# Comment this out if you don't want any warnings:
				# push_warning("GoblinText: no transition for ctx '" + ctx + "'")
				break

		var ch := _pick_weighted(probs, temperature)
		if ch == "\n":
			break
		out += ch

		var combined := ctx + ch
		var start := max(0, combined.length() - order)
		ctx = combined.substr(start, order)

	return out


func _pick_weighted(probs:Dictionary, temperature:float) -> String:
	var keys := probs.keys()
	var weights := []
	var sumv := 0.0
	for k in keys:
		var v = pow(float(probs[k]), 1.0 / max(0.01, temperature))
		weights.append(v)
		sumv += v
	var r := _rng.randf() * sumv
	for i in keys.size():
		r -= weights[i]
		if r <= 0.0:
			return String(keys[i])
	return String(keys.back())

func _post(s:String) -> String:
	s = s.strip_edges()
	var re := RegEx.new()
	re.compile("\\s+")
	return re.sub(s, " ", true)

func _reject(s:String) -> bool:
	if s.length() == 0 or s.length() > 120:
		return true
	var re := RegEx.new()
	re.compile("(.)\\1\\1\\1")  # 4+ repeated chars
	return re.search(s) != null

func _expand_once(s:String, gram:Dictionary, ctx:Dictionary, rng:RandomNumberGenerator) -> String:
	var out := s
	var re := RegEx.new()
	re.compile("#([A-Za-z0-9_]+)#")
	var m := re.search(out)
	while m:
		var key := m.get_string(1)
		var repl := ""
		if ctx.has(key):
			repl = String(ctx[key])
		elif gram.has(key) and gram[key] is Array and gram[key].size() > 0:
			repl = String(gram[key][rng.randi_range(0, gram[key].size()-1)])
		else:
			repl = "["+key+"]" # visible placeholder if missing
		out = out.substr(0, m.get_start()) + repl + out.substr(m.get_end())
		m = re.search(out)
	return out

func _short_title(t:String) -> String:
	if t.begins_with("The "): return t.substr(4)
	if t.begins_with("Of "): return t.substr(3).replace(" ", "-")
	return t

func _grammar_line(name:String, title:String, haunt:String) -> String:
	if grammar.is_empty():
		return "Oi boss, I’m workin’ on it."
	var ctx := {
		"name": name,
		"haunt": haunt,
		"title_short": _short_title(title)
	}
	var root = grammar.get("root", ["#aside#"]).pick_random()
	var line = _expand_once(root, grammar, ctx, _rng)
	# Expand until stable (handles nested tokens like #brag# → #tool#)
	for i in 4:
		var new_line := _expand_once(line, grammar, ctx, _rng)
		if new_line == line:
			break
		line = new_line
	return line
