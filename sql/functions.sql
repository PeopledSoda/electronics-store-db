--
-- Файл: functions.sql
-- Описание: Пользовательские функции (скалярная, табличная, бизнес-операция)
--

-- 1. Скалярная функция расчёта персональной скидки клиента (%)
-- Назначение: Возвращает процент скидки (0, 3, 5 или 10%) в зависимости от суммы
-- ранее доставленных заказов покупателя.
-- Параметры: p_customer_id — ID покупателя.
CREATE OR REPLACE FUNCTION fn_get_customer_discount_pct(p_customer_id INT)
RETURNS NUMERIC(5, 2)
LANGUAGE plpgsql
AS $$
DECLARE
v_total_spent NUMERIC(12, 2);
BEGIN
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        RAISE EXCEPTION 'Покупатель с ID % не найден', p_customer_id;
END IF;

SELECT COALESCE(SUM(o.total_amount), 0)
INTO v_total_spent
FROM orders o
         INNER JOIN order_statuses os ON o.status_id = os.status_id
WHERE o.customer_id = p_customer_id
  AND os.status_name = 'Доставлен';

IF v_total_spent >= 500000 THEN
        RETURN 10.00;
    ELSIF v_total_spent >= 250000 THEN
        RETURN 5.00;
    ELSIF v_total_spent >= 100000 THEN
        RETURN 3.00;
ELSE
        RETURN 0.00;
END IF;
END;
$$;

-- 2. Табличная функция отчёта по продажам за период
-- Назначение: Возвращает статистику продаж по категориям товаров за указанный интервал дат.
-- Параметры: p_date_from — дата начала, p_date_to — дата окончания.
CREATE OR REPLACE FUNCTION fn_sales_report(p_date_from DATE, p_date_to DATE)
RETURNS TABLE (
    category_name VARCHAR(100),
    orders_count  BIGINT,
    items_sold    BIGINT,
    total_revenue NUMERIC(14, 2)
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_date_from > p_date_to THEN
        RAISE EXCEPTION 'Дата начала (%) не может быть позже даты окончания (%)', p_date_from, p_date_to;
END IF;

RETURN QUERY
SELECT
    cat.category_name,
    COUNT(DISTINCT o.order_id)::BIGINT                              AS orders_count,
    COALESCE(SUM(oi.quantity), 0)::BIGINT                           AS items_sold,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0.00)::NUMERIC(14, 2) AS total_revenue
FROM categories cat
         LEFT JOIN products p     ON cat.category_id = p.category_id
         LEFT JOIN order_items oi ON p.product_id = oi.product_id
         LEFT JOIN orders o       ON oi.order_id = o.order_id
    AND o.created_at::DATE BETWEEN p_date_from AND p_date_to
        AND o.status_id <> (SELECT status_id FROM order_statuses WHERE status_name = 'Отменен')
GROUP BY cat.category_id, cat.category_name
ORDER BY total_revenue DESC;
END;
$$;

-- 3. Функция бизнес-операции: регистрация платежа по заказу
-- Назначение: Проверяет статус заказа, активность способа оплаты и непревышение суммы,
--             создаёт платёж и переводит заказ в статус «Оплачен» при полном погашении.
-- Параметры: p_order_id, p_method_id, p_amount, p_transaction_ref.
CREATE OR REPLACE FUNCTION fn_register_payment(
    p_order_id        INT,
    p_method_id       INT,
    p_amount          NUMERIC(12, 2),
    p_transaction_ref VARCHAR(64)
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
v_order_total    NUMERIC(12, 2);
    v_already_paid   NUMERIC(12, 2);
    v_status_name    VARCHAR(50);
    v_method_active  BOOLEAN;
    v_paid_status_id INT;
    v_new_payment_id INT;
BEGIN
SELECT o.total_amount, os.status_name
INTO v_order_total, v_status_name
FROM orders o
         INNER JOIN order_statuses os ON o.status_id = os.status_id
WHERE o.order_id = p_order_id;

IF NOT FOUND THEN
        RAISE EXCEPTION 'Заказ №% не существует', p_order_id;
END IF;

    IF v_status_name IN ('Отменен', 'Доставлен') THEN
        RAISE EXCEPTION 'Нельзя оплатить заказ №% в статусе "%"', p_order_id, v_status_name;
END IF;

    IF v_order_total <= 0 THEN
        RAISE EXCEPTION 'Заказ №% пуст (сумма равна 0), оплата невозможна', p_order_id;
END IF;

SELECT is_active INTO v_method_active
FROM payment_methods
WHERE method_id = p_method_id;

IF NOT FOUND THEN
        RAISE EXCEPTION 'Способ оплаты с ID % не найден', p_method_id;
END IF;

    IF v_method_active = FALSE THEN
        RAISE EXCEPTION 'Выбранный способ оплаты (ID %) временно отключён', p_method_id;
END IF;

    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Сумма платежа должна быть больше 0';
END IF;

SELECT COALESCE(SUM(amount), 0)
INTO v_already_paid
FROM payments
WHERE order_id = p_order_id
  AND payment_status = 'Успешен';

IF v_already_paid + p_amount > v_order_total THEN
        RAISE EXCEPTION 'Превышение суммы заказа! Остаток к оплате: % руб., внесено: % руб.',
            (v_order_total - v_already_paid), p_amount;
END IF;

INSERT INTO payments (order_id, method_id, amount, payment_status, transaction_ref)
VALUES (p_order_id, p_method_id, p_amount, 'Успешен', p_transaction_ref)
    RETURNING payment_id INTO v_new_payment_id;

IF (v_already_paid + p_amount) = v_order_total AND v_status_name = 'Новый' THEN
SELECT status_id INTO v_paid_status_id
FROM order_statuses
WHERE status_name = 'Оплачен';

UPDATE orders
SET status_id = v_paid_status_id
WHERE order_id = p_order_id;
END IF;

RETURN v_new_payment_id;
END;
$$;