extends SceneTree
# Run headless in each checkout and compare result hashes before timings.
const Traffic=preload("res://scripts/atlas_traffic.gd")
const Catalog=preload("res://scripts/catalog.gd")
func _initialize() -> void:
	var traffic:=Traffic.new()
	var r:=RandomNumberGenerator.new()
	r.seed=14923
	var fixtures: Array[Array]=[]
	for i in range(100000):
		fixtures.append([r.randf_range(-PI,PI),r.randf_range(-PI,PI),
			Vector3(r.randf_range(-5.0,5.0),r.randf_range(-2.0,2.0),r.randf_range(-5.0,5.0)),
			Catalog.SIZES[r.randi_range(0,23)],Catalog.SIZES[r.randi_range(0,23)]])
	var results:=PackedByteArray()
	var start:=Time.get_ticks_usec()
	for f in fixtures:results.append(int(traffic.rectangles_overlap(Vector3.ZERO,f[0],f[3],f[2],f[1],f[4])))
	print("Collision check microseconds: ",Time.get_ticks_usec()-start,", result hash: ",hash(results))
	traffic.free()
	quit()
