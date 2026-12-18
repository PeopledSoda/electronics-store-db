## 1. Предметная область, бизнес-логика и ограничения

### 1.1. Назначение и роли пользователей
База данных автоматизирует каталог электроники, оформление и оплату заказов, учёт складских остатков, сбор отзывов и аудит критических изменений.
- **Покупатель:** просматривает товары, управляет адресами, оформляет и оплачивает заказы, оставляет отзывы.
- **Менеджер заказов:** контролирует оплату, передаёт заказы в доставку, оформляет отмены.
- **Кладовщик / Контент-менеджер:** управляет каталогом, ценами, остатками и справочниками.
- **Администратор БД:** анализирует продажи и контролирует журнал аудита (`audit_log`).

### 1.2. Основные сущности (12 таблиц)
1. `categories`, `brands`, `order_statuses`, `payment_methods` — справочники категорий, брендов, статусов и способов оплаты.
2. `customers` — зарегистрированные покупатели.
3. `addresses` — адреса доставки покупателей (у клиента может быть несколько адресов).
4. `products` — товары каталога (артикул SKU, цена, остаток, гарантия).
5. `orders` — заказы покупателей.
6. `order_items` — позиции заказов (связь `M:N` между заказами и товарами).
7. `payments` — платежи по заказам.
8. `reviews` — отзывы покупателей на товары (связь `M:N` между клиентами и товарами).
9. `audit_log` — журнал аудита изменений цен товаров и статусов заказов.

### 1.3. Основные бизнес-процессы
1. **Оформление заказа:** регистрация клиента → выбор адреса → добавление товаров → проверка и резервирование остатка → расчёт суммы (`Новый`).
2. **Оплата и доставка:** выбор активного метода оплаты → проведение платежа → проверка суммы → статус `Оплачен` → `В сборке` → `Отправлен` (фиксация даты) → `Доставлен`.
3. **Отмена заказа:** перевод неоконченного заказа в статус `Отменен` → автоматический возврат товаров на склад.
4. **Публикация отзыва:** проверка наличия доставленного заказа с этим товаром → публикация оценки (1–5) и комментария.

### 1.4. Бизнес-правила (и их реализация в БД)
1. Email и телефон клиента уникальны и соответствуют формату (`UNIQUE`, `CHECK` regex).
2. Цена товара `> 0`, остаток `>= 0`, гарантия `0..120` мес. (`CHECK` в `products`).
3. Артикул товара (`sku`) уникален и состоит из `A-Z, 0-9, -` (`UNIQUE`, `CHECK`).
4. Количество в позиции заказа `> 0`, цена фиксации `> 0` (`CHECK` в `order_items`).
5. Один товар не дублируется разными строками в одном заказе (`UNIQUE (order_id, product_id)`).
6. Нельзя заказать больше остатка на складе или снять/добавить товар в закрытый заказ (триггер `BEFORE` на `order_items`).
7. При изменении позиций заказа автоматически корректируется остаток на складе и `total_amount` заказа (триггер `AFTER` на `order_items`).
8. При отмене заказа товары возвращаются на склад (триггер `AFTER UPDATE` на `orders`).
9. Отзыв можно оставить только на реально купленный и доставленный товар (триггер `BEFORE INSERT` на `reviews`).
10. Не более одного отзыва от клиента на товар, оценка `1..5` (`UNIQUE (product_id, customer_id)`, `CHECK`).
11. Дата отгрузки заказа не раньше даты создания (`CHECK (shipped_at IS NULL OR shipped_at >= created_at)`).
12. Нельзя оплатить отменённый заказ, отключённым методом или сверх остатка долга (функция `fn_register_payment` с `RAISE EXCEPTION`); смена цен и статусов логируется (триггеры аудита).

### 1.5. Ограничения целостности и границы системы
- **Целостность:** суррогатные ключи `SERIAL PRIMARY KEY`; `ON DELETE RESTRICT` для защиты истории продаж (клиенты, товары, заказы) и `ON DELETE CASCADE` для зависимых данных (`addresses`, `order_items`, `reviews`); типы `NUMERIC(12,2)` для денег, `TIMESTAMP` для дат.
- **Границы (не входит в проект):** приходные накладные от поставщиков, мультискладской учёт, гарантийный ремонт, интеграция с внешними платёжными шлюзами и API служб доставки, хранение изображений.

---

## 2. Моделирование и нормализация до 3НФ

### 2.1. ER-диаграмма и связи

| Связь | Тип | Кратность (мин..макс) | Реализация |
|---|---|---|---|
| `categories` — `products` | `1:N` | `(1..1) : (0..N)` | `FK category_id` в `products` |
| `brands` — `products` | `1:N` | `(1..1) : (0..N)` | `FK brand_id` в `products` |
| `customers` — `addresses` | `1:N` | `(1..1) : (0..N)` | `FK customer_id` в `addresses` |
| `customers` — `orders` | `1:N` | `(1..1) : (0..N)` | `FK customer_id` в `orders` |
| `addresses` — `orders` | `1:N` | `(1..1) : (0..N)` | `FK address_id` в `orders` |
| `order_statuses` — `orders` | `1:N` | `(1..1) : (0..N)` | `FK status_id` в `orders` |
| `orders` — `payments` | `1:N` | `(1..1) : (0..N)` | `FK order_id` в `payments` |
| `payment_methods` — `payments` | `1:N` | `(1..1) : (0..N)` | `FK method_id` в `payments` |
| `orders` — `products` | `M:N` | `(1..N) : (0..N)` | Ассоциативная таблица `order_items` |
| `customers` — `products` | `M:N` | `(0..N) : (0..N)` | Ассоциативная таблица `reviews` |

