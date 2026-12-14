"""Acquire and validate CC0 4096px diffuse materials with resilient API field handling."""
import json,urllib.request,struct
from pathlib import Path
def size_jpeg(data):
    i=2
    while i<len(data)-10:
        if data[i]!=255:i+=1;continue
        while i<len(data) and data[i]==255:i+=1
        m=data[i];i+=1
        if m in (0xd8,0xd9) or 0xd0<=m<=0xd7:continue
        n=int.from_bytes(data[i:i+2],'big')
        if m in (0xc0,0xc1,0xc2,0xc3,0xc5,0xc6,0xc7,0xc9,0xca,0xcb,0xcd,0xce,0xcf):
            return int.from_bytes(data[i+5:i+7],'big'),int.from_bytes(data[i+3:i+5],'big')
        if n<2:break
        i+=n
    return (0,0)
for slug,name in [('asphalt_02','atlas_asphalt_4k.jpg'),('concrete_wall_001','atlas_concrete_4k.jpg')]:
    urls=[]
    try:
        req=urllib.request.Request('https://api.polyhaven.com/files/'+slug,headers={'User-Agent':'BharatDrive educational simulator'})
        with urllib.request.urlopen(req,timeout=20) as r:meta=json.load(r)
        for k,v in meta.items():
            if k.casefold() in ('diff','diffuse','color','col','albedo','basecolor') and isinstance(v,dict):
                url=v.get('4k',{}).get('jpg',{}).get('url')
                if url:urls.append(url)
    except Exception as e:print('Photo material API:',e)
    for suffix in ['diff','diffuse']:
        urls.append(f'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/4k/{slug}/{slug}_{suffix}_4k.jpg')
    for url in dict.fromkeys(urls):
        try:
            with urllib.request.urlopen(url,timeout=40) as r:data=r.read()
            if not data.startswith(b'\xff\xd8') or size_jpeg(data)!=(4096,4096):raise ValueError('not a 4096x4096 JPEG')
            Path('assets/'+name).write_bytes(data)
            print('VERIFIED CC0 4K MATERIAL',slug,len(data))
            break
        except Exception as e:print('Texture candidate failed:',e)
    else:print('4K texture unavailable, existing 1K fallback:',slug)
