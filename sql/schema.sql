
-- Файл: schema.sql
-- Тема: Интернет-магазин электроники
-- Описание: Полная физическая модель (12 таблиц, ключи, ограничения, индексы)

DROP TABLE IF EXISTS audit_log CASCADE;
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS addresses CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS payment_methods CASCADE;
DROP TABLE IF EXISTS order_statuses CASCADE;
DROP TABLE IF EXISTS brands CASCADE;
DROP TABLE IF EXISTS categories CASCADE;

-- 1. Справочник категорий товаров
CREATE TABLE categories (
    category_id   SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description   TEXT
);

-- 2. Справочник брендов
CREATE TABLE brands (
    brand_id   SERIAL PRIMARY KEY,
    brand_name VARCHAR(100) NOT NULL UNIQUE,
    country    VARCHAR(60)  NOT NULL
);

-- 3. Справочник статусов заказов
CREATE TABLE order_statuses (
    status_id   SERIAL PRIMARY KEY,
    status_name VARCHAR(50) NOT NULL UNIQUE,
    is_final    BOOLEAN     NOT NULL DEFAULT FALSE
);

-- 4. Справочник способов оплаты
CREATE TABLE payment_methods (
    method_id   SERIAL PRIMARY KEY,
    method_name VARCHAR(60) NOT NULL UNIQUE,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE
);

-- 5. Покупатели
CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    full_name     VARCHAR(150) NOT NULL,
    email         VARCHAR(120) NOT NULL UNIQUE,
    phone         VARCHAR(20)  NOT NULL UNIQUE,
    birth_date    DATE,
    registered_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_customer_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT chk_customer_phone CHECK (phone ~ '^\+7[0-9]{10}$'),
    CONSTRAINT chk_customer_birth CHECK (birth_date IS NULL OR (birth_date >= DATE '1920-01-01' AND birth_date <= CURRENT_DATE - INTERVAL '14 years'))
);

-- 6. Адреса доставки (1:N к customers)
CREATE TABLE addresses (
    address_id     SERIAL PRIMARY KEY,
    customer_id    INT          NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE ON UPDATE CASCADE,
    city           VARCHAR(80)  NOT NULL,
    street_address VARCHAR(200) NOT NULL,
    apartment      VARCHAR(20),
    is_default     BOOLEAN      NOT NULL DEFAULT FALSE
);

-- 7. Товары (каталог электроники)
CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    sku             VARCHAR(40)    NOT NULL UNIQUE,
    product_name    VARCHAR(200)   NOT NULL,
    category_id     INT            NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    brand_id        INT            NOT NULL REFERENCES brands(brand_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    price           NUMERIC(12, 2) NOT NULL,
    stock_qty       INT            NOT NULL DEFAULT 0,
    warranty_months INT            NOT NULL DEFAULT 12,
    is_active       BOOLEAN        NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_product_sku      CHECK (sku ~ '^[A-Z0-9-]+$'),
    CONSTRAINT chk_product_price    CHECK (price > 0),
    CONSTRAINT chk_product_stock    CHECK (stock_qty >= 0),
    CONSTRAINT chk_product_warranty CHECK (warranty_months >= 0 AND warranty_months <= 120)
);

-- 8. Заказы
CREATE TABLE orders (
    order_id     SERIAL PRIMARY KEY,
    customer_id  INT            NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    address_id   INT            NOT NULL REFERENCES addresses(address_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    status_id    INT            NOT NULL REFERENCES order_statuses(status_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    created_at   TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shipped_at   TIMESTAMP,
    total_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    comment      TEXT,
    CONSTRAINT chk_order_total CHECK (total_amount >= 0),
    CONSTRAINT chk_order_dates CHECK (shipped_at IS NULL OR shipped_at >= created_at)
);

-- 9. Позиции заказа (раскрытие M:N между orders и products)
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id      INT            NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    product_id    INT            NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    quantity      INT            NOT NULL,
    unit_price    NUMERIC(12, 2) NOT NULL,
    CONSTRAINT uq_order_product    UNIQUE (order_id, product_id),
    CONSTRAINT chk_item_quantity   CHECK (quantity > 0),
    CONSTRAINT chk_item_unit_price CHECK (unit_price > 0)
);

-- 10. Платежи по заказам
CREATE TABLE payments (
    payment_id      SERIAL PRIMARY KEY,
    order_id        INT            NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    method_id       INT            NOT NULL REFERENCES payment_methods(method_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    amount          NUMERIC(12, 2) NOT NULL,
    paid_at         TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_status  VARCHAR(20)    NOT NULL DEFAULT 'Успешен',
    transaction_ref VARCHAR(64)    NOT NULL UNIQUE,
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    CONSTRAINT chk_payment_status CHECK (payment_status IN ('Успешен', 'Ожидает', 'Ошибка', 'Возврат'))
);

-- 11. Отзывы на товары (раскрытие M:N между customers и products)
CREATE TABLE reviews (
    review_id   SERIAL PRIMARY KEY,
    product_id  INT       NOT NULL REFERENCES products(product_id) ON DELETE CASCADE ON UPDATE CASCADE,
    customer_id INT       NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE ON UPDATE CASCADE,
    rating      SMALLINT  NOT NULL,
    comment     TEXT,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_review_customer_product UNIQUE (product_id, customer_id),
    CONSTRAINT chk_review_rating          CHECK (rating BETWEEN 1 AND 5)
);

-- 12. Таблица аудита изменений (для триггера аудита)
CREATE TABLE audit_log (
    log_id     SERIAL PRIMARY KEY,
    table_name VARCHAR(50) NOT NULL,
    record_id  INT         NOT NULL,
    operation  VARCHAR(10) NOT NULL,
    old_value  TEXT,
    new_value  TEXT,
    changed_by VARCHAR(60) NOT NULL DEFAULT CURRENT_USER,
    changed_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Индексы для ускорения частых JOIN и фильтрации
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_brand    ON products(brand_id);
CREATE INDEX idx_orders_customer   ON orders(customer_id);
CREATE INDEX idx_orders_status     ON orders(status_id);
CREATE INDEX idx_orders_created_at ON orders(created_at);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_payments_order    ON payments(order_id);