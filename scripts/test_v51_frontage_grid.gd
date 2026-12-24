extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const World=preload("res://scripts/atlas_world.gd")

func _initialize() -> void:
	var atlas:=Atlas.new()
	var world:=World.new()
	if not atlas.load_map():
		world.free()
		push_error("Frontage placement requires the pinned atlas")
		quit(1)
		return
	world.balcony_parts=[BoxMesh.new()]
	world.cage_parts=[BoxMesh.new()]
	world.service_parts=[BoxMesh.new()]
	var checked:=0
	var matched:=true
	for key in ["-6,-3","-7,-2","-26,4","-27,6","-25,6","21,-12","21,-11"]:
		var data: Dictionary=atlas.tiles[key]
		var index:=world.index_frontage_roads(data["r"])
		for footprint in data["b"]:
			var exhaustive:=exhaustive_cells(world,footprint,data["r"])
			var origin:=Vector3(footprint[0],0,footprint[1])
			matched=matched and world.streetfront_transform(footprint,origin,index)==world.streetfront_transform(footprint,origin,exhaustive)
			matched=matched and modules(world,footprint,origin,index)==modules(world,footprint,origin,exhaustive)
			checked+=1
			if not matched:break
		if not matched:break
	world.free()
	if not matched or checked<700:push_error("Indexed facade placement diverged from exhaustive road order")
	else:print("PASS: identical storefront and facade modules at ",checked," mapped buildings")
	quit(0 if matched and checked>=700 else 1)

func exhaustive_cells(world: Node,building: Array,roads: Array) -> Dictionary:
	var cells: Dictionary={}
	var origin:=Vector2(building[0],building[1])
	var ring: Array=building[6]
	for i in range(ring.size()):
		var a:=Vector2(ring[i][0],ring[i][1])
		var b:=Vector2(ring[(i+1)%ring.size()][0],ring[(i+1)%ring.size()][1])
		cells[world.frontage_cell(origin+(a+b)*0.5)]=roads
	return cells

func modules(world: Node,building: Array,origin: Vector3,roads: Dictionary) -> Array:
	var balconies: Array[Transform3D]=[]
	var cages: Array[Transform3D]=[]
	var services: Array[Transform3D]=[]
	var size:=Vector3(building[2],building[4],building[3])
	world.attach_facade_modules(building,origin,size,roads,balconies,cages,services)
	return [balconies,cages,services]
