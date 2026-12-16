extends Node3D
## Memilih cerita lewat argumen perintah, contoh: godot --path . -- story=ps1_lorong
## Tanpa argumen, cerita bawaannya adalah "pesawat_kertas".

func _ready() -> void:
	var story := "pesawat_kertas"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("story="):
			story = a.substr(6)
	var s: Script = load("res://scripts/%s.gd" % story)
	var n := Node3D.new()
	n.name = "Story"
	n.set_script(s)
	add_child(n)
