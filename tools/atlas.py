"""Build the offline NCR map from OSM vector data. No Google tiles or fabricated geography."""
import json, math, urllib.request, urllib.parse, time
from pathlib import Path
from road_rules import has_measured_width, road_dimensions, road_direction, vertical_road_tags
from carriageways import trim_inferred_carriageways
P=Path('assets');P.mkdir(exist_ok=True)
ORIGIN=(28.49,77.115)
BBOX="28.435,77.005,28.55,77.23"
PATAUDI_WEST="28.439,76.997,28.450,77.008"
LOCAL=["28.517,77.19,28.541,77.222","28.446,77.009,28.476,77.045"]
def xy(lat,lon):
    return [round((lon-ORIGIN[1])*111320*math.cos(math.radians(ORIGIN[0])),2),round((ORIGIN[0]-lat)*111320,2)]
def in_bounds(lat,lon,box):
    south,west,north,east=box
    return south<=lat<=north and west<=lon<=east

def length_in_bounds(a,b,low,high):
    first,last=0.0,1.0
    for origin,end,minimum,maximum in zip(a,b,low,high):
        delta=end-origin
        if abs(delta)<1e-9:
            if not minimum<=origin<=maximum:return 0.0
            continue
        near,far=sorted(((minimum-origin)/delta,(maximum-origin)/delta))
        first=max(first,near)
        last=min(last,far)
    return max(0.0,last-first)*math.dist(a,b)

def polygon_center(vertices):
    lat,lon=vertices[0]['lat'],vertices[0]['lon']
    local=[(p['lon']-lon,p['lat']-lat) for p in vertices]
    area=sum_x=sum_y=0.0
    for (x,y),(u,v) in zip(local,local[1:]+local[:1]):
        cross=x*v-u*y
        area+=cross
        sum_x+=(x+u)*cross
        sum_y+=(y+v)*cross
    if abs(area)<1e-14:
        return {'lat':sum(p['lat'] for p in vertices)/len(vertices),
                'lon':sum(p['lon'] for p in vertices)/len(vertices)}
    return {'lat':lat+sum_y/(3.0*area),'lon':lon+sum_x/(3.0*area)}

def fetch(query):
    err=None
    for base in ['https://overpass-api.de/api/interpreter','https://overpass.kumi.systems/api/interpreter']:
        try:
            req=urllib.request.Request(base,data=urllib.parse.urlencode({'data':query}).encode(),headers={'User-Agent':'BharatDrive/0.5 public educational driving simulator (github.com/anantgarg18/bharat-drive)'})
            with urllib.request.urlopen(req,timeout=100) as res:
                obj=json.load(res)
            if obj.get('remark') or not obj.get('elements'):raise ValueError(str(obj.get('remark','empty OSM query')))
            return obj
        except Exception as ex:
            err=ex;print('OSM endpoint:',str(ex))
    raise RuntimeError(str(err))
