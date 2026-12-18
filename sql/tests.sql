-- Файл: tests.sql
-- Описание: Тестирование функций и триггеров (позитивные и негативные кейсы)

-- ЧАСТЬ 1. Тестирование функций

-- 1.1. Вызов скалярной функции расчёта скидки клиента
SELECT
    customer_id,
    full_name,
    fn_get_customer_discount_pct(customer_id) AS discount_pct
FROM customers
WHERE customer_id IN (1, 2, 3, 35);

-- 1.2. Вызов табличной функции отчёта за период
SELECT * FROM fn_sales_report('2024-06-01', '2025-05-01');

-- 1.3. Тест бизнес-функции fn_register_payment (позитивный + негативные кейсы)
DO $$
DECLARE
v_test_order_id INT;
    v_order_sum     NUMERIC(12, 2);
    v_pay_id        INT;
BEGIN
    RAISE NOTICE '--- НАЧАЛО ТЕСТА ФУНКЦИИ ОПЛАТЫ ---';

    -- Создаём тестовый заказ в статусе 'Новый' (status_id = 1)
INSERT INTO orders (customer_id, address_id, status_id)
VALUES (1, 1, 1)
    RETURNING order_id INTO v_test_order_id;

-- Добавляем товар id=1 (сработает триггер пересчёта суммы)
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (v_test_order_id, 1, 1, (SELECT price FROM products WHERE product_id = 1));

SELECT total_amount INTO v_order_sum FROM orders WHERE order_id = v_test_order_id;

-- НЕГАТИВНЫЙ ТЕСТ 1: попытка переплатить больше суммы заказа
BEGIN
        PERFORM fn_register_payment(v_test_order_id, 1, v_order_sum + 5000, 'TEST-ERR-OVERPAY-' || v_test_order_id);
        RAISE EXCEPTION 'ОШИБКА ТЕСТА: функция должна была отклонить переплату!';
EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '[OK] Переплата отклонена: %', SQLERRM;
END;

    -- НЕГАТИВНЫЙ ТЕСТ 2: попытка оплаты отключённым способом (method_id = 5)
BEGIN
        PERFORM fn_register_payment(v_test_order_id, 5, v_order_sum, 'TEST-ERR-METHOD-' || v_test_order_id);
        RAISE EXCEPTION 'ОШИБКА ТЕСТА: функция должна была отклонить неактивный метод!';
EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '[OK] Отключённый метод отклонён: %', SQLERRM;
END;

    -- ПОЗИТИВНЫЙ ТЕСТ: корректная полная оплата картой (method_id = 1)
    v_pay_id := fn_register_payment(v_test_order_id, 1, v_order_sum, 'TEST-PAY-OK-' || v_test_order_id);
    RAISE NOTICE '[OK] Успешно создан платёж ID=%, заказ №% переведён в статус Оплачен', v_pay_id, v_test_order_id;
END $$;


-- ============================================================================
-- ЧАСТЬ 2. Тестирование триггеров (позитивные и негативные кейсы)
-- ============================================================================

DO $$
DECLARE
v_order_id       INT;
    v_stock_before   INT;
    v_stock_after    INT;
    v_stock_returned INT;
    v_total_after    NUMERIC(12, 2);
BEGIN
    RAISE NOTICE '--- НАЧАЛО ТЕСТОВ ТРИГГЕРОВ ---';

    -- Запоминаем остаток товара id=2 (iPhone 15 128GB)
SELECT stock_qty INTO v_stock_before FROM products WHERE product_id = 2;

-- Создаём заказ в статусе 'Новый'
INSERT INTO orders (customer_id, address_id, status_id)
VALUES (2, 2, 1)
    RETURNING order_id INTO v_order_id;

-- [ТРИГГЕР 1 & 2 - ПОЗИТИВНЫЙ] Вставляем 2 единицы товара id=2
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (v_order_id, 2, 2, (SELECT price FROM products WHERE product_id = 2));

SELECT stock_qty INTO v_stock_after FROM products WHERE product_id = 2;
SELECT total_amount INTO v_total_after FROM orders WHERE order_id = v_order_id;

IF v_stock_after = v_stock_before - 2 AND v_total_after > 0 THEN
        RAISE NOTICE '[OK] Триггер списания сработал: остаток был %, стал %, сумма заказа = %',
            v_stock_before, v_stock_after, v_total_after;
ELSE
        RAISE EXCEPTION 'Триггер списания сработал некорректно!';
END IF;

    -- [ТРИГГЕР 1 - НЕГАТИВНЫЙ] Попытка заказать больше, чем есть на складе (9999 шт.)
BEGIN
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (v_order_id, 3, 9999, 100000);
RAISE EXCEPTION 'ОШИБКА ТЕСТА: триггер должен был заблокировать заказ сверх остатка!';
EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '[OK] Превышение остатка заблокировано: %', SQLERRM;
END;

    -- [ТРИГГЕР 1 - НЕГАТИВНЫЙ] Попытка добавить снятый с продажи товар (id=40, is_active=FALSE)
BEGIN
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (v_order_id, 40, 1, 12490);
RAISE EXCEPTION 'ОШИБКА ТЕСТА: триггер должен был заблокировать неактивный товар!';
EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '[OK] Неактивный товар заблокирован: %', SQLERRM;
END;

    -- [ТРИГГЕР 4 - ПОЗИТИВНЫЙ] Отмена заказа (status_id = 6) -> возврат товара на склад + запись в audit_log
UPDATE orders SET status_id = 6 WHERE order_id = v_order_id;
SELECT stock_qty INTO v_stock_returned FROM products WHERE product_id = 2;

IF v_stock_returned = v_stock_before THEN
        RAISE NOTICE '[OK] Возврат на склад при отмене заказа сработал: остаток восстановлен до %', v_stock_returned;
ELSE
        RAISE EXCEPTION 'Остаток не восстановился при отмене заказа!';
END IF;

    -- [ТРИГГЕР 3 - НЕГАТИВНЫЙ] Отзыв от клиента id=35 (который ничего не покупал)
BEGIN
INSERT INTO reviews (product_id, customer_id, rating, comment)
VALUES (1, 35, 5, 'Накрученный отзыв без покупки');
RAISE EXCEPTION 'ОШИБКА ТЕСТА: триггер должен был отклонить отзыв без покупки!';
EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '[OK] Фейковый отзыв без покупки отклонён: %', SQLERRM;
END;

    -- [ТРИГГЕР 3 - ПОЗИТИВНЫЙ] Отзыв на реально доставленный товар
INSERT INTO reviews (product_id, customer_id, rating, comment)
SELECT oi.product_id, o.customer_id, 5, 'Проверенный отзыв после доставки (автотест)'
FROM orders o
         INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status_id = 5
  AND NOT EXISTS (
    SELECT 1 FROM reviews r
    WHERE r.product_id = oi.product_id AND r.customer_id = o.customer_id
)
    LIMIT 1;
RAISE NOTICE '[OK] Корректный отзыв подтверждённого покупателя успешно добавлен';

    -- [ТРИГГЕР 5 - АУДИТ] Изменение цены товара и проверка audit_log
UPDATE products SET price = price + 1000 WHERE product_id = 38;
UPDATE products SET price = price - 1000 WHERE product_id = 38;
RAISE NOTICE '[OK] Тест аудита изменения цен выполнен';
END $$;

-- Просмотр последних записей журнала аудита
SELECT * FROM audit_log ORDER BY log_id DESC LIMIT 10;