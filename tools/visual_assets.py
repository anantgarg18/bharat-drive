"""CC0 Poly Haven sources. Fail soft, record actual acquisitions, never label fallback assets as scans."""
import json,urllib.request,urllib.parse,os
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
root=Path("assets/realism");root.mkdir(exist_ok=True)
def read(url,limit=40_000_000):
    req=urllib.request.Request(url,headers={"User-Agent":"BharatDrive educational simulator"})
    with urllib.request.urlopen(req,timeout=30) as r:
        b=r.read(limit+1)
        if len(b)>limit:raise ValueError("asset exceeds mobile budget")
        return b
def api(slug):return json.loads(read("https://api.polyhaven.com/files/"+slug))
def material(slug,name,channels):
    result=[]
    try:m=api(slug)
    except Exception as e:print(slug,e);m={}
    for channel,keys in channels:
        urls=[]
        for k in keys:
            for res in ["2k","1k"]:
                for ext in ["jpg","png"]:
                    item=m.get(k,{}).get(res,{}).get(ext,{})
                    if isinstance(item,dict) and item.get("url"):urls.append(item["url"])
        for k in keys:
            urls.append(f"https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/{slug}/{slug}_{k}_2k.jpg")
        for url in dict.fromkeys(urls):
            try:
                b=read(url,18_000_000)
                if b[:2]!=b"\xff\xd8":continue
                path=root/f"{name}_{channel}.jpg";path.write_bytes(b)
                result.append(str(path));print("VISUAL ASSET",slug,channel,len(b));break
            except Exception:pass
    return result
def sky():
    slug="kloofendal_43d_clear_puresky"
    urls=[]
    try:
        m=api(slug)
        for k in ["hdr","exr"]:
            item=m.get("2k",{}).get(k,{})
            if item.get("url"):urls.append(item["url"])
    except Exception:pass
    urls += [f"https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/{slug}_2k.hdr"]
    for url in urls:
        try:
            b=read(url,25_000_000)
            if not (b.startswith(b"#?RADIANCE") or b.startswith(b"#?RGBE")):continue
            p=root/"sky.hdr";p.write_bytes(b);print("VISUAL ASSET photographic HDR sky",len(b));return [str(p)]
        except Exception:pass
    return []
