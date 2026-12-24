extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const World=preload("res://scripts/atlas_world.gd")
const SITES:=["-6,-3","-7,-2","-26,4","-27,6","-25,6","21,-12","21,-11","25,-9"]

func _initialize() -> void:
	var world:=World.new()
	# Benchmark placement without loading render geometry.
	world.balcony_parts=[BoxMesh.new()]
	world.cage_parts=[BoxMesh.new()]
	world.service_parts=[BoxMesh.new()]
	var atlas:=Atlas.new()
	if not atlas.load_map():
		world.free()
		push_error("The benchmark requires the validated NCR atlas")
		quit(1)
		return
	var indexed:=world.has_method("index_frontage_roads")
	var times:=PackedInt64Array()
	var result_hash:=0
	var buildings:=0
	var streetfronts:=0
	var modules:=0
	for run in range(8):
		var begin:=Time.get_ticks_usec()
		var outcomes: Array=[]
		buildings=0
		streetfronts=0
		modules=0
		for key in SITES:
			var chunk: Dictionary=atlas.tiles.get(key,{})
			var roads: Variant=chunk.get("r",[])
			if indexed:roads=world.call("index_frontage_roads",roads)
			var balconies: Array[Transform3D]=[]
			var cages: Array[Transform3D]=[]
			var services: Array[Transform3D]=[]
			for b in chunk.get("b",[]):
				var at:=Vector3(b[0],0,b[1])
				var size:=Vector3(b[2],b[4],b[3])
				var frontage: Dictionary=world.call("streetfront_transform",b,at,roads)
				if not frontage.is_empty():
					outcomes.append(frontage["transform"])
					streetfronts+=1
				modules+=world.call("attach_facade_modules",b,at,size,roads,balconies,cages,services)
				buildings+=1
			outcomes.append_array(balconies)
			outcomes.append_array(cages)
			outcomes.append_array(services)
		var elapsed:=Time.get_ticks_usec()-begin
		result_hash=hash(outcomes)
		if run>0:times.append(elapsed)
	times.sort()
	print("FRONTAGE indexed ",indexed," buildings ",buildings," frontages ",streetfronts," detail modules ",modules," hash ",result_hash," median_ms ",float(times[times.size()/2])/1000.0)
	world.free()
	quit()
