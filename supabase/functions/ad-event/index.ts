import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const cors = { 'Access-Control-Allow-Origin': 'https://jawladodou10-web.github.io', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods': 'POST, OPTIONS' };
const json = (body: unknown, status=200) => new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type':'application/json' } });
async function sha256(value:string){const bytes=new TextEncoder().encode(value);const digest=await crypto.subtle.digest('SHA-256',bytes);return [...new Uint8Array(digest)].map(x=>x.toString(16).padStart(2,'0')).join('');}
Deno.serve(async req=>{
  if(req.method==='OPTIONS') return new Response('ok',{headers:cors});
  if(req.method!=='POST') return json({error:'Method not allowed'},405);
  try{
    const {campaign_id,event}=await req.json();
    if(typeof campaign_id!=='string'||!['impression','click'].includes(event)) return json({error:'Invalid event'},400);
    const url=Deno.env.get('SUPABASE_URL'), key=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if(!url||!key) return json({error:'Server configuration is incomplete'},503);
    const db=createClient(url,key,{auth:{persistSession:false}});
    const {data:campaign,error}=await db.from('ad_campaigns').select('id,status,starts_at,ends_at,businesses!inner(is_active,verification_status)').eq('id',campaign_id).maybeSingle();
    if(error||!campaign||campaign.status!=='approved'||!campaign.businesses?.is_active||campaign.businesses?.verification_status!=='verified'||new Date(campaign.starts_at)>new Date()||new Date(campaign.ends_at)<=new Date()) return json({tracked:false});
    const ip=req.headers.get('x-forwarded-for')?.split(',')[0]?.trim()||'unknown';
    const ua=(req.headers.get('user-agent')||'unknown').slice(0,180);
    const bucket=Math.floor(Date.now()/600000); // one count per campaign/event/IP/browser per 10-minute window
    const eventHash=await sha256(`${campaign_id}|${event}|${ip}|${ua}|${bucket}`);
    const {error:dedupError}=await db.from('ad_event_dedup').insert({event_hash:eventHash,campaign_id,event_type:event});
    if(dedupError){if(dedupError.code==='23505')return json({tracked:false,duplicate:true});throw dedupError;}
    const {error:countError}=await db.rpc('findit_record_ad_event',{p_campaign_id:campaign_id,p_event:event});
    if(countError)throw countError;
    return json({tracked:true});
  }catch(e){console.error('ad-event error',e);return json({error:'Event could not be recorded'},500);}
});
