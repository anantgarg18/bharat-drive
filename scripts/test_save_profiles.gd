extends SceneTree
const Storage = preload("res://scripts/profile_storage.gd")
const Career = preload("res://scripts/career.gd")
func _initialize() -> void:
	# tools/validate.py supplies a separate user directory for each test.
	var career = Career.new()
	career.cash = 7319
	career.vehicle = 4
	career.quality = 2
	career.start(7)
	career.save()
	var sandbox = Career.new()
	sandbox.sandbox = true
	sandbox.cash = 120
	sandbox.vehicle = 11
	sandbox.quality = 0
	sandbox.engine_volume = 0
	sandbox.save()
	var loaded_sandbox = Career.new()
	loaded_sandbox.sandbox = true
	loaded_sandbox.restore()
	if loaded_sandbox.cash != 120 or loaded_sandbox.vehicle != 11 or loaded_sandbox.quality != 0 or loaded_sandbox.engine_volume != 0 or loaded_sandbox.mission != -1:
		push_error("Sandbox restore read the wrong profile")
		quit(1)
		return
	var loaded_career = Career.new()
	loaded_career.restore()
	if loaded_career.cash != 7319 or loaded_career.vehicle != 4 or loaded_career.quality != 2 or loaded_career.mission != 7:
		push_error("Career restore was contaminated by sandbox")
		quit(1)
		return
	var path := "user://atomic-save-fixture.json"
	if Storage.replace_text(path,"old")!=OK or DirAccess.make_dir_absolute(path+".pending")!=OK:
		push_error("Could not set up interrupted-save fixture")
		quit(1)
		return
	if Storage.replace_text(path,"new")==OK or FileAccess.get_file_as_string(path)!="old":
		push_error("A staging failure damaged the previous save")
		quit(1)
		return
	DirAccess.remove_absolute(path+".pending")
	if Storage.replace_text(path,"new")!=OK or FileAccess.get_file_as_string(path)!="new" or FileAccess.file_exists(path+".pending"):
		push_error("A successful save did not replace and clean up its staging file")
		quit(1)
		return
	print("PASS: career and sandbox persist and restore independently")
	quit(0)
