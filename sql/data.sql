-- ============================================================================
-- Файл: data.sql
-- Описание: Наполнение справочников, покупателей, адресов и товаров (Этап 1)
-- ============================================================================

-- Очистка таблиц со сбросом счётчиков SERIAL (для безопасного перезапуска)
TRUNCATE TABLE
    audit_log, reviews, payments, order_items, orders,
    products, addresses, customers,
    payment_methods, order_statuses, brands, categories
RESTART IDENTITY CASCADE;

-- 1. Справочник категорий (8 записей)
INSERT INTO categories (category_name, description) VALUES
                                                        ('Смартфоны', 'Мобильные телефоны с операционными системами iOS и Android'),
                                                        ('Ноутбуки', 'Портативные компьютеры для работы, учёбы и игр'),
                                                        ('Аудиотехника', 'Беспроводные и проводные наушники, портативные колонки'),
                                                        ('Телевизоры', 'OLED, QLED и 4K Smart TV панели'),
                                                        ('Умные часы', 'Носимая электроника и фитнес-браслеты'),
                                                        ('Планшеты', 'Планшетные компьютеры и графические дисплеи'),
                                                        ('Комплектующие ПК', 'Видеокарты, процессоры, накопители SSD и ОЗУ'),
                                                        ('Умный дом', 'Умные розетки, датчики, камеры наблюдения и станции');

-- 2. Справочник брендов (10 записей)
INSERT INTO brands (brand_name, country) VALUES
                                             ('Apple', 'США'),
                                             ('Samsung', 'Южная Корея'),
                                             ('Sony', 'Япония'),
                                             ('Xiaomi', 'Китай'),
                                             ('ASUS', 'Тайвань'),
                                             ('Lenovo', 'Китай'),
                                             ('LG', 'Южная Корея'),
                                             ('JBL', 'США'),
                                             ('Logitech', 'Швейцария'),
                                             ('Dyson', 'Великобритания');

-- 3. Справочник статусов заказов (6 записей)
INSERT INTO order_statuses (status_name, is_final) VALUES
                                                       ('Новый', FALSE),
                                                       ('Оплачен', FALSE),
                                                       ('В сборке', FALSE),
                                                       ('Отправлен', FALSE),
                                                       ('Доставлен', TRUE),
                                                       ('Отменен', TRUE);

-- 4. Справочник способов оплаты (5 записей)
INSERT INTO payment_methods (method_name, is_active) VALUES
                                                         ('Банковская карта онлайн', TRUE),
                                                         ('Система быстрых платежей (СБП)', TRUE),
                                                         ('SberPay', TRUE),
                                                         ('Картой курьеру', TRUE),
                                                         ('Подарочный сертификат', FALSE);

