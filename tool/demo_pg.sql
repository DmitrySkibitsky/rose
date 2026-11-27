-- The PostgreSQL demo database: a shop like build/demo.sqlite, plus the
-- types SQLite does not have (numeric, timestamptz, jsonb, uuid, arrays,
-- intervals, bytea) and a second schema. Deterministic: setseed() first.
SELECT setseed(0.42);

CREATE TABLE customers (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name text NOT NULL,
  email text NOT NULL UNIQUE,
  country char(2) NOT NULL,
  created_at timestamptz NOT NULL,
  is_vip boolean NOT NULL DEFAULT false,
  tags text[] NOT NULL DEFAULT '{}',
  notes text
);
INSERT INTO customers (name, email, country, created_at, is_vip, tags, notes)
SELECT
  (ARRAY['Anna','Boris','Clara','David','Elena','Felix','Greta','Hugo'])[1 + i % 8]
    || ' ' || (ARRAY['Ivanova','Smith','Müller','Kowalski','Tanaka','García'])[1 + i % 6],
  'customer' || i || '@example.com',
  (ARRAY['UA','PL','DE','US','JP','ES'])[1 + i % 6],
  timestamptz '2019-01-01 00:00:00+00' + (random() * interval '6 years'),
  random() < 0.05,
  CASE WHEN i % 4 = 0 THEN ARRAY['wholesale'] WHEN i % 7 = 0 THEN ARRAY['vip','early'] ELSE '{}' END,
  CASE WHEN i % 9 = 0 THEN 'Отправлять только «Новой почтой»' END
FROM generate_series(1, 20000) AS i;

CREATE TABLE products (
  id integer PRIMARY KEY,
  sku uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  price numeric(12, 2) NOT NULL,
  weight_kg real,
  attributes jsonb NOT NULL,
  thumbnail bytea
);
INSERT INTO products (id, title, price, weight_kg, attributes, thumbnail)
SELECT i,
  (ARRAY['Classic','Compact','Deluxe','Eco','Smart'])[1 + i % 5] || ' '
    || (ARRAY['Kettle','Puzzle','Headphones','Planter','Atlas'])[1 + i % 5],
  round((random() * 999 + 1)::numeric, 2),
  CASE WHEN i % 10 = 0 THEN NULL ELSE round((random() * 20)::numeric, 3) END,
  jsonb_build_object('color', (ARRAY['black','white','oak'])[1 + i % 3],
                     'dimensions', jsonb_build_object('w', i % 50, 'h', i % 30)),
  CASE WHEN i % 3 = 0 THEN decode(md5(i::text), 'hex') END
FROM generate_series(1, 2000) AS i;

CREATE TABLE orders (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_id bigint NOT NULL REFERENCES customers (id),
  status text NOT NULL,
  created_at timestamptz NOT NULL,
  total numeric(14, 2),
  delivery_window interval
);
INSERT INTO orders (customer_id, status, created_at, total, delivery_window)
SELECT 1 + (random() * 19999)::int,
  (ARRAY['new','paid','shipped','delivered','cancelled'])[1 + i % 5],
  timestamptz '2021-01-01 00:00:00+00' + (random() * interval '5 years'),
  CASE WHEN i % 5 = 4 THEN NULL ELSE round((random() * 5000)::numeric, 2) END,
  make_interval(days => i % 10, hours => i % 24)
FROM generate_series(1, 200000) AS i;
CREATE INDEX orders_customer ON orders (customer_id);

CREATE VIEW customer_revenue AS
  SELECT c.id, c.name, count(o.id) AS orders, sum(o.total) AS revenue
  FROM customers c LEFT JOIN orders o ON o.customer_id = c.id
  GROUP BY c.id;

CREATE SCHEMA analytics;
CREATE TABLE analytics.daily_sales (
  day date PRIMARY KEY,
  orders integer NOT NULL,
  revenue numeric(16, 2) NOT NULL
);
INSERT INTO analytics.daily_sales
SELECT created_at::date, count(*), coalesce(sum(total), 0)
FROM orders GROUP BY 1;
