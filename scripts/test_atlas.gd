extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
func _initialize() -> void:
	var atlas := Atlas.new()
	if not atlas.load_map():
		push_error("Required offline atlas data unavailable")
		quit(1)
		return
	var a := atlas.search("Malviya Nagar Metro Station")
	var b := atlas.search("New Colony Gurugram")
	if a.is_empty() or b.is_empty():
		push_error("Missing expected destinations")
		quit(1)
		return
	var start := Vector2(float(a[0][1]),float(a[0][2]))
	var finish := Vector2(float(b[0][1]),float(b[0][2]))
	var path := atlas.route(start,finish)
	if path.size()<2:
		push_error("No connected example route")
		quit(1)
		return
	print("PASS: real OSM place search and road route, path nodes ",path.size())
	quit(0)