-- 5. Покупатели (35 записей; клиенты 33-35 останутся без заказов для LEFT JOIN)
INSERT INTO customers (full_name, email, phone, birth_date, registered_at) VALUES
                                                                               ('Смирнов Алексей Игоревич', 'a.smirnov@mail.ru', '+79161110001', '1992-04-15', '2024-01-10 10:15:00'),
                                                                               ('Кузнецова Елена Сергеевна', 'e.kuznetsova@yandex.ru', '+79161110002', '1995-08-22', '2024-01-15 14:20:00'),
                                                                               ('Попов Дмитрий Андреевич', 'd.popov@gmail.com', '+79161110003', '1988-11-03', '2024-02-01 09:00:00'),
                                                                               ('Васильева Анна Владимировна', 'a.vasilieva@bk.ru', '+79161110004', '1999-01-29', '2024-02-12 18:45:00'),
                                                                               ('Соколов Максим Петрович', 'm.sokolov@gmail.com', '+79161110005', '1985-06-17', '2024-03-04 11:30:00'),
                                                                               ('Михайлова Ольга Николаевна', 'o.mikhailova@yandex.ru', '+79161110006', '1993-09-10', '2024-03-19 16:10:00'),
                                                                               ('Новиков Артём Викторович', 'a.novikov@mail.ru', '+79161110007', '1997-12-05', '2024-04-02 12:05:00'),
                                                                               ('Фёдорова Мария Александровна', 'm.fedorova@gmail.com', '+79161110008', '1990-03-14', '2024-04-18 20:15:00'),
                                                                               ('Морозов Илья Денисович', 'i.morozov@yandex.ru', '+79161110009', '2001-07-21', '2024-05-05 13:40:00'),
                                                                               ('Волкова Дарья Олеговна', 'd.volkova@mail.ru', '+79161110010', '1996-02-28', '2024-05-20 15:50:00'),
                                                                               ('Алексеев Никита Романович', 'n.alekseev@gmail.com', '+79161110011', '1994-10-12', '2024-06-01 08:30:00'),
                                                                               ('Лебедева Татьяна Павловна', 't.lebedeva@yandex.ru', '+79161110012', '1987-05-09', '2024-06-14 17:20:00'),
                                                                               ('Семёнов Кирилл Евгеньевич', 'k.semenov@mail.ru', '+79161110013', '1991-08-30', '2024-07-03 11:00:00'),
                                                                               ('Егорова Екатерина Дмитриевна', 'e.egorova@gmail.com', '+79161110014', '1998-11-19', '2024-07-19 19:25:00'),
                                                                               ('Павлов Андрей Алексеевич', 'a.pavlov@yandex.ru', '+79161110015', '1983-01-07', '2024-08-08 10:10:00'),
                                                                               ('Козлова Наталья Ивановна', 'n.kozlova@mail.ru', '+79161110016', '1995-04-25', '2024-08-24 14:45:00'),
                                                                               ('Степанов Роман Михайлович', 'r.stepanov@gmail.com', '+79161110017', '1989-12-16', '2024-09-02 09:35:00'),
                                                                               ('Николаева Юлия Аркадьевна', 'y.nikolaeva@yandex.ru', '+79161110018', '2000-06-04', '2024-09-18 16:55:00'),
                                                                               ('Орлов Владимир Сергеевич', 'v.orlov@mail.ru', '+79161110019', '1979-03-22', '2024-10-01 12:15:00'),
                                                                               ('Андреева Светлана Юрьевна', 's.andreeva@gmail.com', '+79161110020', '1992-07-11', '2024-10-15 18:00:00'),
                                                                               ('Макаров Егор Станиславович', 'e.makarov@yandex.ru', '+79161110021', '1996-09-27', '2024-11-03 13:20:00'),
                                                                               ('Захарова Полина Максимовна', 'p.zakharova@mail.ru', '+79161110022', '2002-02-14', '2024-11-17 15:10:00'),
                                                                               ('Зайцев Павел Константинович', 'p.zaitsev@gmail.com', '+79161110023', '1986-05-30', '2024-12-01 10:45:00'),
                                                                               ('Соловьёва Виктория Геннадьевна', 'v.solovieva@yandex.ru', '+79161110024', '1994-11-08', '2024-12-12 17:30:00'),
                                                                               ('Борисов Тимур Русланович', 't.borisov@mail.ru', '+79161110025', '1998-04-03', '2025-01-05 11:25:00'),
                                                                               ('Яковлева Кристина Вадимовна', 'k.yakovleva@gmail.com', '+79161110026', '1991-01-19', '2025-01-18 14:05:00'),
                                                                               ('Григорьев Владислав Игоревич', 'v.grigoriev@yandex.ru', '+79161110027', '1997-08-12', '2025-02-02 09:50:00'),
                                                                               ('Романова Алина Борисовна', 'a.romanova@mail.ru', '+79161110028', '1993-10-26', '2025-02-14 19:40:00'),
                                                                               ('Воробьёв Денис Олегович', 'd.vorobiev@gmail.com', '+79161110029', '1984-07-02', '2025-03-01 12:30:00'),
                                                                               ('Сергеева Валерия Антоновна', 'v.sergeeva@yandex.ru', '+79161110030', '2003-03-17', '2025-03-10 16:15:00'),
                                                                               ('Куликов Арсений Львович', 'a.kulikov@mail.ru', '+79161110031', '1990-12-23', '2025-03-20 11:00:00'),
                                                                               ('Белова Маргарита Фёдоровна', 'm.belova@gmail.com', '+79161110032', '1995-06-08', '2025-04-01 15:20:00'),
                                                                               ('Комаров Иван Тимофеевич', 'i.komarov@yandex.ru', '+79161110033', NULL, '2025-04-10 10:00:00'),
                                                                               ('Тихонова Вероника Сергеевна', 'v.tikhonova@mail.ru', '+79161110034', '1999-09-14', '2025-04-15 13:10:00'),
                                                                               ('Медведев Глеб Ярославович', 'g.medvedev@gmail.com', '+79161110035', NULL, '2025-04-20 18:05:00');

