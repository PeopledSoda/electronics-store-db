-- Файл: queries.sql
-- Описание: Аналитические и операционные SQL-запросы (Часть 1: запросы 1–9)

-- 1. Простая выборка (WHERE, ORDER BY, LIMIT)
-- Задача: Найти топ-10 самых доступных активных смартфонов стоимостью до 90 000 руб.,
--         имеющихся в наличии на складе.
SELECT
    sku,
    product_name,
    price,
    stock_qty
FROM products
WHERE category_id = 1
  AND is_active = TRUE
  AND stock_qty > 0
  AND price <= 90000
ORDER BY price ASC, stock_qty DESC
    LIMIT 10;

-- 2. INNER JOIN по 3 и более таблицам (запрос 1 из 2)
-- Задача: Получить детализацию позиций активных (незавершённых) заказов.
SELECT
    o.order_id,
    o.created_at::DATE AS order_date,
    c.full_name        AS customer_name,
    os.status_name,
    b.brand_name,
    p.product_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price) AS line_total
FROM orders o
         INNER JOIN customers c       ON o.customer_id = c.customer_id
         INNER JOIN order_statuses os ON o.status_id = os.status_id
         INNER JOIN order_items oi    ON o.order_id = oi.order_id
         INNER JOIN products p        ON oi.product_id = p.product_id
         INNER JOIN brands b          ON p.brand_id = b.brand_id
WHERE os.is_final = FALSE
ORDER BY o.created_at DESC, o.order_id;

-- 3. INNER JOIN по 3 и более таблицам (запрос 2 из 2)
-- Задача: Реестр успешных платежей с данными клиента, способом оплаты и городом доставки.
SELECT
    pay.payment_id,
    pay.transaction_ref,
    pay.paid_at,
    pay.amount,
    pm.method_name,
    c.full_name,
    a.city
FROM payments pay
         INNER JOIN payment_methods pm ON pay.method_id = pm.method_id
         INNER JOIN orders o           ON pay.order_id = o.order_id
         INNER JOIN customers c        ON o.customer_id = c.customer_id
         INNER JOIN addresses a        ON o.address_id = a.address_id
WHERE pay.payment_status = 'Успешен'
ORDER BY pay.paid_at DESC
    LIMIT 25;

-- 4. LEFT JOIN (поиск записей без связанных данных)
-- Задача: Найти товары в каталоге, которые ни разу не заказывали (выявление неликвидов).
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    cat.category_name,
    b.brand_name,
    p.price,
    p.stock_qty,
    p.is_active
FROM products p
         INNER JOIN categories cat ON p.category_id = cat.category_id
         INNER JOIN brands b       ON p.brand_id = b.brand_id
         LEFT JOIN order_items oi  ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL
ORDER BY p.product_id;

-- 5. LEFT JOIN (покупатели без заказов)
-- Задача: Выявить клиентов, которые зарегистрировались, но ещё ничего не заказали.
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    c.registered_at::DATE AS reg_date
FROM customers c
         LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.registered_at;

-- 6. GROUP BY, агрегатные функции, HAVING (запрос 1 из 2)
-- Задача: Выручка и объём продаж по категориям (только категории с выручкой > 500 000 руб.).
SELECT
    cat.category_name,
    COUNT(DISTINCT o.order_id)       AS orders_count,
    SUM(oi.quantity)                 AS units_sold,
    SUM(oi.quantity * oi.unit_price) AS total_revenue,
    ROUND(AVG(oi.unit_price), 2)     AS avg_item_price
FROM categories cat
         INNER JOIN products p        ON cat.category_id = p.category_id
         INNER JOIN order_items oi    ON p.product_id = oi.product_id
         INNER JOIN orders o          ON oi.order_id = o.order_id
         INNER JOIN order_statuses os ON o.status_id = os.status_id
WHERE os.status_name IN ('Оплачен', 'В сборке', 'Отправлен', 'Доставлен')
GROUP BY cat.category_id, cat.category_name
HAVING SUM(oi.quantity * oi.unit_price) > 500000
ORDER BY total_revenue DESC;

-- 7. GROUP BY, агрегатные функции, HAVING (запрос 2 из 2)
-- Задача: Рейтинг брендов по отзывам покупателей (бренды с количеством отзывов >= 3).
SELECT
    b.brand_name,
    b.country,
    COUNT(r.review_id)      AS reviews_count,
    ROUND(AVG(r.rating), 2) AS avg_rating,
    MIN(r.rating)           AS min_rating,
    MAX(r.rating)           AS max_rating
FROM brands b
         INNER JOIN products p ON b.brand_id = p.brand_id
         INNER JOIN reviews r  ON p.product_id = r.product_id
GROUP BY b.brand_id, b.brand_name, b.country
HAVING COUNT(r.review_id) >= 3
ORDER BY avg_rating DESC, reviews_count DESC;

-- 8. Подзапрос (коррелированный скалярный подзапрос)
-- Задача: Найти товары, цена которых выше средней цены товаров в их собственной категории.
SELECT
    p.sku,
    p.product_name,
    cat.category_name,
    p.price,
    (
        SELECT ROUND(AVG(p2.price), 2)
        FROM products p2
        WHERE p2.category_id = p.category_id
    ) AS category_avg_price
FROM products p
         INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE p.price > (
    SELECT AVG(p2.price)
    FROM products p2
    WHERE p2.category_id = p.category_id
)
ORDER BY cat.category_name, p.price DESC;

-- 9. Подзапрос (IN и EXISTS)
-- Задача: Покупатели, которые получили товары бренда Apple и оставили хотя бы один отзыв.
SELECT
    c.customer_id,
    c.full_name,
    c.email
FROM customers c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders o
             INNER JOIN order_items oi ON o.order_id = oi.order_id
             INNER JOIN products p     ON oi.product_id = p.product_id
             INNER JOIN brands b       ON p.brand_id = b.brand_id
    WHERE b.brand_name = 'Apple'
      AND o.status_id = (SELECT status_id FROM order_statuses WHERE status_name = 'Доставлен')
)
  AND EXISTS (
    SELECT 1
    FROM reviews r
    WHERE r.customer_id = c.customer_id
)
ORDER BY c.full_name;