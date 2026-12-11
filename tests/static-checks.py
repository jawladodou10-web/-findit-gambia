from html.parser import HTMLParser
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parents[1]
class CheckHTML(HTMLParser):
    def __init__(self): super().__init__(); self.ids=set(); self.refs=[]
    def handle_starttag(self,tag,attrs):
        d=dict(attrs)
        if 'id' in d:self.ids.add(d['id'])
        for key in ('src','href'):
            val=d.get(key,'')
            if val and not val.startswith(('http://','https://','#','mailto:','data:')): self.refs.append(val.split('#')[0])
p=CheckHTML(); p.feed((root/'index.html').read_text()); p.close()
missing=[]
for ref in p.refs:
    if ref and not (root/ref).exists(): missing.append(ref)
if missing: raise SystemExit('Missing HTML assets: '+', '.join(sorted(set(missing))))
css=(root/'styles.css').read_text()
if css.count('{')!=css.count('}'): raise SystemExit('CSS brace mismatch')
js=(root/'js/app.js').read_text()
if "from './config.js'" not in js: raise SystemExit('Expected config module import missing')
sql=(root/'supabase/migrations/202612110001_existing_schema_completion.sql').read_text()
if re.search(r'\bDROP\s+(TABLE|POLICY|TRIGGER|FUNCTION)\b',sql,re.I): raise SystemExit('Destructive DROP statement found')
if 'marketplace_products' in sql or 'marketplace_orders' in sql: raise SystemExit('Parallel core marketplace tables detected')
if sql.count('$$')%2: raise SystemExit('Unbalanced SQL dollar-quoted blocks')
for folder in ('admin-operations','ad-event','product-image-url','payment-webhook'):
    if not (root/'supabase'/'functions'/folder/'index.ts').exists(): raise SystemExit('Missing Edge Function '+folder)

if 'SITE_URL' not in js.splitlines()[0]: raise SystemExit('SITE_URL must be imported because registration uses it')
if 'findit_get_public_payment_instructions' not in js[js.find('async function renderSupplier'):js.find('async function renderSupplier')+2500]: raise SystemExit('Supplier workspace payment instructions query missing')
html=(root/'index.html').read_text()
if 'assets/findit-gambia-logo.jpg' not in html: raise SystemExit('Brand logo is not connected in the header')
if 'https://jawladodou10-web.github.io/-findit-gambia/' not in html: raise SystemExit('Canonical URL does not match configured live site')

print('Static checks passed: HTML local assets, CSS braces, config import, migration additive scan, SQL dollar quoting, Edge Function files.')

# Category photography regression checks
app = (root / 'js' / 'app.js').read_text()
if 'categoryPhoto' not in app or 'category-media' not in app: raise SystemExit('Photographic category renderer missing')
for image in ['agriculture','automotive','beauty-personal-care','building-materials','electronics','fashion-clothing','food-beverages','health-medical-supplies','home-and-furniture','industrial-equipment','office-equipment','phones-and-accessories','services','sports-and-recreation']:
    if not (root / 'assets' / 'categories' / f'{image}.webp').is_file(): raise SystemExit(f'Missing category image: {image}')
if 'jawladodou10-web.github.io' not in (root / 'robots.txt').read_text(): raise SystemExit('robots.txt origin mismatch')
if 'jawladodou10-web.github.io' not in (root / 'sitemap.xml').read_text(): raise SystemExit('sitemap origin mismatch')

if 'roots.slice(0,16)' in app: raise SystemExit('Category list still has a 16-item display cap')
if 'categoryNotice' not in (root / 'index.html').read_text(): raise SystemExit('Category results notice missing')
