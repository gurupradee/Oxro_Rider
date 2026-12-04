// Server-only Razorpay credentials. Do not enable until the ledger and auth are connected.
const env = (n: string) => Deno.env.get(n) ?? '';
const url = env('SUPABASE_URL');
const service = env('SUPABASE_SERVICE_ROLE_KEY');
const key = env('RAZORPAY_KEY_ID');
const secret = env('RAZORPAY_KEY_SECRET');
const mode = env('OXRO_PAYMENT_MODE');
const enabled = env('OXRO_PAYMENT_ENABLED') === 'true' &&
  ((mode === 'live' && key.startsWith('rzp_live_')) || (mode === 'test' && key.startsWith('rzp_test_'))) && !!secret && !!service;
const json = (x: unknown, status = 200) => new Response(JSON.stringify(x), {status,headers:{'Content-Type':'application/json','Cache-Control':'no-store'}});
async function req(path: string, init: RequestInit = {}) {
 const r = await fetch(url+path,{...init,headers:{apikey:service,Authorization:`Bearer ${service}`,'Content-Type':'application/json',...init.headers}});
 if (!r.ok) throw new Error('Database request failed');
 return r.status===204 ? null : await r.json();
}
async function gateway(path: string, body?: unknown) {
 const r = await fetch('https://api.razorpay.com/v1'+path,{method:body?'POST':'GET',headers:{Authorization:'Basic '+btoa(key+':'+secret),'Content-Type':'application/json'},body:body?JSON.stringify(body):undefined});
 if(!r.ok) throw new Error('Payment provider request failed');
 return await r.json();
}
async function account(user: string) {
 return (await req(`/rest/v1/oxro_cod_accounts?user_id=eq.${user}&select=outstanding_paise,enabled`))[0];
}
async function pending(user: string) {
 return (await req(`/rest/v1/oxro_cod_deposits?user_id=eq.${user}&state=in.(creating,pending,review)&select=id,amount_paise,gateway_order_id,state&limit=1`))[0];
}
async function reconcile(user: string, d: any) {
 if (!d || d.state!=='pending' || !/^order_[A-Za-z0-9]+$/.test(d.gateway_order_id)) return;
 // Callback is never trusted: query Razorpay directly using the stored order ID.
 const order=await gateway(`/orders/${d.gateway_order_id}`);
 if(order.status!=='paid' || order.currency!=='INR' || order.amount!==d.amount_paise || order.amount_paid!==d.amount_paise) return;
 const ps=await gateway(`/orders/${d.gateway_order_id}/payments`);
 const p=ps.items?.find((p:any)=>p.status==='captured' && p.captured===true && p.order_id===d.gateway_order_id && p.amount===d.amount_paise && p.currency==='INR' && (p.amount_refunded??0)===0);
 if(!p || !/^pay_[A-Za-z0-9]+$/.test(p.id)) return;
 await req('/rest/v1/rpc/oxro_cod_credit',{method:'POST',body:JSON.stringify({p_user:user,p_id:d.id,p_order:d.gateway_order_id,p_payment:p.id,p_amount:d.amount_paise})});
}
Deno.serve(async (r: Request)=>{
 if(r.method!=='POST') return json({error:'Method not allowed'},405);
 if(!enabled) return json({error:'Payment setup disabled'},503);
 const auth=r.headers.get('Authorization')??'';
 if(!auth.startsWith('Bearer ')) return json({error:'Sign in required'},401);
 try {
  const u=await fetch(url+'/auth/v1/user',{headers:{apikey:service,Authorization:auth}});
  if(!u.ok) return json({error:'Sign in required'},401);
  const user=(await u.json()).id;
  if(!/^[0-9a-f-]{36}$/i.test(user)) return json({error:'Sign in required'},401);
  const a=await account(user);
  if(!a?.enabled) return json({error:'Rider payment account not enabled'},403);
  const input=await r.json();
  let d=await pending(user);
  if(d) await reconcile(user,d);
  d=await pending(user);
  if(input.action==='status') {
   const latest=(await req(`/rest/v1/oxro_cod_deposits?user_id=eq.${user}&state=eq.credited&select=gateway_payment_id,amount_paise&order=created_at.desc&limit=1`))[0];
   return json({balance_paise:(await account(user)).outstanding_paise,pending:d??null,last_credit:latest??null,mode});
  }
  if(input.action!=='create') return json({error:'Unknown action'},400);
  if(d) return json({error:'Existing deposit must be reconciled first'},409);
  const amount=input.amount_paise;
  if(!Number.isSafeInteger(amount)||amount<100||amount>a.outstanding_paise) return json({error:'Invalid amount'},400);
  const id=await req('/rest/v1/rpc/oxro_cod_reserve',{method:'POST',body:JSON.stringify({p_user:user,p_amount:amount})});
  // An ambiguous gateway failure leaves the reservation blocked for operator reconciliation.
  const order=await gateway('/orders',{amount,currency:'INR',receipt:'cod_'+id.replaceAll('-',''),partial_payment:false});
  if(!/^order_[A-Za-z0-9]+$/.test(order.id)||order.amount!==amount||order.currency!=='INR') throw new Error('Order mismatch');
  await req(`/rest/v1/oxro_cod_deposits?id=eq.${id}&state=eq.creating`,{method:'PATCH',headers:{Prefer:'return=minimal'},body:JSON.stringify({gateway_order_id:order.id,state:'pending'})});
  return json({key,order_id:order.id,amount_paise:amount,currency:'INR',mode});
 } catch { return json({error:'Payment status unavailable. Do not retry an unverified payment.'},503); }
});
