// Intentionally fail-closed. No provider-specific gateway has been selected or
// configured for FindIt Gambia. Never accept a browser request as proof of payment.
const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'content-type, x-provider-signature','Access-Control-Allow-Methods':'POST, OPTIONS'};
Deno.serve(req=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});
 if(req.method!=='POST')return new Response('Method not allowed',{status:405,headers:cors});
 return Response.json({error:'No payment provider adapter is enabled. Manual references remain pending until independently verified by an administrator.'},{status:503,headers:cors});
});
