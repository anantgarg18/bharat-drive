"""Resolve inferred width conflicts between mapped opposing carriageways."""
from collections import defaultdict
from math import ceil, floor, hypot


def carriageway_clearance(a, b):
    """Return conservative centreline spacing for overlapping opposing strips."""
    ax, ay, bx, by = a[:4]
    cx, cy, dx, dy = b[:4]
    length, other = hypot(bx-ax, by-ay), hypot(dx-cx, dy-cy)
    if min(length, other)<4:
        return None
    ux, uy = (bx-ax)/length, (by-ay)/length
    vx, vy = (dx-cx)/other, (dy-cy)/other
    if (ux*vx+uy*vy)*a[5]*b[5] > -0.985:
        return None
    first = (cx-ax)*ux+(cy-ay)*uy
    last = (dx-ax)*ux+(dy-ay)*uy
    low = max(0.0,min(first,last))
    high = min(length,max(first,last))
    if high-low<min(8.0,min(length,other)*0.45):
        return None
    side0 = ux*(cy-ay)-uy*(cx-ax)
    side1 = ux*(dy-ay)-uy*(dx-ax)
    if side0*side1 <= 0:
        return None
    l0 = side0+(side1-side0)*(low-first)/(last-first)
    l1 = side0+(side1-side0)*(high-first)/(last-first)
    return min(abs(l0),abs(l1))


def reviewed_divided_corridor(road):
    """Identify local opposing-road pairs confirmed in rendered reviews."""
    x = (road[0] + road[2]) * 0.5
    z = (road[1] + road[3]) * 0.5
    if road[14] != 0:
        return None
    if (road[7] in ("Pataudi Road", "Gurgaon Rewari Narnaul Singhana Road")
            and road[6] == "primary" and -10300.0 <= x <= -9850.0 and 3900.0 <= z <= 4180.0):
        return "Pataudi Road"
    if (not road[7] and road[6] == "trunk" and road[8] == 2
            and -11070.0 <= x <= -10835.0 and 5410.0 <= z <= 5630.0):
        return "Reviewed western trunk"
    return None



def trim_inferred_carriageways(tiles):
    records = []
    bins = defaultdict(list)
    widths = []
    cuts = []
    for tile in tiles.values():
        for road in tile["r"]:
            if road[5]==0 or road[15]:
                continue
            reviewed = reviewed_divided_corridor(road)
            if reviewed:
                identity = (reviewed, "reviewed opposing approaches")
            elif road[7]:
                identity = (road[7],)
            elif road[6] in ("primary", "trunk", "motorway") and road[9] and road[11]:
                identity = ("", road[6], road[9], road[11])
            else:
                continue
            a, b, c, d = road[:4]
            cells = [(identity,road[14],x,z)
                     for x in range(floor((min(a,c)-13)/64),floor((max(a,c)+13)/64)+1)
                     for z in range(floor((min(b,d)-13)/64),floor((max(b,d)+13)/64)+1)]
            width = road[4]
            for index in {j for cell in cells for j in bins[cell]}:
                other = records[index]
                gap = carriageway_clearance(road,other)
                if gap is None or gap>=0.5*(road[4]+other[4]):
                    continue
                desired = round(gap-0.15,2)
                # Keep space for the tagged lanes. Flag tighter pairs in the
                # surface audit instead of squeezing them into unusable roads.
                minimum = max(3.0,2.45*max(road[8],other[8]))
                if reviewed and desired>=2.8 and min(road[4], other[4])*0.5+desired*0.5>=minimum:
                    cuts.append((len(records), index, desired*0.5))
                    continue
                if desired<minimum:
                    # Retain the outside half of each road and keep the
                    # mapped centreline inside both remaining paved strips.
                    if (desired>=2.8 and identity[0] and road[14]==0
                            and road[6]==other[6] and road[6] in ("primary","secondary")
                            and not any(tag in identity[0].lower() for tag in ("flyover","underpass"))):
                        cuts.append((len(records),index,desired*0.5))
                    continue
                width=min(width,desired)
                widths[index]=min(widths[index],desired)
            for cell in cells:
                bins[cell].append(len(records))
            records.append(road)
            widths.append(width)
    changed=0
    for road,width in zip(records,widths):
        if width<road[4]:
            road[4]=width
            changed+=1
    reductions = defaultdict(lambda: [0.0,0.0])
    for a,b,inside in cuts:
        for current,other in ((a,b),(b,a)):
            road,opposing = records[current],records[other]
            ax,ay,bx,by = road[:4]
            cx,cy,dx,dy = opposing[:4]
            cross = (bx-ax)*(cy+dy-2*ay)-(by-ay)*(cx+dx-2*ax)
            side = 1 if cross>0 else 0
            reductions[current][side] = max(reductions[current][side],road[4]*0.5-inside)
    for index,edges in reductions.items():
        road = records[index]
        edges = [round(edge, 2) for edge in edges]
        shortfall = round(max(3.0, 2.45*road[8]) - (road[4]-sum(edges)), 4)
        if shortfall > 0.0:
            # Preserve the lane floor by moving a single exterior edge by
            # at most 12 cm. Larger corrections require a surveyed approach.
            if shortfall > 0.12 or sum(edge > 0.0 for edge in edges) != 1:
                continue
            edges[0 if edges[0]==0.0 else 1] = -ceil(shortfall*100-1e-6)/100
        if any(edge>0.0 for edge in edges):
            road.extend(edges)
            changed+=1
    return changed
