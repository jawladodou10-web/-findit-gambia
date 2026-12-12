import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const allowedOrigin='https://jawladodou10-web.github.io';
const cors={'Access-Control-Allow-Origin':allowedOrigin,'Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
const reply=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
Deno.serve(async req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(req.method!=='POST')return reply({error:'Method not allowed'},405);
 try{
  const url=Deno.env.get('SUPABASE_URL'),key=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');if(!url||!key)return reply({error:'Server configuration missing'},503);
  const auth=req.headers.get('Authorization');if(!auth?.startsWith('Bearer '))return reply({error:'Authentication required'},401);
  const db=createClient(url,key,{auth:{persistSession:false}});
  const {data:{user},error:authError}=await db.auth.getUser(auth.slice(7));if(authError||!user)return reply({error:'Invalid session'},401);
  const {data:admin}=await db.from('admin_users').select('id').eq('id',user.id).maybeSingle();if(!admin)return reply({error:'Administrator permission required'},403);
  const {action,user_id}=await req.json();if(typeof user_id!=='string')return reply({error:'A user ID is required'},400);
  if(action==='suspend_user'||action==='reactivate_user'){
   const banned_until=action==='suspend_user'?' BanForever':new Date(0).toISOString();
   const {error}=await db.auth.admin.updateUserById(user_id,{ban_duration:action==='suspend_user'?'876000h':'none'});
   if(error)throw error;
   await db.from('admin_activity_logs').insert({admin_id:user.id,action,target_table:'auth.users',details:{user_id}});
   return reply({success:true});
  }
  if(action==='grant_admin'){
   if(user_id===user.id)return reply({error:'You already have administrator access'},400);
   const {error}=await db.from('admin_users').insert({id:user_id,granted_by:user.id});if(error)throw error;
   await db.from('profiles').update({account_role:'admin'}).eq('id',user_id);
  }else if(action==='revoke_admin'){
   if(user_id===user.id)return reply({error:'You cannot revoke your own administrator access here'},400);
   const {count}=await db.from('admin_users').select('id',{count:'exact',head:true});if((count||0)<=1)return reply({error:'The final administrator cannot be removed'},409);
   const {error}=await db.from('admin_users').delete().eq('id',user_id);if(error)throw error;
   const {data:ownedBusiness}=await db.from('businesses').select('id').eq('owner_id',user_id).maybeSingle();
   await db.from('profiles').update({account_role:ownedBusiness?'supplier':'customer'}).eq('id',user_id);
  }else return reply({error:'Unsupported action'},400);
  await db.from('admin_activity_logs').insert({admin_id:user.id,action,target_table:'admin_users',details:{user_id}});
  return reply({success:true});
 }catch(e){console.error('admin-operations error',e);return reply({error:'Administrator operation failed'},500);}
});