### 2.2. Логическая схема (12 отношений)
1. `categories (category_id [PK], category_name [UQ], description)`
2. `brands (brand_id [PK], brand_name [UQ], country)`
3. `order_statuses (status_id [PK], status_name [UQ], is_final)`
4. `payment_methods (method_id [PK], method_name [UQ], is_active)`
5. `customers (customer_id [PK], full_name, email [UQ], phone [UQ], birth_date, registered_at)`
6. `addresses (address_id [PK], customer_id [FK], city, street_address, apartment, is_default)`
7. `products (product_id [PK], sku [UQ], product_name, category_id [FK], brand_id [FK], price, stock_qty, warranty_months, is_active, created_at)`
8. `orders (order_id [PK], customer_id [FK], address_id [FK], status_id [FK], created_at, shipped_at, total_amount, comment)`
9. `order_items (order_item_id [PK], order_id [FK], product_id [FK], quantity, unit_price)`, `UQ(order_id, product_id)`
10. `payments (payment_id [PK], order_id [FK], method_id [FK], amount, paid_at, payment_status, transaction_ref [UQ])`
11. `reviews (review_id [PK], product_id [FK], customer_id [FK], rating, comment, created_at)`, `UQ(product_id, customer_id)`
12. `audit_log (log_id [PK], table_name, record_id, operation, old_value, new_value, changed_by, changed_at)`

### 2.3. Функциональные зависимости (ФЗ) и проверка 1НФ–3НФ

| Отношение | Ключ(и) | Функциональные зависимости |
|---|---|---|
| `categories` | `category_id`, `category_name` | `category_id → category_name, description` |
| `brands` | `brand_id`, `brand_name` | `brand_id → brand_name, country` |
| `order_statuses` | `status_id`, `status_name` | `status_id → status_name, is_final` |
| `payment_methods` | `method_id`, `method_name` | `method_id → method_name, is_active` |
| `customers` | `customer_id`, `email`, `phone` | `customer_id → full_name, email, phone, birth_date, registered_at` |
| `addresses` | `address_id` | `address_id → customer_id, city, street_address, apartment, is_default` |
| `products` | `product_id`, `sku` | `product_id → sku, product_name, category_id, brand_id, price, stock_qty, warranty_months, is_active, created_at` |
| `orders` | `order_id` | `order_id → customer_id, address_id, status_id, created_at, shipped_at, total_amount, comment` |
| `order_items` | `order_item_id`, `{order_id, product_id}` | `order_item_id → order_id, product_id, quantity, unit_price` |
| `payments` | `payment_id`, `transaction_ref` | `payment_id → order_id, method_id, amount, paid_at, payment_status, transaction_ref` |
| `reviews` | `review_id`, `{product_id, customer_id}` | `review_id → product_id, customer_id, rating, comment, created_at` |
| `audit_log` | `log_id` | `log_id → table_name, record_id, operation, old_value, new_value, changed_by, changed_at` |

- **1НФ:** все атрибуты атомарны (адрес разделён на поля, товары заказа вынесены в строки `order_items`), повторяющихся групп нет, у всех таблиц есть `PK`.
- **2НФ:** все неключевые атрибуты полностью зависят от ключа; частичных зависимостей от части составного ключа (в `order_items` и `reviews`) нет.
- **3НФ:** транзитивных зависимостей нет — справочники, адреса и клиенты вынесены в отдельные отношения, почтовый индекс не хранится (исключена связь `postal_code → city`). *Примечание:* `order_items.unit_price` — это историческая цена покупки (не зависит от текущей `products.price`); `orders.total_amount` — контролируемый триггером расчётный кэш.

### 2.4. Пример денормализованного отношения и декомпозиция
Исходная плоская таблица: `Orders_Flat (order_id, order_date, customer_name, customer_email, delivery_address, items_list, brand_country, status_name)`.
**Проблемы:** списки товаров в `items_list` и составной адрес (нарушение 1НФ), дублирование данных клиента и страны бренда (аномалии обновления/удаления/вставки).
**Декомпозиция:**
1. **К 1НФ:** разбиваем адрес на `city, street_address, apartment`, а товары выносим построчно с ключом `{order_id, product_sku}`.
2. **К 2НФ:** отделяем атрибуты заказа, атрибуты товара и связующую таблицу `order_items (order_id, product_id, quantity, unit_price)`.
3. **К 3НФ:** устраняем транзитивные зависимости (`order_id → customer_id → ФИО`, `product_id → brand_id → страна`), выделяя `customers`, `addresses`, `order_statuses`, `categories`, `brands`, `products`, `orders`.

