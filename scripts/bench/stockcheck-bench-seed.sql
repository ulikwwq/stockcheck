-- StockCheck benchmark reference dataset (synthetic). Run ONLY against a dedicated benchmark database
-- AFTER the application has applied its Flyway migrations. Preferred (refuses Supabase hosts):
--   BENCH_MODE=seed ./stockcheck-bench.sh
-- or directly with psql (libpq URL, not the JDBC one):
--   psql "$BENCH_PSQL_URL" -v ON_ERROR_STOP=1 -v bench_hash="$BENCH_BCRYPT_HASH" -f stockcheck-bench-seed.sql
-- BENCH_BCRYPT_HASH = bcrypt hash of a benchmark-only password (cost 10). All seeded users share it.
-- Logins: owner of the large business = u1_1, sellers = u1_2 .. u1_10. Business 1 is the large tenant.
SET synchronous_commit = off;
SELECT setseed(0.42);

CREATE TEMP TABLE t_map AS
SELECT n, gen_random_uuid() AS tenant_id, gen_random_uuid() AS shop_id
FROM generate_series(1, 200) n;

INSERT INTO tenants (id, name, status)
SELECT tenant_id, 'Business ' || n, 'ACTIVE' FROM t_map;

INSERT INTO shops (id, tenant_id, name)
SELECT shop_id, tenant_id, 'Shop ' || n FROM t_map;

-- users: 10 for big tenant, 5 for others
CREATE TEMP TABLE u_map AS
SELECT t.n, t.tenant_id, k, gen_random_uuid() AS user_id
FROM t_map t, LATERAL generate_series(1, CASE WHEN t.n = 1 THEN 10 ELSE 5 END) k;

INSERT INTO users (id, tenant_id, username, password_hash, first_name, last_name, active)
SELECT user_id, tenant_id, 'u' || n || '_' || k, :'bench_hash', 'First' || k, 'Last' || k, true FROM u_map;

INSERT INTO user_roles (user_id, role)
SELECT user_id, CASE WHEN k = 1 THEN 'ADMINISTRATOR' ELSE 'SELLER' END FROM u_map;

UPDATE tenants t SET owner_user_id = u.user_id FROM u_map u WHERE u.tenant_id = t.id AND u.k = 1;

-- categories: 10 per tenant
CREATE TEMP TABLE c_map AS
SELECT t.n, t.tenant_id, c, gen_random_uuid() AS category_id
FROM t_map t, generate_series(1, 10) c;
INSERT INTO categories (id, tenant_id, name) SELECT category_id, tenant_id, 'Category ' || c FROM c_map;

-- products: 2000 for big tenant, 150 for others
CREATE TEMP TABLE p_map AS
SELECT t.n, t.tenant_id, t.shop_id, p, gen_random_uuid() AS product_id
FROM t_map t, LATERAL generate_series(1, CASE WHEN t.n = 1 THEN 2000 ELSE 150 END) p;

INSERT INTO products (id, shop_id, category_id, name, sku, description, image_path,
                      purchase_price, default_sale_price, quantity, active)
SELECT pm.product_id, pm.shop_id,
       (SELECT category_id FROM c_map c WHERE c.n = pm.n AND c.c = 1 + (pm.p % 10)),
       'Product ' || pm.p, 'SKU-' || pm.n || '-' || pm.p, 'Description of product ' || pm.p,
       NULL /* real photos must be uploaded through the API, see benchmark plan */,
       CASE WHEN random() < 0.9 THEN round((random() * 900 + 50)::numeric, 2) END,
       CASE WHEN random() < 0.9 THEN round((random() * 1500 + 100)::numeric, 2) END,
       (random() * 500)::int,
       random() > 0.1
FROM p_map pm;

-- sales: ~40k for big tenant, ~1500 for each other tenant, spread over 395 days
CREATE TEMP TABLE s_map AS
SELECT t.n, t.tenant_id, t.shop_id, gen_random_uuid() AS sale_id,
       now() - (random() * interval '395 days') AS created_at,
       random() < 0.02 AS returned,
       (1 + floor(random() * 4))::int AS item_count
