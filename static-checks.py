from html.parser import HTMLParser
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parents[1]

class CheckHTML(HTMLParser):
    def __init__(self): super().__init__(); self.refs=[]; self.ids=set()
    def handle_starttag(self,tag,attrs):
        d=dict(attrs)
        if 'id' in d:self.ids.add(d['id'])
        for key in ('src','href'):
            val=d.get(key,'')
            if val and not val.startswith(('http://','https://','#','mailto:','data:')):
                self.refs.append(val.split('#')[0])

html=CheckHTML(); html.feed((root/'index.html').read_text()); html.close()
missing=[r for r in html.refs if r and not (root/r).exists()]
if missing: raise SystemExit('Missing HTML assets: '+', '.join(sorted(set(missing))))
css=(root/'styles.css').read_text()
if css.count('{')!=css.count('}'): raise SystemExit('CSS brace mismatch')
js=(root/'js/app.js').read_text()
if "from './config.js'" not in js: raise SystemExit('Expected config module import missing')
if 'const payload={business_id:business.id' in js: raise SystemExit('Product edit payload still includes protected business_id')
if "insert({...payload,business_id:business.id})" not in js: raise SystemExit('Product create payload does not bind business_id')

migrations=sorted((root/'supabase/migrations').glob('*.sql'))
if len(migrations)<2: raise SystemExit('Expected baseline and corrective SQL migrations')
all_sql='\n'.join(p.read_text() for p in migrations)
for sql in [p.read_text() for p in migrations]:
    if re.search(r'\bDROP\s+(TABLE|TRIGGER|FUNCTION)\b',sql,re.I): raise SystemExit('Destructive DROP statement found')
    if sql.count('$$')%2: raise SystemExit(f'Unbalanced SQL dollar quotes in {sql}')
    if 'marketplace_products' in sql or 'marketplace_orders' in sql: raise SystemExit('Parallel core marketplace tables detected')

allowed={'enquiry','quotation','order','payment','verification','account','announcement','system'}
for sql in [all_sql]:
    # Notification INSERTs must use one of the existing allowed type literals.
    for match in re.finditer(r'insert\s+into\s+public\.notifications\s*\([^;]*?\)\s*(?:values|select).*?;',sql,re.I|re.S):
        stmt=match.group(0)
        if re.search(r"notification_type\s*,",stmt,re.I):
            literals=re.findall(r"'([a-z_]+)'",stmt)
            # Type literals are either last literal or a CASE expression; all candidate type values must be valid.
            candidates=[x for x in literals if x in allowed or x in {'supplier_approved','supplier_rejected','new_order','payment_update','quotation_accepted','order_status','new_quotation'}]
            invalid=[x for x in candidates if x not in allowed]
            if invalid: raise SystemExit('Invalid notification_type literal(s): '+', '.join(invalid))
for bad in ('supplier_approved','supplier_rejected','new_order','payment_update','quotation_accepted','order_status','new_quotation'):
    if re.search(r"notification_type[^;]*'"+bad+r"'",all_sql,re.I|re.S): raise SystemExit('Legacy notification type remains: '+bad)

if not re.search(r'create\s+policy\s+subscription_plans_public_active[^;]*using\s*\(\s*is_active\s*=\s*true\s*\)',all_sql,re.I|re.S):
    raise SystemExit('Subscription plan public policy is missing or unsafe')
if not re.search(r'create\s+policy\s+subscription_plans_admin_read[^;]*to\s+authenticated[^;]*is_admin\s*\(',all_sql,re.I|re.S):
    raise SystemExit('Authenticated administrator plan read policy missing')
if re.search(r'create\s+policy\s+findit_public_campaign_verified_business_guard[^;]*to\s+anon[^;]*is_admin\s*\(',all_sql,re.I|re.S):
    raise SystemExit('Anonymous campaign policy calls is_admin()')
if not re.search(r'create\s+policy\s+findit_authenticated_campaign_verified_business_guard[^;]*to\s+authenticated[^;]*is_admin\s*\(',all_sql,re.I|re.S):
    raise SystemExit('Authenticated campaign admin visibility policy missing')
for required in (
    'grant insert (specifications, sku, availability_status) on public.products to authenticated',
    'grant update (specifications, sku, availability_status, image_urls) on public.products to authenticated',
    'revoke all on public.ad_event_dedup from public, anon, authenticated, service_role',
    'grant select on storage.buckets, storage.objects to service_role',
    'grant select, insert, delete on public.admin_users to service_role',
    "if p_decision='refund' and p.purpose='order' then",
    "if p_decision='refund' and p.purpose='subscription' then",
    "if p_decision='refund' and p.purpose='advertising' then",
    'external refund confirmation/reference',
    "grant execute on function public.findit_record_ad_event(uuid,text,text) to service_role",
):
    if required.lower() not in all_sql.lower(): raise SystemExit('Missing required hardening: '+required)

# Check all frontend RPC names exist in supplied migrations or are pre-existing is_admin().
rpc_names=set(re.findall(r"\.rpc\(['\"]([^'\"]+)['\"]",js))
function_names=set(re.findall(r'create\s+or\s+replace\s+function\s+public\.([a-zA-Z0-9_]+)',all_sql,re.I))
missing_rpc=rpc_names-function_names-{'is_admin'}
if missing_rpc: raise SystemExit('Frontend RPC missing from migrations: '+', '.join(sorted(missing_rpc)))
# Compare named RPC argument keys used by the browser with SQL function parameters.
for call in re.finditer(r"\.rpc\(['\"]([^'\"]+)['\"]\s*,\s*\{([^}]*)\}",js,re.S):
    name, body = call.groups()
    used=set(re.findall(r'\b(p_[a-zA-Z0-9_]+)\s*:',body))
    signature=re.search(r'create\s+or\s+replace\s+function\s+public\.'+re.escape(name)+r'\s*\((.*?)\)\s*returns',all_sql,re.I|re.S)
    if not signature: raise SystemExit('Missing SQL signature for frontend RPC '+name)
    declared=set(re.findall(r'\b(p_[a-zA-Z0-9_]+)\s+(?:uuid|text|numeric|integer|boolean|jsonb|timestamptz)',signature.group(1),re.I))
    if used-declared: raise SystemExit(f'RPC argument mismatch for {name}: {sorted(used-declared)}')
ad_event=(root/'supabase/functions/ad-event/index.ts').read_text()
if "from('ad_event_dedup')" in ad_event: raise SystemExit('ad-event Edge Function must not directly access ad_event_dedup')
if "p_event_hash:eventHash" not in ad_event: raise SystemExit('ad-event RPC call missing p_event_hash')
if "data-decision=\"refund\"" not in js or 'external bank/mobile-money refund confirmation' not in js: raise SystemExit('Admin refund review UI/reference guard missing')
if ".in('status',['pending','under_review','confirmed'])" not in js: raise SystemExit('Admin payment review query does not include confirmed payments for refund reconciliation')
for fn in ('admin-operations','ad-event','product-image-url','payment-webhook'):
    if not (root/'supabase/functions'/fn/'index.ts').exists(): raise SystemExit('Missing Edge Function '+fn)
for fn in ('admin-operations','ad-event','product-image-url'):
    body=(root/'supabase/functions'/fn/'index.ts').read_text()
    if 'SUPABASE_SERVICE_ROLE_KEY' not in body: raise SystemExit('Missing server-side service-role secret usage in '+fn)
print('Static checks passed: HTML assets, CSS braces, JS module import/payload, additive SQL scan, notification types, anonymous policy isolation, product grants, service-role grants, refund reconciliation, frontend RPC names and Edge Function files.')