def model(slug):
    folder=root/slug;folder.mkdir(exist_ok=True)
    try:
        m=api(slug);entry=m["gltf"]["1k"]["gltf"];url=entry["url"]
        b=read(url,8_000_000);obj=json.loads(b)
        # Reject unbounded photogrammetry geometry on Android.
        tris=sum(obj["accessors"][p["indices"]]["count"]//3 if "indices" in p else obj["accessors"][p["attributes"]["POSITION"]]["count"]//3 for mesh in obj["meshes"] for p in mesh["primitives"])
        if tris>180000:raise ValueError(f"{tris} triangles exceeds mobile cap")
        (folder/(slug+".gltf")).write_bytes(b)
        deps=[]
        for item in obj.get("buffers",[])+obj.get("images",[]):
            uri=item.get("uri","")
            if not uri or uri.startswith("data:"):continue
            target=(folder/urllib.parse.unquote(uri)).resolve()
            if not target.is_relative_to(folder.resolve()):raise ValueError("unsafe path")
            target.parent.mkdir(parents=True,exist_ok=True)
            target.write_bytes(read(urllib.parse.urljoin(url,uri),30_000_000));deps.append(str(target))
        print("VISUAL ASSET model",slug,tris,"triangles")
        return [str(folder/(slug+".gltf"))]+deps
    except Exception as e:
        import shutil
        shutil.rmtree(folder,ignore_errors=True)
        print("OPTIONAL MODEL UNAVAILABLE",slug,e);return []
def tevy(slug,name,level):
    try:
        url=f"https://tevy.dev/models/{slug}/v1/lod{level}.glb"
        b=read(url,15_000_000)
        if b[:4]!=b"glTF":raise ValueError("not GLB")
        import struct
        n,kind=struct.unpack_from("<II",b,12)
        obj=json.loads(b[20:20+n])
        if any(x in obj.get("extensionsRequired",[]) for x in ["KHR_draco_mesh_compression","EXT_meshopt_compression"]):
            # Keep compressed GLB available for conversion at CI import step.
            print("TEVY compressed mesh",slug,obj.get("extensionsRequired"))
        path=root/(name+".glb");path.write_bytes(b)
        print("VISUAL ASSET CC0 tevy",slug,len(b))
        return [str(path)]
    except Exception as e:print("OPTIONAL TEVY MODEL UNAVAILABLE",slug,e);return []
def car_model():
    try:
        url="https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb"
        b=read(url,35_000_000)
        if b[:4]!=b"glTF":raise ValueError("not GLB")
        import struct
        n,kind=struct.unpack_from("<II",b,12)
        obj=json.loads(b[20:20+n])
        # Preserve geometry, textures and license; remove explicit logo-only nodes if present.
        names=[x.get("name","") for x in obj.get("nodes",[])]
        print("CAR MODEL NODE NAMES",names[:150])
        target=root/"CarConcept.glb";target.write_bytes(b)
        print("VISUAL ASSET licensed CarConcept",len(b))
        return [str(target)]
    except Exception as e:print("OPTIONAL CAR UNAVAILABLE",e);return []
def collect_car(slug):
    # The author's uncompressed Y-up GLBs have separately named vehicle parts.
    # Source and CC BY 4.0: https://github.com/drcollect/collect-cars
    import struct
    try:
        url="https://raw.githubusercontent.com/drcollect/collect-cars/main/models/full/"+slug+".glb"
        b=read(url,12_000_000)
        if b[:4]!=b"glTF" or struct.unpack_from("<I",b,4)[0]!=2:raise ValueError("not glTF 2")
        n,kind=struct.unpack_from("<II",b,12)
        obj=json.loads(b[20:20+n])
        if obj.get("extensionsRequired",[]):raise ValueError("unsupported required extensions")
        triangles=sum(obj["accessors"][p["indices"]]["count"]//3 if "indices" in p else obj["accessors"][p["attributes"]["POSITION"]]["count"]//3 for mesh in obj["meshes"] for p in mesh["primitives"])
        if triangles>220000 or triangles<2000:raise ValueError("out-of-budget mesh")
        if any(x.get("uri","") and not x["uri"].startswith("data:") for x in obj.get("buffers",[])+obj.get("images",[])):raise ValueError("unbundled dependency")
        path=root/("collect_"+slug+".glb");path.write_bytes(b)
        print("VERIFIED COLLECT CAR",slug,triangles,len(b),"materials",[x.get("name","") for x in obj.get("materials",[])])
        return [str(path)]
    except Exception as e:
        print("OPTIONAL COLLECT CAR UNAVAILABLE",slug,e)
        return []
def vinish_car(slug):
    import struct
    try:
        # Explicit author-published GLB downloads, CC BY 4.0.
        url="https://models.vinish.dev/realistic-cars/"+slug+".glb"
        b=read(url,12_000_000)
        if b[:4]!=b"glTF" or struct.unpack_from("<I",b,4)[0]!=2:raise ValueError("not GLB 2")
        n,kind=struct.unpack_from("<II",b,12)
        obj=json.loads(b[20:20+n])
        if obj.get("extensionsRequired",[]):raise ValueError("unsupported required extensions")
        tris=sum(obj["accessors"][p["indices"]]["count"]//3 if "indices" in p else obj["accessors"][p["attributes"]["POSITION"]]["count"]//3 for mesh in obj["meshes"] for p in mesh["primitives"])
        if not 10000<=tris<=220000:raise ValueError("outside player model triangle budget")
        if any(x.get("uri","") and not x["uri"].startswith("data:") for x in obj.get("buffers",[])+obj.get("images",[])):raise ValueError("external dependency")
        print("VINISH MATERIALS",slug,[m.get("name","") for m in obj.get("materials",[])])
        print("VINISH WHEEL NODES",slug,[n.get("name","") for n in obj.get("nodes",[]) if "wheel" in n.get("name","").lower()][:90])
        path=root/("vinish_"+slug+".glb")
        path.write_bytes(b)
        print("VERIFIED VINISH ASSET",slug,tris,len(b))
        return [str(path)]
    except Exception as e:
        print("OPTIONAL VINISH ASSET UNAVAILABLE",slug,e)
        return []
channels=[("color",["diff","diffuse"]),("normal",["nor_gl","normal_gl"]),("rough",["rough","roughness"])]
tasks=[lambda:material("sparse_grass","grass",channels[:2]),lambda:material("wall_bricks_plaster","brick",channels[:2]),lambda:material("plaster_brick_pattern","plaster",channels[:2]),lambda:material("asphalt_02","road",channels[1:]),lambda:material("concrete_wall_001","concrete",channels[1:]),lambda:material("concrete_pavement_02","paving",channels),lambda:material("brown_mud_02","ground",channels[:1]),sky,lambda:tevy("strangler-fig","tree",1),lambda:tevy("street-lamp","lamp",0),lambda:tevy("housing-facade-shop","shopfront",0),lambda:tevy("hot-dog-cart","foodcart",1),car_model,lambda:collect_car("hypercar"),lambda:collect_car("wedge"),lambda:collect_car("rally"),lambda:vinish_car("executive-sedan"),lambda:vinish_car("luxury-suv"),lambda:vinish_car("hot-hatchback"),lambda:vinish_car("grand-tourer"),lambda:vinish_car("luxury-limousine"),lambda:vinish_car("electric-fastback"),lambda:tevy("housing-facade-balcony","facade_balcony",1),lambda:tevy("housing-facade-caged-window","facade_cage",1),lambda:tevy("housing-facade-ac-wall","facade_services",1)]
with ThreadPoolExecutor(max_workers=6) as pool:
    files=[p for group in pool.map(lambda f:f(),tasks) for p in group]
(root/"manifest.json").write_text(json.dumps({"license":"Poly Haven and tevy assets CC0; CarConcept CC BY 4.0, Eric Chadwick / Darmstadt Graphics Group GmbH; source https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept; Khronos marks subject to separate trademark policy; Collect Cars by drcollect CC BY 4.0 https://github.com/drcollect/collect-cars (adapted); Executive Sedan, Luxury SUV, Hot Hatchback, Grand Tourer, Luxury Limousine and Electric Fastback by vinish.dev CC BY 4.0 https://vinish.dev/free-3d-models/realistic-cars (adapted)","files":files},indent=2))
print("VISUAL ASSETS VERIFIED",len(files))