FROM t_map t, LATERAL generate_series(1, CASE WHEN t.n = 1 THEN 40000 ELSE 1500 END) s;

INSERT INTO sales (id, shop_id, seller_id, total_amount, created_at, returned)
SELECT sm.sale_id, sm.shop_id,
       (SELECT user_id FROM u_map u WHERE u.n = sm.n
         AND u.k = 1 + (abs(hashtext(sm.sale_id::text)) % CASE WHEN sm.n = 1 THEN 10 ELSE 5 END)),
       0, sm.created_at, sm.returned
FROM s_map sm;

-- product numbering per tenant for random pick
CREATE TEMP TABLE p_idx AS
SELECT n, p, product_id FROM p_map;
CREATE INDEX ON p_idx (n, p);
ANALYZE p_idx;

CREATE TEMP TABLE si_map AS
SELECT sm.sale_id, sm.n, sm.created_at, g,
       1 + (abs(hashtext(sm.sale_id::text || g)) % CASE WHEN sm.n = 1 THEN 2000 ELSE 150 END) AS pidx,
       (1 + floor(random() * 3))::int AS qty
FROM s_map sm, LATERAL generate_series(1, sm.item_count) g;

INSERT INTO sale_items (sale_id, product_id, quantity, purchase_price, sale_price, profit, created_at)
SELECT si.sale_id, pi.product_id, si.qty, p.purchase_price, p.default_sale_price,
       CASE WHEN p.purchase_price IS NOT NULL AND p.default_sale_price IS NOT NULL
            THEN (p.default_sale_price - p.purchase_price) * si.qty END,
       si.created_at
FROM si_map si
JOIN p_idx pi ON pi.n = si.n AND pi.p = si.pidx
JOIN products p ON p.id = pi.product_id;

UPDATE sales s SET total_amount = x.total
FROM (SELECT sale_id, COALESCE(SUM(sale_price * quantity), 0) total FROM sale_items GROUP BY sale_id) x
WHERE x.sale_id = s.id;

-- stock movements: one SALE row per sale item
INSERT INTO stock_movements (product_id, type, quantity_change, user_id, created_at)
SELECT si.product_id, 'SALE', -si.quantity, s.seller_id, si.created_at
FROM sale_items si JOIN sales s ON s.id = si.sale_id;

-- audit logs: SALE_CREATED for the last 30 days, plus product updates
INSERT INTO audit_logs (tenant_id, user_id, action, entity_type, entity_id, details, created_at)
SELECT sh.tenant_id, s.seller_id, 'SALE_CREATED', 'SALE', s.id, s.total_amount::text, s.created_at
FROM sales s JOIN shops sh ON sh.id = s.shop_id
WHERE s.created_at > now() - interval '30 days';

INSERT INTO audit_logs (tenant_id, user_id, action, entity_type, entity_id, details, old_value, new_value, created_at)
SELECT pm.tenant_id, (SELECT user_id FROM u_map u WHERE u.n = pm.n AND u.k = 1),
       'PRODUCT_UPDATED', 'PRODUCT', pm.product_id, 'Product', '{"quantity":1}', '{"quantity":2}',
       now() - random() * interval '30 days'
FROM p_map pm WHERE random() < 0.3;

-- expenses: 3 per day per tenant over 395 days (never deleted by retention)
INSERT INTO expenses (tenant_id, user_id, amount, title, created_at)
SELECT t.tenant_id, (SELECT user_id FROM u_map u WHERE u.n = t.n AND u.k = 1),
       round((random() * 5000 + 10)::numeric, 2), 'Expense', now() - (d * interval '1 day') - random() * interval '1 day'
FROM t_map t, generate_series(0, 394) d, generate_series(1, 3) e;

ANALYZE;
