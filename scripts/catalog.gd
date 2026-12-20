extends RefCounted
const NAMES: Array[String] = ["Apex GT","City Compact","Executive Sedan","Terrain SUV","Metro Bus","Cargo Truck","City Auto","Ridge Pickup","Urban Van","Roadster 650","Metro Mini","Urban Swiftback","City Cross","Electric Vista","Urban MPV","Trail 4x4","Grand Touring","Silverline Luxury","Royal Executive","Vortex Supercar","Vector Track","Aero Coupe","Crown SUV","Electric Grand"]
const TOPS: Array[float] = [300.0,165.0,240.0,205.0,105.0,120.0,85.0,185.0,145.0,225.0,145.0,180.0,185.0,210.0,170.0,175.0,275.0,250.0,230.0,300.0,300.0,285.0,250.0,255.0]
const SIZES: Array[Vector3] = [Vector3(2.05,1.26,4.70),Vector3(1.75,1.55,3.6),Vector3(1.92,1.6,4.8),Vector3(2.1,1.95,4.8),Vector3(2.5,3.25,9.0),Vector3(2.5,3.3,7.8),Vector3(1.45,1.85,2.8),Vector3(2.05,1.9,5.25),Vector3(1.95,2.35,5.0),Vector3(0.82,1.3,2.18),Vector3(1.66,1.50,3.45),Vector3(1.79,1.50,3.86),Vector3(1.86,1.72,4.12),Vector3(1.88,1.62,4.38),Vector3(1.83,1.91,4.65),Vector3(2.10,1.79,4.60),Vector3(1.99,1.38,4.72),Vector3(2.02,1.51,5.25),Vector3(2.03,1.63,5.66),Vector3(2.05,1.15,4.66),Vector3(2.10,1.24,4.78),Vector3(1.93,1.21,4.40),Vector3(2.14,1.99,5.11),Vector3(2.00,1.49,4.98)]
const PAINTS: Array[Color] = [Color("285a9a"),Color("d9dedb"),Color("9d2637"),Color("242d33"),Color("d0a355"),Color("39776b"),Color("a96d37"),Color("756aa1"),Color("468fbb"),Color("b5b8bd"),Color("e36c39"),Color("564739")]
const COSTS: Array[int] = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
static func name_for(index: int) -> String:
	return NAMES[clampi(index,0,NAMES.size()-1)]


# Pull multiplier, service-brake multiplier, steering response, steering lock (radians).
static func handling(index: int) -> Vector4:
	match index:
		4, 5: return Vector4(0.62,0.65,0.67,0.49) # Bus and heavy freight
		7, 8, 14: return Vector4(0.79,0.81,0.81,0.50) # Pickup, van and MPV
		3, 15, 22: return Vector4(0.91,0.91,0.86,0.52) # Full-size utility
		1, 6, 10, 11: return Vector4(0.96,0.92,1.13,0.56) # Compact city fleet
		_: return Vector4(1.0,1.0,1.0,0.52)
