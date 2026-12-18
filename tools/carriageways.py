"""Resolve inferred width conflicts between mapped opposing carriageways."""
from collections import defaultdict
from math import floor, hypot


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


def trim_inferred_carriageways(tiles):
    records = []
    bins = defaultdict(list)
    widths = []
    for tile in tiles.values():
        for road in tile["r"]:
            if road[5]==0 or road[15]:
                continue
            if road[7]:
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
                if desired<max(3.0,2.45*max(road[8],other[8])):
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
    return changed
