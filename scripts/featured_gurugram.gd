extends RefCounted
# OSM atlas coordinates. Sector 7 uses the mapped Sector 7 Extension Road approach.
const PLACES := [
	["DLF Cyber City",-2270.06,-813.73,"Business district","Glass offices, landscaped approaches and elevated Rapid Metro.","cyber-city",850.0],
	["Sector 4, Gurugram",-10238.53,1669.10,"Residential","Independent houses, gated frontages and local greens.","sector-4",570.0],
	["Sector 7, Gurugram",-10503.03,2778.81,"Mixed-use","Residential lanes and local shops near Sector 7 Extension Road.","sector-7",440.0],
	["New Colony, Gurugram",-9855.79,2643.05,"Old neighbourhood","Dense mixed-use blocks and traditional market frontage.","new-colony",440.0],
]

static func area(point: Vector2) -> int:
	var around_cyber:=point.x>=-3121.0 and point.x<=-1419.0 and point.y>=-1665.0 and point.y<=38.0
	var around_colonies:=point.x>=-11000.0 and point.x<=-9400.0 and point.y>=1095.0 and point.y<=3220.0
	if not around_cyber and not around_colonies:return -1
	var best:=-1
	var distance:=1.0
	for i in range(PLACES.size()):
		var p: Array=PLACES[i]
		var normalized:=point.distance_squared_to(Vector2(p[1],p[2]))/(float(p[6])*float(p[6]))
		if normalized<distance:
			best=i
			distance=normalized
	return best