def from_pbf(path):
    import osmium
    south,west,north,east=map(float,BBOX.split(","))
    core=(south,west,north,east)
    expanded=tuple(map(float,PATAUDI_WEST.split(",")))
    def included(lat,lon):return in_bounds(lat,lon,core) or in_bounds(lat,lon,expanded)
    highway=set("motorway trunk primary secondary tertiary motorway_link trunk_link primary_link secondary_link tertiary_link residential unclassified living_street service".split())
    roads=[];extra_roads=[];buildings=[];places=[];land=[];trees=[];rail=[];street_nodes=[]
    def poi(t):return t.get("name") and (t.get("railway") in ("station","halt","subway_entrance") or t.get("place") in ("suburb","neighbourhood","quarter","locality") or t.get("amenity") in ("hospital","school","college","university","fuel","marketplace"))
    class Handler(osmium.SimpleHandler):
        def node(self,n):
            if not n.location.valid():return
            lat,lon=n.location.lat,n.location.lon
            if included(lat,lon) and n.tags.get("natural")=="tree":trees.append([lat,lon])
            if included(lat,lon) and n.tags.get("highway") in ("crossing","traffic_signals"):
                street_nodes.append([lat,lon,n.tags.get("highway"),n.tags.get("crossing",""),n.tags.get("crossing:markings","")])
            if included(lat,lon) and poi(n.tags):
                places.append({"lat":lat,"lon":lon,"tags":dict(n.tags)})
        def way(self,w):
            t=dict(w.tags);isroad=t.get("highway") in highway;isbld=bool(t.get("building"));ispo=bool(poi(t));island=t.get("leisure") in ("park","garden","pitch","recreation_ground") or t.get("natural") in ("wood","water","scrub","grassland") or t.get("landuse") in ("grass","forest","meadow","recreation_ground","cemetery") or t.get("amenity")=="parking"
            israil=t.get("railway") in ("subway","light_rail","rail") and t.get("tunnel") not in ("yes","building_passage") and (t.get("bridge") in ("yes","viaduct") or str(t.get("layer","0")).isdigit() and int(t.get("layer","0"))>0)
            sector_seven=w.id==35344475 and t.get("landuse")=="residential" and t.get("name")=="Sector 7"
            if not (isroad or isbld or ispo or island or israil or sector_seven):return
            pts=[];nid=[]
            for n in w.nodes:
                if n.location.valid():
                    pts.append({"lat":n.location.lat,"lon":n.location.lon});nid.append(n.ref)
            if len(pts)<2:return
            lat=sum(p["lat"] for p in pts)/len(pts);lon=sum(p["lon"] for p in pts)/len(pts)
            if not any(included(p["lat"],p["lon"]) for p in pts):return
            if isroad:
                old=any(in_bounds(p["lat"],p["lon"],core) for p in pts)
                (roads if old else extra_roads).append({"tags":t,"geometry":pts,"nodes":nid})
            if isbld and included(lat,lon):buildings.append({"tags":t,"geometry":pts})
            if ispo:places.append({"tags":t,"center":{"lat":lat,"lon":lon}})
            if sector_seven and len(pts)>=4 and nid[0]==nid[-1]:
                places.append({"tags":{"name":"Sector 7 Centre, Gurugram","place":"neighbourhood"},
                               "center":polygon_center(pts)})
            if island and len(pts)>=4 and nid[0]==nid[-1]:land.append({"tags":t,"geometry":pts})
            if israil:rail.append({"tags":t,"geometry":pts})
    Handler().apply_file(path,locations=True,idx="flex_mem")
    print("PBF source records",len(roads),"+",len(extra_roads),len(buildings),len(places))
    return {"elements":roads+extra_roads},{"elements":buildings},{"elements":places},land,trees,rail,street_nodes

