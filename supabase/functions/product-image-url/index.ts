import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
Deno.serve(async req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(req.method!=='POST')return Response.json({error:'Method not allowed'},{status:405,headers:cors});
 try{
  const {path}=await req.json();if(typeof path!=='string'||path.length>500||path.startsWith('/')||path.includes('..'))return Response.json({error:'Invalid image path'},{status:400,headers:cors});
  const url=Deno.env.get('SUPABASE_URL'),key=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');if(!url||!key)return Response.json({error:'Server configuration missing'},{status:503,headers:cors});
  const db=createClient(url,key,{auth:{persistSession:false}});
  const {data:product,error}=await db.from('products').select('id,business_id,image_urls,businesses!inner(is_active,verification_status)').eq('is_active',true).eq('businesses.is_active',true).eq('businesses.verification_status','verified').contains('image_urls',[path]).maybeSingle();
  if(error||!product)return Response.json({error:'Image is not available for public display'},{status:404,headers:cors});
  if(!path.startsWith(`${product.business_id}/${product.id}/`))return Response.json({error:'Image path does not match product ownership'},{status:403,headers:cors});
  const {data,error:signError}=await db.storage.from('product-images').createSignedUrl(path,1800);
  if(signError||!data)return Response.json({error:'Could not create secure image URL'},{status:503,headers:cors});
  return Response.json({signedUrl:data.signedUrl,expiresIn:1800},{headers:cors});
 }catch(e){console.error('product-image-url error',e);return Response.json({error:'Image could not be delivered'},{status:500,headers:cors});}
});
