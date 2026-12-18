--
-- Файл: triggers.sql
-- Описание: Триггеры BEFORE, AFTER и триггеры аудита
--

-- 1. Триггер BEFORE INSERT OR UPDATE на order_items:
--    Проверяет статус заказа, активность товара и достаточность остатка на складе.
CREATE OR REPLACE FUNCTION fn_trg_check_order_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
v_stock_qty    INT;
    v_is_active    BOOLEAN;
    v_product_name VARCHAR(200);
    v_status_name  VARCHAR(50);
    v_delta_qty    INT;
BEGIN
SELECT os.status_name
INTO v_status_name
FROM orders o
         INNER JOIN order_statuses os ON o.status_id = os.status_id
WHERE o.order_id = NEW.order_id;

IF NOT FOUND THEN
        RAISE EXCEPTION 'Заказ с ID % не найден', NEW.order_id;
END IF;

    IF v_status_name IN ('Доставлен', 'Отменен') THEN
        RAISE EXCEPTION 'Нельзя изменять состав заказа №% в статусе "%"', NEW.order_id, v_status_name;
END IF;

SELECT stock_qty, is_active, product_name
INTO v_stock_qty, v_is_active, v_product_name
FROM products
WHERE product_id = NEW.product_id;

IF NOT FOUND THEN
        RAISE EXCEPTION 'Товар с ID % не найден', NEW.product_id;
END IF;

    IF v_is_active = FALSE THEN
        RAISE EXCEPTION 'Товар "%" снят с продажи и не может быть добавлен в заказ', v_product_name;
END IF;

    IF TG_OP = 'INSERT' THEN
        v_delta_qty := NEW.quantity;
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.product_id = OLD.product_id THEN
            v_delta_qty := NEW.quantity - OLD.quantity;
ELSE
            v_delta_qty := NEW.quantity;
END IF;
END IF;

    IF v_delta_qty > v_stock_qty THEN
        RAISE EXCEPTION 'Недостаточно товара "%" на складе. Запрошено дополнительно: %, доступно: %',
            v_product_name, v_delta_qty, v_stock_qty;
END IF;

RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_order_item ON order_items;
CREATE TRIGGER trg_before_order_item
    BEFORE INSERT OR UPDATE ON order_items
                         FOR EACH ROW
                         EXECUTE FUNCTION fn_trg_check_order_item();


-- 2. Триггер AFTER INSERT OR UPDATE OR DELETE на order_items:
--    Списывает/возвращает остаток на складе и пересчитывает total_amount в orders.
CREATE OR REPLACE FUNCTION fn_trg_sync_stock_and_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
v_order_id INT;
BEGIN
    IF TG_OP = 'INSERT' THEN
UPDATE products
SET stock_qty = stock_qty - NEW.quantity
WHERE product_id = NEW.product_id;
v_order_id := NEW.order_id;

    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.product_id = OLD.product_id THEN
UPDATE products
SET stock_qty = stock_qty - (NEW.quantity - OLD.quantity)
WHERE product_id = NEW.product_id;
ELSE
UPDATE products SET stock_qty = stock_qty + OLD.quantity WHERE product_id = OLD.product_id;
UPDATE products SET stock_qty = stock_qty - NEW.quantity WHERE product_id = NEW.product_id;
END IF;
        v_order_id := NEW.order_id;

    ELSIF TG_OP = 'DELETE' THEN
UPDATE products
SET stock_qty = stock_qty + OLD.quantity
WHERE product_id = OLD.product_id;
v_order_id := OLD.order_id;
END IF;

UPDATE orders
SET total_amount = (
    SELECT COALESCE(SUM(quantity * unit_price), 0.00)
    FROM order_items
    WHERE order_id = v_order_id
)
WHERE order_id = v_order_id;

RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_order_item ON order_items;
CREATE TRIGGER trg_after_order_item
    AFTER INSERT OR UPDATE OR DELETE ON order_items
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_sync_stock_and_total();


-- 3. Триггер BEFORE INSERT на reviews:
--    Разрешает оставлять отзыв только на товар из реально доставленного заказа клиента.
CREATE OR REPLACE FUNCTION fn_trg_verify_purchase_before_review()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
v_has_purchased BOOLEAN;
BEGIN
SELECT EXISTS (
    SELECT 1
    FROM orders o
             INNER JOIN order_statuses os ON o.status_id = os.status_id
             INNER JOIN order_items oi    ON o.order_id = oi.order_id
    WHERE o.customer_id = NEW.customer_id
      AND oi.product_id = NEW.product_id
      AND os.status_name = 'Доставлен'
) INTO v_has_purchased;

IF NOT v_has_purchased THEN
        RAISE EXCEPTION 'Покупатель (ID %) не может оставить отзыв на товар (ID %): нет доставленного заказа с этим товаром',
            NEW.customer_id, NEW.product_id;
END IF;

RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_insert_review ON reviews;
CREATE TRIGGER trg_before_insert_review
    BEFORE INSERT ON reviews
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_verify_purchase_before_review();


-- 4. Триггер AFTER UPDATE на orders:
--    При отмене заказа возвращает товары на склад + логирует смену статуса в audit_log.
CREATE OR REPLACE FUNCTION fn_trg_order_status_and_return()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
v_old_status VARCHAR(50);
    v_new_status VARCHAR(50);
BEGIN
    IF OLD.status_id IS DISTINCT FROM NEW.status_id THEN
SELECT status_name INTO v_old_status FROM order_statuses WHERE status_id = OLD.status_id;
SELECT status_name INTO v_new_status FROM order_statuses WHERE status_id = NEW.status_id;

IF v_new_status = 'Отменен' AND v_old_status <> 'Отменен' THEN
UPDATE products p
SET stock_qty = p.stock_qty + oi.quantity
    FROM order_items oi
WHERE oi.order_id = NEW.order_id
  AND p.product_id = oi.product_id;
END IF;

INSERT INTO audit_log (table_name, record_id, operation, old_value, new_value)
VALUES (
           'orders',
           NEW.order_id,
           'UPDATE',
           'status=' || v_old_status,
           'status=' || v_new_status
       );
END IF;

RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_update_order ON orders;
CREATE TRIGGER trg_after_update_order
    AFTER UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_order_status_and_return();


-- 5. Триггер аудита на таблицу products (отслеживание изменения цены и удаления товаров)
CREATE OR REPLACE FUNCTION fn_trg_audit_products()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND (OLD.price IS DISTINCT FROM NEW.price) THEN
        INSERT INTO audit_log (table_name, record_id, operation, old_value, new_value)
        VALUES (
            'products',
            NEW.product_id,
            'UPDATE',
            'price=' || OLD.price,
            'price=' || NEW.price
        );
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (table_name, record_id, operation, old_value, new_value)
        VALUES (
            'products',
            OLD.product_id,
            'DELETE',
            'sku=' || OLD.sku || ', name=' || OLD.product_name || ', price=' || OLD.price,
            NULL
        );
END IF;

RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_products ON products;
CREATE TRIGGER trg_audit_products
    AFTER UPDATE OR DELETE ON products
FOR EACH ROW
EXECUTE FUNCTION fn_trg_audit_products();