---

## 3. Физическая модель

Физическая модель реализована в `sql/schema.sql` для **PostgreSQL**:
- использованы типы `NUMERIC(12,2)` для финансов, `TIMESTAMP`/`DATE` для дат, `BOOLEAN` для флагов;
- для повторяющихся значений созданы 4 справочника;
- настроено `ON DELETE RESTRICT` на исторических связях (`orders`, `products`, `customers`) и `ON DELETE CASCADE` на зависимых сущностях (`addresses`, `order_items`, `reviews`), `ON UPDATE CASCADE`;
- добавлены ограничения `NOT NULL`, `UNIQUE`, `DEFAULT`, `CHECK` (форматы email/телефона/SKU, диапазоны цен и остатков, порядок дат) и 7 B-Tree индексов на внешние ключи и `orders.created_at`.

---

## 4. Заполнение данными

Наполнение реализовано в `sql/data.sql` (`TRUNCATE ... RESTART IDENTITY CASCADE` + `INSERT` + PL/pgSQL-генератор за год). Предусмотрены граничные данные: `NULL` в `birth_date`, `shipped_at`, `comment`; 3 клиента без заказов; 3 товара без продаж (включая неактивный с нулевым остатком).

| Таблица | Строк | Таблица | Строк |
|---|---|---|---|
| `categories` | 8 | `products` | 40 |
| `brands` | 10 | `orders` | 120 |
| `order_statuses` | 6 | `order_items` | 240 |
| `payment_methods` | 5 | `payments` | 105 |
| `customers` | 35 | `reviews` | 41 |
| `addresses` | 50 | **ИТОГО ПО БД** | **661** |

---

## 5. Запросы

В `sql/queries.sql` реализовано **16 запросов**:
- `WHERE / ORDER BY / LIMIT` (№1);
- 2 запроса `INNER JOIN` по 3–6 таблицам (№2, №3);
- 2 запроса `LEFT JOIN` для поиска неликвидных товаров и клиентов без заказов (№4, №5);
- 2 запроса `GROUP BY + HAVING` по выручке категорий и рейтингу брендов (№6, №7);
- коррелированный скалярный подзапрос и предикаты `IN` / `EXISTS` (№8, №9);
- `WITH` (CTE) — помесячная выручка с нарастающим итогом (№10);
- оконные функции `DENSE_RANK()` и `SUM() OVER` — рейтинг и доля товаров в категории (№11);
- операция над множествами `EXCEPT` — покупатели с доставками без отзывов (№12);
- `CASE`, работа с датами и строками — сегментация клиентов (№13);
- представление `CREATE OR REPLACE VIEW v_product_catalog_summary` и выборка из него (№14, №15);
- аудит неотгруженных заказов и сверка баланса оплат (№16).

---

## 6. Пользовательские функции

Реализованы в `sql/functions.sql`:

| Функция | Тип | Параметры | Назначение |
|---|---|---|---|
| `fn_get_customer_discount_pct` | Скалярная | `p_customer_id INT` | Расчёт персональной скидки (0–10%) по сумме доставленных заказов |
| `fn_sales_report` | Табличная (`RETURNS TABLE`) | `p_date_from DATE, p_date_to DATE` | Сводка заказов, штук и выручки по категориям за период |
| `fn_register_payment` | Бизнес-операция | `p_order_id, p_method_id, p_amount, p_transaction_ref` | Проверка заказа, активности метода и остатка долга (`RAISE EXCEPTION`); смена статуса на «Оплачен» |

**Примеры вызова:**
- `SELECT customer_id, full_name, fn_get_customer_discount_pct(customer_id) FROM customers WHERE customer_id IN (1, 2, 3, 35);`
- `SELECT * FROM fn_sales_report('2024-05-01', '2025-06-01');`
- `SELECT fn_register_payment(1, 1, 119990.00, 'TXN-TEST-1');`

---

## 7. Триггеры и тестирование

Реализованы в `sql/triggers.sql` и проверены в `sql/tests.sql` (позитивные и негативные сценарии с перехватом `RAISE EXCEPTION`):

| Триггер | Таблица и событие | Выполняемая логика |
|---|---|---|
| `trg_before_order_item` | `order_items` (`BEFORE INSERT/UPDATE`) | Запрет правки закрытых заказов, неактивных товаров и превышения остатка |
| `trg_after_order_item` | `order_items` (`AFTER INSERT/UPDATE/DELETE`) | Списание/возврат остатка `stock_qty` и пересчёт `orders.total_amount` |
| `trg_before_insert_review` | `reviews` (`BEFORE INSERT`) | Запрет отзыва без реально доставленного заказа этого товара |
| `trg_after_update_order` | `orders` (`AFTER UPDATE`) | Возврат товаров на склад при отмене заказа + запись смены статуса в `audit_log` |
| `trg_audit_products` | `products` (`AFTER UPDATE/DELETE`) | Журналирование изменения цены и удаления товаров в `audit_log` |