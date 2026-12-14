extends RefCounted
const NAMES: Array[String] = ["Apex GT","City Compact","Executive Sedan","Terrain SUV","Metro Bus","Cargo Truck","City Auto","Ridge Pickup","Urban Van","Roadster 650"]
const TOPS: Array[float] = [300.0,165.0,240.0,205.0,105.0,120.0,85.0,185.0,145.0,225.0]
const SIZES: Array[Vector3] = [Vector3(2.0,1.55,4.5),Vector3(1.75,1.55,3.6),Vector3(1.92,1.6,4.8),Vector3(2.1,1.95,4.8),Vector3(2.5,3.25,9.0),Vector3(2.5,3.3,7.8),Vector3(1.45,1.85,2.8),Vector3(2.05,1.9,5.25),Vector3(1.95,2.35,5.0),Vector3(0.82,1.3,2.18)]
const PAINTS: Array[Color] = [Color("285a9a"),Color("d9dedb"),Color("9d2637"),Color("242d33"),Color("d0a355"),Color("39776b"),Color("a96d37"),Color("756aa1"),Color("468fbb"),Color("b5b8bd"),Color("e36c39"),Color("564739")]
const COSTS: Array[int] = [0,0,0,0,0,0,0,0,0,0]
static func name_for(index: int) -> String:
	return NAMES[clampi(index,0,NAMES.size()-1)]
