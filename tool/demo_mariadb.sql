-- The MariaDB demo database: the shop of build/demo.sqlite with MariaDB's
-- own types (decimal, datetime with fractions, json, enum, bit, varbinary)
-- and a table without a primary key. Deterministic: RAND() takes a seed.

CREATE TABLE customers (
  id bigint AUTO_INCREMENT PRIMARY KEY,
  name varchar(80) NOT NULL,
  email varchar(120) NOT NULL UNIQUE,
  country char(2) NOT NULL,
  created_at datetime(3) NOT NULL,
  is_vip boolean NOT NULL DEFAULT false,
  notes text
);
INSERT INTO customers (name, email, country, created_at, is_vip, notes)
SELECT
  CONCAT(ELT(1 + seq % 8, 'Anna', 'Boris', 'Clara', 'David', 'Elena', 'Felix', 'Greta', 'Hugo'),
         ' ', ELT(1 + seq % 6, 'Ivanova', 'Smith', 'Müller', 'Kowalski', 'Tanaka', 'García')),
  CONCAT('customer', seq, '@example.com'),
  ELT(1 + seq % 6, 'UA', 'PL', 'DE', 'US', 'JP', 'ES'),
  TIMESTAMP '2019-01-01 00:00:00' + INTERVAL FLOOR(RAND(seq) * 6 * 365 * 86400000) * 1000 MICROSECOND,
  RAND(seq + 1) < 0.05,
  IF(seq % 9 = 0, 'Отправлять только «Новой почтой»', NULL)
FROM seq_1_to_20000;

CREATE TABLE products (
  id int PRIMARY KEY,
  title varchar(80) NOT NULL,
  price decimal(12, 2) NOT NULL,
  weight_kg float,
  attributes json NOT NULL,
  flags bit(4) NOT NULL DEFAULT b'0000',
  thumbnail varbinary(16)
);
INSERT INTO products
SELECT seq,
  CONCAT(ELT(1 + seq % 5, 'Classic', 'Compact', 'Deluxe', 'Eco', 'Smart'), ' ',
         ELT(1 + seq % 5, 'Kettle', 'Puzzle', 'Headphones', 'Planter', 'Atlas')),
  ROUND(RAND(seq) * 999 + 1, 2),
  IF(seq % 10 = 0, NULL, ROUND(RAND(seq + 2) * 20, 3)),
  JSON_OBJECT('color', ELT(1 + seq % 3, 'black', 'white', 'oak'),
              'dimensions', JSON_OBJECT('w', seq % 50, 'h', seq % 30)),
  seq % 16,
  IF(seq % 3 = 0, UNHEX(MD5(seq)), NULL)
FROM seq_1_to_2000;

CREATE TABLE orders (
  id bigint AUTO_INCREMENT PRIMARY KEY,
  customer_id bigint NOT NULL,
  status enum('new', 'paid', 'shipped', 'delivered', 'cancelled') NOT NULL,
  created_at datetime NOT NULL,
  total decimal(14, 2),
  FOREIGN KEY (customer_id) REFERENCES customers (id),
  INDEX orders_created (created_at)
);
INSERT INTO orders (customer_id, status, created_at, total)
SELECT 1 + FLOOR(RAND(seq) * 20000),
  1 + seq % 5,
  TIMESTAMP '2021-01-01 00:00:00' + INTERVAL FLOOR(RAND(seq + 3) * 5 * 365 * 86400) SECOND,
  IF(seq % 5 = 4, NULL, ROUND(RAND(seq + 4) * 5000, 2))
FROM seq_1_to_200000;

CREATE VIEW customer_revenue AS
  SELECT c.id, c.name, COUNT(o.id) AS orders, SUM(o.total) AS revenue
  FROM customers c LEFT JOIN orders o ON o.customer_id = c.id
  GROUP BY c.id, c.name;

-- No primary key: shown read-only.
CREATE TABLE visits (
  customer_id bigint NOT NULL,
  seen_at datetime NOT NULL,
  page varchar(200) NOT NULL
);
INSERT INTO visits
SELECT 1 + seq % 20000,
  TIMESTAMP '2024-01-01 00:00:00' + INTERVAL seq MINUTE,
  ELT(1 + seq % 4, '/', '/catalog', '/cart', '/checkout')
FROM seq_1_to_50000;
