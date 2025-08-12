extends Node2D

# On-screen log so you can see lines in-game
var log_label: RichTextLabel

# Two goblin profiles
var gob_a := {
	"name":"Hob’nob",
	"title":"The Greedy",
	"mood":"scheming",
	"quirk":"collects teeth",
	"haunt":"flooded cellar"
}

var gob_b := {
	"name":"Skrik",
	"title":"Of The Deep",
	"mood":"cheerful",
	"quirk":"overly polite",
	"haunt":"market alleys"
}

# Base IDs make each goblin deterministic; 
# we add a small per-press counter to get new variants each time.
var a_base_id := 17
var b_base_id := 42
var a_roll := 0
var b_roll := 0

func _ready() -> void:
	randomize()
	print("GETTING READY!")
	print("Sire! A message...")

	# quick UI
	_make_log_ui()

	# first line to show it works
	_emit_goblin_a()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_emit_goblin_a()
	elif event.is_action_pressed("ui_cancel"):
		_emit_goblin_b()

func _emit_goblin_a() -> void:
	# seed tweaks for variety: base_id + roll
	var line := GoblinText.goblin_bark(gob_a, a_base_id + a_roll)
	a_roll += 1
	_log("[b]%s[/b]: %s" % [gob_a.name, line])

func _emit_goblin_b() -> void:
	var line := GoblinText.goblin_bark(gob_b, b_base_id + b_roll)
	b_roll += 1
	_log("[b]%s[/b]: %s" % [gob_b.name, line])

func _make_log_ui() -> void:
	var panel := Panel.new()
	panel.size = Vector2(900, 300)
	panel.position = Vector2(24, 24)
	add_child(panel)

	log_label = RichTextLabel.new()
	log_label.fit_content = false
	log_label.scroll_active = true
	log_label.bbcode_enabled = true
	log_label.size = panel.size - Vector2(16, 16)
	log_label.position = Vector2(8, 8)
	panel.add_child(log_label)

	_log("[i]Press[/i] [b]Enter[/b] (ui_accept) for Hob’nob.\nPress [b]Esc[/b] or [b]Backspace[/b] (ui_cancel) for Skrik.")

func _log(text: String) -> void:
	if not log_label:
		print(text)
		return
	print(text)
	log_label.append_text(text + "\n")
	log_label.scroll_to_line(log_label.get_line_count() - 1)
