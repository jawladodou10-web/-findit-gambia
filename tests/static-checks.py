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
print('Static checks passed: HTML local assets, CSS braces, config import, migration additive scan, SQL dollar quoting, Edge Function files.')
