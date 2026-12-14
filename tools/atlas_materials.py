"""Optional CC0 photo-textured 4K road diffuse; no proprietary imagery."""
import json,urllib.request
from pathlib import Path
try:
    req=urllib.request.Request('https://api.polyhaven.com/files/asphalt_02',headers={'User-Agent':'BharatDrive educational simulator'})
    with urllib.request.urlopen(req,timeout=30) as r: meta=json.load(r)
    url=meta['diff']['4k']['jpg']['url']
    with urllib.request.urlopen(url,timeout=45) as r: data=r.read()
    if not data.startswith(b'\xff\xd8'):raise ValueError('not JPEG')
    Path('assets/atlas_asphalt_4k.jpg').write_bytes(data)
    print('CC0 4K asphalt downloaded',len(data))
except Exception as e:print('Optional photo texture unavailable; using existing 1K material:',e)
