/* FindIt Gambia — Supabase-connected starter frontend.
   Configured with the public Supabase project URL and browser-safe publishable key only. */
const SUPABASE_URL = "https://oxlbtmmthdctmjqkjdom.supabase.co";
const SUPABASE_ANON_KEY = "sb_publishable_tysmtvVQ2Mp5UUKAXMSwXQ_9qlvTmsu";
const isConfigured = SUPABASE_URL.startsWith("https://") && !SUPABASE_URL.includes("PASTE_") && !SUPABASE_ANON_KEY.includes("PASTE_");
const db = isConfigured && window.supabase ? window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY) : null;

const $ = (s, root=document) => root.querySelector(s);
const $$ = (s, root=document) => [...root.querySelectorAll(s)];
let authMode = "register";
let selectedCategory = "";
let currentUser = null;
let currentProfile = null;
let currentBusiness = null;
let toastTimer;

function toast(message){const el=$("#toast");el.textContent=message;el.classList.add("show");clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove("show"),3200)}
function openModal(id){const el=$("#"+id);el.classList.add("open");el.setAttribute("aria-hidden","false")}
function closeModal(id){const el=$("#"+id);el.classList.remove("open");el.setAttribute("aria-hidden","true")}
function showAuth(mode="register", role=null){setAuthMode(mode);if(role)$("#roleSelect").value=role;toggleBusinessFields();openModal("authModal")}
function setAuthMode(mode){authMode=mode;$$(".tabs button").forEach(b=>b.classList.toggle("selected",b.dataset.mode===mode));$("#registerFields").hidden=mode!=="register";$("#loginFields").hidden=mode!=="login";$("#authTitle").textContent=mode==="register"?"Create your account":"Welcome back";$("#authIntro").textContent=mode==="register"?"Join the marketplace and get started.":"Sign in to continue to your workspace.";$("#authSubmit").textContent=mode==="register"?"Create account":"Sign in";$("#authError").textContent="";$("#registerFields").querySelectorAll("input").forEach(i=>i.required=mode==="register" && !["phone","business_name","business_type","city"].includes(i.name));$("#loginFields").querySelectorAll("input").forEach(i=>i.required=mode==="login")}
function toggleBusinessFields(){const show=$("#roleSelect").value==="supplier";$("#businessFields").hidden=!show;$("#businessFields").querySelectorAll("input").forEach(i=>i.required=show)}
function configNotice(){if(!db)toast("Website preview is ready. Add your Supabase project URL and public key to activate accounts and live data.")}
function safeText(value){return String(value??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]))}
function money(value,currency="GMD"){return new Intl.NumberFormat("en-GM",{style:"currency",currency:"GMD",maximumFractionDigits:2}).format(Number(value)||0)}
function productCard(p){const image=Array.isArray(p.image_urls)?p.image_urls[0]:"";const supplier=p.businesses?.business_name||"Gambian supplier";const category=p.categories?.name||"Marketplace";return `<article class="product-card"><div class="product-image">${image?`<img src="${safeText(image)}" alt="${safeText(p.product_name)}" loading="lazy">`:'<span class="placeholder">▧</span>'}</div><div class="product-info"><h3>${safeText(p.product_name)}</h3><div class="price">${money(p.price)}</div><small>${safeText(category)} · ${safeText(supplier)}</small><button class="button outline small enquire-product" data-product="${p.id}" data-business="${p.business_id}">Contact supplier</button></div></article>`}
function supplierCard(b){return `<article class="supplier-card"><div class="supplier-logo">${safeText((b.business_name||"B").slice(0,1).toUpperCase())}</div><div><b>${safeText(b.business_name)}</b><small>${safeText([b.city,b.business_type].filter(Boolean).join(" · ")||"Gambian business")}</small><span class="verified">✓ Verified supplier</span></div></article>`}
async function loadCategories(){if(!db)return;const {data,error}=await db.from("categories").select("id,name").eq("is_active",true).order("name");if(error){console.warn(error);return}const select=$("#categoryFilter");const keep=select.value;select.innerHTML='<option value="">All categories</option>'+data.map(c=>`<option value="${safeText(c.id)}">${safeText(c.name)}</option>`).join("");if(keep)select.value=keep}
async function loadProducts(){if(!db){$("#productGrid").innerHTML='<div class="empty">Connect Supabase to display live products. The marketplace design is ready for configuration.</div>';return}
 let q=db.from("products").select("id,business_id,category_id,product_name,description,price,currency,image_urls,businesses(business_name),categories(name)").eq("is_active",true).order("created_at",{ascending:false}).limit(24);
 if($("#categoryFilter").value)q=q.eq("category_id",$("#categoryFilter").value);
 const term=$("#searchInput").value.trim();if(term)q=q.ilike("product_name",`%${term}%`);
 const {data,error}=await q;if(error){console.error(error);$("#productGrid").innerHTML='<div class="empty">Products could not be loaded. Check your Supabase connection and table permissions.</div>';return}
 $("#productGrid").innerHTML=data.length?data.map(productCard).join():'<div class="empty">No products found yet. Try another search or category.</div>';
 $$(".enquire-product").forEach(btn=>btn.addEventListener("click",()=>{if(!currentUser){showAuth("login");toast("Sign in to contact a supplier.");return}toast("Enquiry form will be enabled in the next development stage.")}));
}
async function loadSuppliers(){if(!db){$("#supplierGrid").innerHTML='<div class="empty">Connect Supabase to display verified supplier storefronts.</div>';return}
 const {data,error}=await db.from("businesses").select("id,business_name,city,business_type").eq("is_active",true).eq("verification_status","verified").order("business_name").limit(9);
 if(error){console.error(error);$("#supplierGrid").innerHTML='<div class="empty">Supplier directory could not be loaded.</div>';return}
 $("#supplierGrid").innerHTML=data.length?data.map(supplierCard).join():'<div class="empty">Verified supplier storefronts will appear here as businesses join.</div>';
}
async function refreshSession(){if(!db)return;const {data}=await db.auth.getSession();currentUser=data.session?.user||null;if(!currentUser){currentProfile=null;currentBusiness=null;return}
 const {data:profile}=await db.from("profiles").select("*").eq("id",currentUser.id).maybeSingle();currentProfile=profile;
 const {data:business}=await db.from("businesses").select("*").eq("owner_id",currentUser.id).maybeSingle();currentBusiness=business;
}
async function register(form){if(!db)throw new Error("Supabase is not configured yet. Add your project URL and public anon/publishable key in app.js.");const fd=new FormData(form);const role=fd.get("role");const full_name=fd.get("full_name");const email=fd.get("email");const password=fd.get("password");
 const {data,error}=await db.auth.signUp({email,password,options:{data:{full_name,phone:fd.get("phone"),requested_role:role}}});if(error)throw error;
 if(data.user && data.session){const {error:profileError}=await db.from("profiles").upsert({id:data.user.id,full_name,phone:fd.get("phone")||null},{onConflict:"id"});if(profileError)console.warn("Profile insert:",profileError)}
 if(role==="supplier")toast("Account created. Supplier business registration is the next setup step; verification is required before listings go live.");
 else toast("Account created. Check your email if confirmation is required.");
 closeModal("authModal");await refreshSession();
}
async function login(form){if(!db)throw new Error("Supabase is not configured yet. Add your project URL and public anon/publishable key in app.js.");const fd=new FormData(form);const {error}=await db.auth.signInWithPassword({email:fd.get("login_email"),password:fd.get("login_password")});if(error)throw error;await refreshSession();closeModal("authModal");toast("You are signed in.");renderWorkspace();openModal("accountModal")}
async function renderWorkspace(){const root=$("#workspace");if(!currentUser){$("#accountMessage").textContent="Sign in to manage your marketplace activity.";root.innerHTML='<button class="button primary" id="workspaceSignIn">Sign in</button>';$("#workspaceSignIn").onclick=()=>showAuth("login");return}
 $("#accountMessage").textContent=`Signed in as ${currentUser.email||"marketplace user"}.`;
 root.innerHTML=`<div class="workspace-card"><div class="signed-row"><div><h3>${safeText(currentProfile?.full_name||"Your account")}</h3><p>${safeText(currentProfile?.account_role||"customer")} account</p></div><button class="button outline small" id="logoutBtn">Sign out</button></div></div>${currentBusiness?`<div class="workspace-card"><h3>${safeText(currentBusiness.business_name)}</h3><p>${safeText(currentBusiness.verification_status)} supplier · ${safeText(currentBusiness.city||"Location not set")}</p><p>Supplier product management and image upload will be activated after business registration policies are configured.</p></div>`:'<div class="workspace-card"><h3>Marketplace workspace</h3><p>Your account is connected. Supplier storefront registration and customer enquiries will be enabled in the next development stage.</p></div>'}`;
 $("#logoutBtn").onclick=async()=>{await db.auth.signOut();currentUser=null;currentProfile=null;currentBusiness=null;closeModal("accountModal");toast("Signed out.")};
}
function wire(){ $("#year").textContent=new Date().getFullYear();
 $("#joinBtn").onclick=()=>showAuth("register");$("#signInBtn").onclick=()=>showAuth("login");$("#accountBtn").onclick=async()=>{if(db)await refreshSession();renderWorkspace();openModal("accountModal")};
 ["supplierHero","supplierCta","footerSupplier"].forEach(id=>{const el=$("#"+id);if(el)el.onclick=e=>{e.preventDefault();showAuth("register","supplier")}});
 const c=$("#footerCustomer");if(c)c.onclick=e=>{e.preventDefault();showAuth("register","customer")};
 $("#modalClose").onclick=()=>closeModal("authModal");$("#accountClose").onclick=()=>closeModal("accountModal");
 $$(".modal-backdrop").forEach(el=>el.addEventListener("click",e=>{if(e.target===el)closeModal(el.id)}));
 $$(".tabs button").forEach(b=>b.onclick=()=>setAuthMode(b.dataset.mode));$("#roleSelect").onchange=toggleBusinessFields;
 $("#authForm").onsubmit=async e=>{e.preventDefault();$("#authSubmit").disabled=true;$("#authError").textContent="";try{if(authMode==="register")await register(e.currentTarget);else await login(e.currentTarget)}catch(err){$("#authError").textContent=err.message||"Something went wrong. Please try again."}finally{$("#authSubmit").disabled=false}};
 $("#searchForm").onsubmit=e=>{e.preventDefault();loadProducts();location.hash="#products"};
 $("#refreshProducts").onclick=loadProducts;$("#categoryFilter").onchange=loadProducts;
 $$("#categoryGrid [data-category]").forEach(b=>b.onclick=()=>{const name=b.dataset.category;if(!name){$("#categoryFilter").value="";}else{const opt=[...$("#categoryFilter").options].find(o=>o.text===name);if(opt)$("#categoryFilter").value=opt.value;else{$("#searchInput").value=name;}}loadProducts();location.hash="#products"});
 $("#supplierSearch").onclick=()=>{location.hash="#suppliers";toast("Verified supplier directory.")};
 $$(".plan-button").forEach(b=>b.onclick=()=>{showAuth("register","supplier");toast("Plan selection will be connected after pricing and payment approval.")});
}
document.addEventListener("DOMContentLoaded",async()=>{wire();if(!db){configNotice();loadProducts();loadSuppliers();return}await refreshSession();await Promise.all([loadCategories(),loadProducts(),loadSuppliers()]);db.auth.onAuthStateChange(async()=>{await refreshSession()})});
