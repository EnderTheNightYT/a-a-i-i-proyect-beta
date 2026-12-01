"""Prepare an isolated CI checkout for local native packaging. Does not publish."""
from pathlib import Path
import json,os,urllib.request
site=os.environ.get('SITE','').rstrip('/')
if not site.startswith('https://') or 'id-preview--' in site: raise SystemExit('SITE must be the published HTTPS game URL')
# Download ALL project-owned media pointers, not only audio and player art.
for pointer in Path('src/assets').rglob('*.asset.json'):
 data=json.loads(pointer.read_text()); url=data['url']; local=Path('public/native-assets')/data['asset_id']/data['original_filename'];local.parent.mkdir(parents=True,exist_ok=True)
 urllib.request.urlretrieve(url if url.startswith('https://') else site+url,local)
 data['url']='/'+str(local.relative_to('public'));pointer.write_text(json.dumps(data,indent=2))
# Use uploaded art for native application icons; export only in CI.
from PIL import Image
icon=Image.open('public/native-assets/'+json.loads(Path('src/assets/palimpsest/book-world.png.asset.json').read_text())['asset_id']+'/book-world.png').convert('RGBA')
for size,name in [(32,'32x32.png'),(128,'128x128.png'),(256,'128x128@2x.png')]:
 p=Path('src-tauri/icons')/name;p.parent.mkdir(parents=True,exist_ok=True);icon.resize((size,size)).save(p)
icon.resize((256,256)).save('src-tauri/icons/icon.ico')
p=Path('vite.config.ts');s=p.read_text();s=s.replace('tanstackStart: {','tanstackStart: {\n    spa: { enabled: true, prerender: { outputPath: "/index.html" } },',1);p.write_text(s)
# Native offline play is packaged; network functionality remains a cutover check.
Path('capacitor.config.json').write_text(json.dumps({'appId':'com.arsanima.ilinconnu','appName':'Ars Anima','webDir':'www','server':{'androidScheme':'https'}}))
print('Prepared local media and SPA build; online native auth still requires device verification')
