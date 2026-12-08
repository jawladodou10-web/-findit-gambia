PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS users (
 id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE COLLATE NOCASE, phone TEXT, full_name TEXT NOT NULL,
 password_hash TEXT NOT NULL, role TEXT NOT NULL CHECK(role IN ('customer','supplier','admin')),
 status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','suspended','pending')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS sessions (
 token_hash TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 expires_at TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS supplier_profiles (
 user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, business_name TEXT NOT NULL,
 slug TEXT NOT NULL UNIQUE, category TEXT NOT NULL, description TEXT DEFAULT '', logo_url TEXT, cover_url TEXT,
 address TEXT DEFAULT '', city TEXT DEFAULT '', phone TEXT DEFAULT '', whatsapp TEXT DEFAULT '', email TEXT DEFAULT '',
 website TEXT DEFAULT '', opening_hours TEXT DEFAULT '', delivery_areas TEXT DEFAULT '', verification_status TEXT NOT NULL DEFAULT 'unverified',
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS plans (
 id TEXT PRIMARY KEY, name TEXT NOT NULL, price_dalasi INTEGER NOT NULL DEFAULT 0, billing_period TEXT NOT NULL DEFAULT 'monthly',
 product_limit INTEGER NOT NULL DEFAULT 20, search_boost INTEGER NOT NULL DEFAULT 0,
 featured_slots INTEGER NOT NULL DEFAULT 0, banner_ads INTEGER NOT NULL DEFAULT 0, popup_ads INTEGER NOT NULL DEFAULT 0,
 active INTEGER NOT NULL DEFAULT 1, description TEXT NOT NULL DEFAULT ''
);
INSERT OR IGNORE INTO plans(id,name,price_dalasi,billing_period,product_limit,search_boost,featured_slots,banner_ads,popup_ads,description) VALUES
('free','Free',0,'monthly',20,0,0,0,0,'Complete storefront and standard marketplace listing.'),
('standard','Standard',500,'monthly',100,1,0,0,0,'Enhanced discovery and priority over free listings.'),
('premium','Premium',1500,'monthly',500,3,1,1,0,'Featured supplier placement and promotional banner eligibility.'),
('business-plus','Business Plus',3000,'monthly',2000,5,2,2,1,'Top-tier visibility, featured placements and eligible campaign pop-ups.');
CREATE TABLE IF NOT EXISTS subscriptions (
 id TEXT PRIMARY KEY, supplier_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 plan_id TEXT NOT NULL REFERENCES plans(id), status TEXT NOT NULL CHECK(status IN ('pending','active','expired','cancelled')),
 starts_at TEXT, ends_at TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS payment_records (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id), subscription_id TEXT REFERENCES subscriptions(id),
 amount_dalasi INTEGER NOT NULL, method TEXT NOT NULL, reference TEXT, proof_url TEXT,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
 reviewed_by TEXT REFERENCES users(id), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS products (
 id TEXT PRIMARY KEY, supplier_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 title TEXT NOT NULL, slug TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', category TEXT NOT NULL,
 price_dalasi INTEGER NOT NULL CHECK(price_dalasi >= 0), compare_at_dalasi INTEGER,
 condition_label TEXT DEFAULT 'new', stock_quantity INTEGER NOT NULL DEFAULT 0,
 image_url TEXT, status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','draft','archived')),
 views INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS inquiries (
 id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES users(id), supplier_id TEXT NOT NULL REFERENCES users(id),
 product_id TEXT REFERENCES products(id), subject TEXT NOT NULL, message TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS orders (
 id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES users(id), supplier_id TEXT NOT NULL REFERENCES users(id),
 status TEXT NOT NULL DEFAULT 'pending', total_dalasi INTEGER NOT NULL DEFAULT 0,
 delivery_address TEXT DEFAULT '', customer_note TEXT DEFAULT '', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS order_items (
 id TEXT PRIMARY KEY, order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
 product_id TEXT NOT NULL REFERENCES products(id), quantity INTEGER NOT NULL CHECK(quantity > 0), unit_price_dalasi INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS reviews (
 id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES users(id), supplier_id TEXT NOT NULL REFERENCES users(id),
 product_id TEXT REFERENCES products(id), rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5), comment TEXT DEFAULT '',
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS ad_campaigns (
 id TEXT PRIMARY KEY, supplier_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 title TEXT NOT NULL, placement TEXT NOT NULL CHECK(placement IN ('banner','featured','popup')),
 target_url TEXT NOT NULL, image_url TEXT, starts_at TEXT NOT NULL, ends_at TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','rejected','ended')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS audit_logs (
 id TEXT PRIMARY KEY, actor_id TEXT REFERENCES users(id), action TEXT NOT NULL, target_type TEXT, target_id TEXT,
 details TEXT DEFAULT '', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_products_status_category ON products(status,category);
CREATE INDEX IF NOT EXISTS idx_products_supplier ON products(supplier_id,created_at DESC);
CREATE INDEX IF NOT EXISTS idx_subscriptions_supplier ON subscriptions(supplier_id,status,ends_at DESC);
CREATE INDEX IF NOT EXISTS idx_campaigns_active ON ad_campaigns(status,starts_at,ends_at);
CREATE INDEX IF NOT EXISTS idx_sessions_expiry ON sessions(expires_at);