-- 6. Адреса доставки (50 записей)
INSERT INTO addresses (customer_id, city, street_address, apartment, is_default)
SELECT
    c.customer_id,
    (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Екатеринбург', 'Новосибирск', 'Нижний Новгород'])[1 + (c.customer_id % 6)],
    'ул. ' || (ARRAY['Ленина', 'Пушкина', 'Тверская', 'Мира', 'Гагарина', 'Советская', 'Невский пр.'])[1 + (c.customer_id % 7)] || ', д. ' || (10 + c.customer_id),
    'кв. ' || (5 + c.customer_id * 3),
    TRUE
FROM customers c;

-- Дополнительные адреса для первых 15 покупателей (офис / работа)
INSERT INTO addresses (customer_id, city, street_address, apartment, is_default)
SELECT
    c.customer_id,
    (ARRAY['Москва', 'Санкт-Петербург', 'Химки', 'Казань'])[1 + (c.customer_id % 4)],
    'пр-т ' || (ARRAY['Победы', 'Космонавтов', 'Вернадского', 'Энгельса'])[1 + (c.customer_id % 4)] || ', д. ' || (100 + c.customer_id),
    'оф. ' || (200 + c.customer_id),
    FALSE
FROM customers c
WHERE c.customer_id <= 15;

-- 7. Товары (40 записей; последние 3 товара останутся без продаж для аналитики неликвидов)
INSERT INTO products (sku, product_name, category_id, brand_id, price, stock_qty, warranty_months, is_active) VALUES
                                                                                                                  ('APL-IP15P-256', 'Смартфон Apple iPhone 15 Pro 256GB', 1, 1, 119990.00, 45, 12, TRUE),
                                                                                                                  ('APL-IP15-128',  'Смартфон Apple iPhone 15 128GB', 1, 1, 84990.00, 60, 12, TRUE),
                                                                                                                  ('SAM-S24U-512',  'Смартфон Samsung Galaxy S24 Ultra 512GB', 1, 2, 124990.00, 35, 12, TRUE),
                                                                                                                  ('SAM-A55-256',   'Смартфон Samsung Galaxy A55 256GB', 1, 2, 41990.00, 80, 12, TRUE),
                                                                                                                  ('XIA-14-256',    'Смартфон Xiaomi 14 256GB', 1, 4, 79990.00, 50, 12, TRUE),
                                                                                                                  ('XIA-RN13-128',  'Смартфон Xiaomi Redmi Note 13 128GB', 1, 4, 21990.00, 110, 12, TRUE),
                                                                                                                  ('APL-MBA13-M3',  'Ноутбук Apple MacBook Air 13 M3 16/512GB', 2, 1, 154990.00, 25, 12, TRUE),
                                                                                                                  ('APL-MBP14-M3',  'Ноутбук Apple MacBook Pro 14 M3 Pro 18/512GB', 2, 1, 229990.00, 18, 12, TRUE),
                                                                                                                  ('ASU-ROG-G16',   'Ноутбук ASUS ROG Strix G16 RTX 4070', 2, 5, 179990.00, 20, 24, TRUE),
                                                                                                                  ('ASU-ZEN-14',    'Ноутбук ASUS Zenbook 14 OLED', 2, 5, 109990.00, 30, 24, TRUE),
                                                                                                                  ('LEN-TP-X1',     'Ноутбук Lenovo ThinkPad X1 Carbon Gen 11', 2, 6, 169990.00, 15, 36, TRUE),
                                                                                                                  ('LEN-IP-5',      'Ноутбук Lenovo IdeaPad Slim 5 16"', 2, 6, 68990.00, 42, 12, TRUE),
                                                                                                                  ('SAM-GB4-PRO',   'Ноутбук Samsung Galaxy Book4 Pro 14"', 2, 2, 144990.00, 22, 12, TRUE),
                                                                                                                  ('SNY-WH1000XM5', 'Наушники Sony WH-1000XM5 Black', 3, 3, 36990.00, 65, 12, TRUE),
                                                                                                                  ('SNY-WF1000XM5', 'TWS-наушники Sony WF-1000XM5', 3, 3, 25990.00, 75, 12, TRUE),
                                                                                                                  ('APL-APP2-USBC', 'Наушники Apple AirPods Pro 2 USB-C', 3, 1, 24990.00, 90, 12, TRUE),
                                                                                                                  ('JBL-CH5-BLK',   'Портативная колонка JBL Charge 5', 3, 8, 14990.00, 85, 12, TRUE),
                                                                                                                  ('JBL-FL6-BLU',   'Портативная колонка JBL Flip 6 Blue', 3, 8, 10990.00, 95, 12, TRUE),
                                                                                                                  ('SAM-BUDS3-PRO', 'Наушники Samsung Galaxy Buds3 Pro', 3, 2, 19990.00, 55, 12, TRUE),
                                                                                                                  ('LG-OLED55C3',   'Телевизор LG OLED55C3 55" 4K Smart TV', 4, 7, 149990.00, 16, 24, TRUE),
                                                                                                                  ('LG-50UR8000',   'Телевизор LG 50UR8000 50" 4K UHD', 4, 7, 46990.00, 38, 12, TRUE),
                                                                                                                  ('SAM-QE55Q80C',  'Телевизор Samsung QE55Q80C QLED 55"', 4, 2, 114990.00, 20, 12, TRUE),
                                                                                                                  ('SNY-XR55A80L',  'Телевизор Sony Bravia XR-55A80L OLED', 4, 3, 199990.00, 12, 24, TRUE),
                                                                                                                  ('XIA-TV-A2-50',  'Телевизор Xiaomi TV A2 50" 4K', 4, 4, 34990.00, 48, 12, TRUE),
                                                                                                                  ('APL-AW9-45',    'Умные часы Apple Watch Series 9 45mm', 5, 1, 44990.00, 50, 12, TRUE),
                                                                                                                  ('SAM-GW6-44',    'Умные часы Samsung Galaxy Watch 6 44mm', 5, 2, 24990.00, 62, 12, TRUE),
                                                                                                                  ('XIA-BAND8-PRO', 'Фитнес-браслет Xiaomi Smart Band 8 Pro', 5, 4, 5990.00, 140, 12, TRUE),
                                                                                                                  ('APL-IPAD-AIR6', 'Планшет Apple iPad Air 11 M2 128GB', 6, 1, 69990.00, 40, 12, TRUE),
                                                                                                                  ('SAM-TABS9-128', 'Планшет Samsung Galaxy Tab S9 128GB', 6, 2, 74990.00, 32, 12, TRUE),
                                                                                                                  ('XIA-PAD6-256',  'Планшет Xiaomi Pad 6 256GB', 6, 4, 33990.00, 54, 12, TRUE),
                                                                                                                  ('LEN-TAB-P12',   'Планшет Lenovo Tab P12 12.7"', 6, 6, 36990.00, 28, 12, TRUE),
                                                                                                                  ('ASU-RTX4070S',  'Видеокарта ASUS TUF Gaming RTX 4070 Super', 7, 5, 82990.00, 25, 36, TRUE),
                                                                                                                  ('SAM-990PRO-2T', 'SSD накопитель Samsung 990 PRO 2TB NVMe', 7, 2, 21990.00, 70, 60, TRUE),
                                                                                                                  ('LOG-MXM3S',     'Мышь беспроводная Logitech MX Master 3S', 7, 9, 10990.00, 80, 24, TRUE),
                                                                                                                  ('LOG-GPRO-X2',   'Игровая мышь Logitech G PRO X Superlight 2', 7, 9, 16990.00, 60, 24, TRUE),
                                                                                                                  ('XIA-CAM-C400',  'IP-камера Xiaomi Smart Camera C400', 8, 4, 4490.00, 100, 12, TRUE),
                                                                                                                  ('XIA-HUB-M2',    'Центр умного дома Xiaomi Smart Home Hub 2', 8, 4, 3990.00, 90, 12, TRUE),
                                                                                                                  ('DYS-PH04-GLD',  'Очиститель-увлажнитель воздуха Dyson PH04', 8, 10, 89990.00, 10, 24, TRUE),
                                                                                                                  ('SNY-PS5-PRO',   'Игровая консоль Sony PlayStation 5 Pro 2TB', 7, 3, 94990.00, 8, 12, TRUE),
                                                                                                                  ('LOG-MXKEYS-S',  'Клавиатура Logitech MX Keys S Graphite', 7, 9, 12490.00, 0, 24, FALSE);
-- 8. Генерация 120 заказов, ~240 позиций, ~100 платежей и ~50 отзывов
DO $$
DECLARE
i               INT;
    j               INT;
    v_customer_id   INT;
    v_address_id    INT;
    v_status_id     INT;
    v_created_at    TIMESTAMP;
    v_shipped_at    TIMESTAMP;
    v_order_id      INT;
    v_items_count   INT;
    v_product_id    INT;
    v_qty           INT;
    v_price         NUMERIC(12,2);
    v_order_total   NUMERIC(12,2);
    v_method_id     INT;
    v_review_text   TEXT;
    v_rating        SMALLINT;
    v_review_texts  TEXT[] := ARRAY[
        'Отличное устройство, работает быстро, полностью оправдало ожидания.',
        'Качественная сборка, доставили вовремя, рекомендую магазин!',
        'Хорошее соотношение цены и качества, пользуюсь каждый день.',
        'В целом доволен, но комплектация могла бы быть побогаче.',
        'Товар оригинальный, гарантийный талон на месте, всё супер.'
    ];
BEGIN
FOR i IN 1..120 LOOP
        -- Выбираем клиента из 1..32 (клиенты 33..35 остаются без заказов для LEFT JOIN)
        v_customer_id := 1 + ((i * 7) % 32);

        -- Берём основной адрес этого клиента
SELECT address_id INTO v_address_id
FROM addresses
WHERE customer_id = v_customer_id
ORDER BY is_default DESC, address_id
    LIMIT 1;

-- Распределение статусов:
-- 1..10: Новый (1), 11..20: Оплачен (2), 21..30: В сборке (3),
-- 31..45: Отправлен (4), 46..108: Доставлен (5), 109..120: Отменен (6)
IF i <= 10 THEN v_status_id := 1;
        ELSIF i <= 20 THEN v_status_id := 2;
        ELSIF i <= 30 THEN v_status_id := 3;
        ELSIF i <= 45 THEN v_status_id := 4;
        ELSIF i <= 108 THEN v_status_id := 5;
ELSE v_status_id := 6;
END IF;

        -- Дата заказа распределена в пределах последнего года
        v_created_at := TIMESTAMP '2024-05-01 09:00:00'
                      + ((i * 3) || ' days')::INTERVAL
                      + ((i % 10) || ' hours')::INTERVAL;

        IF v_status_id IN (4, 5) THEN
            v_shipped_at := v_created_at + INTERVAL '2 days';
ELSE
            v_shipped_at := NULL;
END IF;

INSERT INTO orders (customer_id, address_id, status_id, created_at, shipped_at, total_amount, comment)
VALUES (
           v_customer_id,
           v_address_id,
           v_status_id,
           v_created_at,
           v_shipped_at,
           0,
           CASE WHEN i % 5 = 0 THEN 'Позвонить за час до доставки' ELSE NULL END
       )
    RETURNING order_id INTO v_order_id;

-- Генерируем от 1 до 3 позиций в заказе (товары 1..37; 38..40 без заказов)
v_items_count := 1 + (i % 3);

FOR j IN 1..v_items_count LOOP
            v_product_id := 1 + ((i * 3 + j * 5) % 37);
            v_qty := 1 + ((i + j) % 2);

SELECT price INTO v_price FROM products WHERE product_id = v_product_id;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (v_order_id, v_product_id, v_qty, v_price)
    ON CONFLICT (order_id, product_id) DO NOTHING;
END LOOP;

        -- Пересчитываем точную сумму заказа
SELECT COALESCE(SUM(quantity * unit_price), 0) INTO v_order_total
FROM order_items
WHERE order_id = v_order_id;

UPDATE orders SET total_amount = v_order_total WHERE order_id = v_order_id;

-- Для статусов 2, 3, 4, 5 создаём успешный платёж (иногда + неудачную попытку)
IF v_status_id IN (2, 3, 4, 5) THEN
            v_method_id := 1 + (i % 4);

            IF i % 15 = 0 THEN
                INSERT INTO payments (order_id, method_id, amount, paid_at, payment_status, transaction_ref)
                VALUES (v_order_id, 1, v_order_total, v_created_at + INTERVAL '5 minutes', 'Ошибка', 'TXN-ERR-' || v_order_id);
END IF;

INSERT INTO payments (order_id, method_id, amount, paid_at, payment_status, transaction_ref)
VALUES (v_order_id, v_method_id, v_order_total, v_created_at + INTERVAL '15 minutes', 'Успешен', 'TXN-OK-' || v_order_id);
END IF;

        -- Для части доставленных заказов (статус 5) оставляем отзывы
        IF v_status_id = 5 AND (i % 2 = 0 OR i % 3 = 0) THEN
SELECT product_id INTO v_product_id
FROM order_items
WHERE order_id = v_order_id
    LIMIT 1;

v_rating := CASE
                WHEN i % 11 = 0 THEN 3
                WHEN i % 4 = 0 THEN 4
                ELSE 5
END;

            v_review_text := CASE
                WHEN i % 7 = 0 THEN NULL
                ELSE v_review_texts[1 + (i % 5)]
END;

INSERT INTO reviews (product_id, customer_id, rating, comment, created_at)
VALUES (v_product_id, v_customer_id, v_rating, v_review_text, v_shipped_at + INTERVAL '4 days')
    ON CONFLICT (product_id, customer_id) DO NOTHING;
END IF;
END LOOP;
END $$;