def main():
    major='motorway|trunk|primary|secondary|tertiary|motorway_link|trunk_link|primary_link|secondary_link|tertiary_link'
    local=major+'|residential|unclassified|living_street|service'
    q='[out:json][timeout:80];(way["highway"~"^('+major+')$"]('+BBOX+');'
    for box in LOCAL+[PATAUDI_WEST]:q+='way["highway"~"^('+local+')$"]('+box+');'
    q+=');out geom;'
    import os
    pbf=os.environ.get('ATLAS_PBF','')
    land=[];trees=[];rail=[];street_nodes=[]
    if pbf and Path(pbf).exists():
        roads,buildings_raw,places_raw,land,trees,rail,street_nodes=from_pbf(pbf)
    else:
        roads=fetch(q)
    if not (pbf and Path(pbf).exists()):
        q='[out:json][timeout:80];('
        for box in LOCAL:q+='way["building"]('+box+');'
        q+='nwr["name"]["railway"~"station|halt|subway_entrance"]('+BBOX+');node["name"]["place"~"suburb|neighbourhood|quarter|locality"]('+BBOX+');node["name"]["amenity"~"hospital|school|college|university|fuel|marketplace"]('+BBOX+'););out center;'
        # Separate building outlines so their extents can be derived from real footprints.
        # Reuse road graph if optional POI/building requests fail.
        places_raw={'elements':[]};buildings_raw={'elements':[]}
        try: places_raw=fetch(q)
        except Exception as ex: print('Optional POI query failed:',ex)
        try: buildings_raw=fetch('[out:json][timeout:80];(' + ''.join('way["building"]('+b+');' for b in LOCAL+[PATAUDI_WEST])+');out geom;')
        except Exception as ex: print('Optional footprint query failed:',ex)
    nodes=[];ids={};edges=[];segments=[];places=[];tiles={};names=set()
    core=tuple(map(float,BBOX.split(",")))
    expanded=tuple(map(float,PATAUDI_WEST.split(",")))
    low=xy(expanded[2],expanded[1])
    high=xy(expanded[0],expanded[3])
    expansion_edges={}
    expansion_frontage=[]
    def tile(x,z):
        key=f'{math.floor(x/400)},{math.floor(z/400)}'
        return tiles.setdefault(key,{'r':[],'b':[],'land':[],'trees':[],'rail':[],'street_nodes':[]})
    def add_place(name,p,kind):
        key=(name.casefold(),round(p[0]/100),round(p[1]/100))
        if key not in names:
            names.add(key);places.append([name,*p,kind])
            if kind!='Road':tile(p[0],p[1]).setdefault('pois',[]).append([name,*p,kind])
    def sidewalk_mask(t):
        # Source way orientation: bit 1 left, bit 2 right; -1 unknown.
        side=str(t.get('sidewalk','')).lower()
        known={'no':0,'none':0,'separate':0,'left':1,'right':2,'both':3,'yes':3}
        mask=known.get(side,-1)
        for key,bit in (('sidewalk:left',1),('sidewalk:right',2)):
            val=str(t.get(key,'')).lower()
            if val in ('yes','paved','unpaved','no','separate'):
                if mask<0:mask=3
                if val in ('no','separate'):mask &= ~bit
                else:mask |= bit
        return mask
    for way in roads['elements']:
        t=way.get('tags',{});geom=way.get('geometry',[]);nid=way.get('nodes',[])
        if t.get('access') in ('no','private') or t.get('motor_vehicle') in ('no','private') or len(geom)!=len(nid):continue
        if t.get('highway')=='service' and t.get('service') in ('driveway','parking_aisle'):continue
        if t.get('highway') not in local.split('|'):continue
        ids2=[]
        for n,p in zip(nid,geom):
            if n not in ids:
                ids[n]=len(nodes);nodes.append(xy(p['lat'],p['lon']))
            ids2.append(ids[n])
        typ=t.get('highway','residential')
        is_new=not any(in_bounds(p['lat'],p['lon'],core) for p in geom) and any(in_bounds(p['lat'],p['lon'],expanded) for p in geom)
        direction=road_direction(t)
        width,lanes=road_dimensions(t,direction)
        bridge,tunnel,layer=vertical_road_tags(t)
        for a,b in zip(ids2,ids2[1:]):
            if a==b:continue
            edges.append([a,b,direction])
            x,z=nodes[a];u,v=nodes[b]
            length=math.hypot(u-x,v-z)
            if length<.2:continue
            if is_new:
                inside=length_in_bounds(nodes[a],nodes[b],low,high)
                if inside>0.2:
                    expansion_edges[tuple(sorted((a,b)))]=inside
                    if t.get('name')=='Pataudi Road' and not bridge and not tunnel and layer==0:
                        for endpoint in (a,b):
                            if all(l<=c<=h for l,c,h in zip(low,nodes[endpoint],high)):
                                expansion_frontage.append(endpoint)
            # Split long segments for spatial streaming; graph still uses true OSM node IDs.
            count=max(1,math.ceil(length/60))
            for k in range(count):
                f=k/count;h=(k+1)/count
                p=[x+(u-x)*f,z+(v-z)*f,x+(u-x)*h,z+(v-z)*h,width]
                tile((p[0]+p[2])/2,(p[1]+p[3])/2)['r'].append([round(a,2) for a in p]+[direction,typ,str(t.get('name','')),lanes,str(t.get('surface','')),sidewalk_mask(t),str(t.get('maxspeed','')),bridge,tunnel,layer,has_measured_width(t)])
        if t.get('name') and ids2:add_place(t['name'],nodes[ids2[len(ids2)//2]],'Road')
    for obj in places_raw['elements']:
        t=obj.get('tags',{});p=obj.get('center',obj)
        if t.get('name') and 'lat' in p and 'lon' in p:
            add_place(t['name'],xy(p['lat'],p['lon']),t.get('railway',t.get('place',t.get('amenity','Place'))))
    # Verified example destinations (approximate entrances/neighbourhood centroids, not invented road geometry).
    # Prefer named source features over approximate coordinate aliases.
    metro=[p for p in places if 'malviya nagar metro station gate' in p[0].casefold()]
    colony=[p for p in places if p[0].casefold()=='new colony' and p[3] in ('suburb','neighbourhood','quarter','locality')]
    # Use Gate 1 consistently regardless of the source extract's record order.
    preferred_gate=xy(28.529547,77.204431)
    mp=min(metro,key=lambda p:math.dist(p[1:3],preferred_gate))[1:3] if metro else preferred_gate
    cp=colony[0][1:3] if colony else xy(28.466257,77.014265)
    add_place('Malviya Nagar Metro Station, Delhi',mp,'Metro')
    add_place('New Colony, Gurugram',cp,'Neighbourhood')
    # Cached source centroid, used only when the area outline is unavailable.
    if not any(p[0]=='Sector 7 Centre, Gurugram' for p in places):
        add_place('Sector 7 Centre, Gurugram',xy(28.464152235650797,77.01552040247209),'neighbourhood')
    for area in land:
        ring=[xy(g['lat'],g['lon']) for g in area['geometry'][:-1]]
        if len(ring)<3:continue
        t=area['tags'];kind=2 if t.get('natural')=='water' else (1 if t.get('amenity')=='parking' else 0)
        x=sum(a[0] for a in ring)/len(ring);z=sum(a[1] for a in ring)/len(ring)
        if len(ring)>180:ring=ring[::math.ceil(len(ring)/180)]
        tile(x,z)['land'].append([kind,ring])
    for track in rail:
        coords=[xy(g['lat'],g['lon']) for g in track['geometry']]
        tag=track['tags']
        # Only source-tagged elevated rail. Height is a visual approximation, not surveyed.
        for a,b in zip(coords,coords[1:]):
            length=math.hypot(b[0]-a[0],b[1]-a[1])
            if length<0.5:continue
            count=max(1,math.ceil(length/35))
            for k in range(count):
                f=k/count;g=(k+1)/count
                x,z=a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f
                u,v=a[0]+(b[0]-a[0])*g,a[1]+(b[1]-a[1])*g
                tile((x+u)/2,(z+v)/2)['rail'].append([round(x,2),round(z,2),round(u,2),round(v,2),str(tag.get('railway','rail'))])
    for lat,lon,kind,crossing,markings in street_nodes:
        x,z=xy(lat,lon)
        tile(x,z)["street_nodes"].append([x,z,kind,crossing,markings])
    for lat,lon in trees:
        x,z=xy(lat,lon);tile(x,z)['trees'].append([x,z])
    for way in buildings_raw['elements']:
        p=[xy(g['lat'],g['lon']) for g in way.get('geometry',[])]
        if len(p)<4:continue
        # Use the longest actual footprint edge to orient the building mass.
        pairs=list(zip(p,p[1:]))
        a,b=max(pairs,key=lambda ab:math.hypot(ab[1][0]-ab[0][0],ab[1][1]-ab[0][1]))
        angle=math.atan2(b[1]-a[1],b[0]-a[0]);ca=math.cos(angle);sa=math.sin(angle)
        ux=[a[0]*ca+a[1]*sa for a in p];uz=[-a[0]*sa+a[1]*ca for a in p]
        w=max(ux)-min(ux);d=max(uz)-min(uz)
        if min(w,d)<2 or max(w,d)>250:continue
        u=(min(ux)+max(ux))/2;v=(min(uz)+max(uz))/2
        x=u*ca-v*sa;z=u*sa+v*ca;t=way.get('tags',{})
        # Honor measured height/levels where available; only vary unsurveyed defaults.
        measured=False
        try:
            if t.get('height'):
                h=float(str(t['height']).removesuffix(' m').strip());measured=True
            elif t.get('building:levels'):
                h=float(t['building:levels'])*3.1;measured=True
        except (ValueError,TypeError):measured=False
        if not measured:
            kind=t.get('building','yes')
            variation=abs(int(x*3+z*7))%5
            if kind in ('garage','shed','roof','hut','kiosk'):h=3.2
            elif kind in ('industrial','warehouse','retail','supermarket'):h=4.8+variation*0.55
            elif kind in ('apartments','office','commercial','hotel'):h=(3+variation)*3.1
            elif kind in ('house','residential','detached','terrace'):h=(1+variation%3)*3.1
            else:h=(1+variation%3)*3.1 if w*d<180 else (2+variation%3)*3.1
        # Preserve actual mapped outline in local metre coordinates; retain old mass fallback.
        ring=p[:-1] if p[0]==p[-1] else p
        if len(ring)>96:
            ring=ring[::math.ceil(len(ring)/96)]
        outline=[[round(a-x,2),round(b-z,2)] for a,b in ring]
        tile(x,z)['b'].append([round(x,2),round(z,2),round(w,2),round(d,2),round(max(3,min(100,h)),2),round(-angle,5),outline,str(t.get("building","yes")),str(t.get("building:material","")),measured,str(t.get("name",""))[:90],str(t.get("roof:shape","")),str(t.get("building:colour",t.get("building:color","")))[:24]])
    if len(edges)<1000:raise ValueError('Insufficient real road data')
    # Keep largest undirected component for reliable navigation snaps, while retaining one-way edges.
    parent=list(range(len(nodes)))
    def find(a):
        while parent[a]!=a:
            parent[a]=parent[parent[a]];a=parent[a]
        return a
    for a,b,_ in edges:
        ra,rb=find(a),find(b)
        if ra!=rb:parent[rb]=ra
    from collections import Counter
    roots=[find(i) for i in range(len(nodes))]
    largest=Counter(roots).most_common(1)[0][0]
    routable=[i for i,r in enumerate(roots) if r==largest]
    connected_metres=sum(length for (a,b),length in expansion_edges.items() if roots[a]==largest and roots[b]==largest)
    midpoint=[(a+b)*0.5 for a,b in zip(low,high)]
    connected_frontage=[n for n in expansion_frontage if roots[n]==largest]
    if connected_frontage:
        anchor=min(connected_frontage,key=lambda n:math.dist(nodes[n],midpoint))
        add_place('Pataudi Road West, Gurugram',nodes[anchor],'Expansion')
    # Publish derived database in unencrypted form alongside APK.
    trimmed_carriageways=trim_inferred_carriageways(tiles)
    out={'source':'OpenStreetMap contributors (ODbL 1.0)','timestamp':roads.get('osm3s',{}).get('timestamp_osm_base','unknown'),'origin':ORIGIN,'nodes':nodes,'edges':edges,'routable':routable,'tiles':tiles,'places':places,'stats':{'trimmed_carriageway_strips':trimmed_carriageways,'nodes':len(nodes),'edges':len(edges),'places':len(places),'buildings':sum(len(t['b']) for t in tiles.values()),'land_areas':sum(len(t['land']) for t in tiles.values()),'mapped_trees':sum(len(t['trees']) for t in tiles.values()),'elevated_rail_segments':sum(len(t['rail']) for t in tiles.values()),'street_nodes':sum(len(t['street_nodes']) for t in tiles.values()),'tagged_building_heights':sum(sum(bool(b[9]) for b in t['b']) for t in tiles.values()),'tagged_road_surfaces':sum(sum(bool(r[9]) for r in t['r']) for t in tiles.values()),'tagged_sidewalks':sum(sum(r[10]>=0 for r in t['r']) for t in tiles.values()),'named_buildings':sum(sum(bool(b[10]) for b in t['b']) for t in tiles.values()),'tagged_building_colours':sum(sum(bool(b[12]) for b in t['b']) for t in tiles.values())}}
    out['expansion']={'name':'Pataudi Road West','bounds':[low,high],'connected_metres':round(connected_metres,2)}
    (P/'atlas.json').write_text(json.dumps(out,separators=(',',':')),encoding='utf-8')
    print('ATLAS VERIFIED SOURCE',out['stats'])
if __name__=='__main__':
    try:main()
    except Exception as ex:
        print('ATLAS UNAVAILABLE:',ex)
        (P/'atlas.json').write_text(json.dumps({'error':'Real map data unavailable in this build. No synthetic replacement.'}))
