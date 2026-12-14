"""Download optional CC0 4K photo materials; unavailable assets fall back to generated 1K."""
import json,urllib.request
from pathlib import Path
for slug,name in [('asphalt_02','atlas_asphalt_4k.jpg'),('concrete_wall_001','atlas_concrete_4k.jpg')]:
    try:
        req=urllib.request.Request('https://api.polyhaven.com/files/'+slug,headers={'User-Agent':'BharatDrive educational simulator'})
        with urllib.request.urlopen(req,timeout=25) as r: meta=json.load(r)
        url=meta['diff']['4k']['jpg']['url']
        with urllib.request.urlopen(url,timeout=45) as r: data=r.read()
        if not data.startswith(b'\xff\xd8'):raise ValueError('not JPEG')
        Path('assets/'+name).write_bytes(data)
        print('CC0 4K photo material',slug,len(data))
    except Exception as e:print('Optional photo material unavailable:',slug,e)
