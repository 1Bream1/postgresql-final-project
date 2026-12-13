-- 04_checks.sql — CRUD, транзакции, проверка ограничений
-- Запускать после 01_schema.sql и 02_seed.sql.

-- ===== 1. ROLLBACK: INSERT / UPDATE / DELETE на тестовой записи =====
BEGIN;

INSERT INTO customers (full_name, email) VALUES ('Тест Тестов', 'test@example.com');
SELECT customer_id, full_name, email FROM customers WHERE email = 'test@example.com';   -- запись есть

UPDATE customers SET phone = '+77019999999' WHERE email = 'test@example.com';
SELECT full_name, phone FROM customers WHERE email = 'test@example.com';                -- телефон изменён

DELETE FROM customers WHERE email = 'test@example.com';
SELECT COUNT(*) AS found_inside_tx FROM customers WHERE email = 'test@example.com';     -- 0

ROLLBACK;

-- После отката ничего не изменилось (записи нет, как и до транзакции):
SELECT COUNT(*) AS found_after_rollback FROM customers WHERE email = 'test@example.com'; -- 0

-- ===== 2. COMMIT: допустимое изменение тестовых данных =====
SELECT COUNT(*) AS customers_before FROM customers;

BEGIN;
INSERT INTO customers (full_name, email, phone)
VALUES ('Коммит Тестов', 'commit@example.com', '+77018888888');
UPDATE customers SET phone = '+77017777777' WHERE email = 'commit@example.com';
COMMIT;

-- Изменения сохранены:
SELECT customer_id, full_name, email, phone FROM customers WHERE email = 'commit@example.com';
SELECT COUNT(*) AS customers_after FROM customers;

-- Очистка тестовой записи, чтобы данные остались исходными:
DELETE FROM customers WHERE email = 'commit@example.com';

-- Разница: ROLLBACK отменяет все изменения транзакции, COMMIT делает их постоянными.

-- ===== 3. Проверка ограничений (ошибочные команды закомментированы) =====
-- Запускайте по одной вручную и сохраняйте сообщение об ошибке в evidence/.

-- 3.1 Отрицательная цена билета -> нарушение CHECK (price >= 0)
-- INSERT INTO tickets (session_id, customer_id, seat_row, seat_number, price)
-- VALUES (1, 1, 1, 1, -100);

-- 3.2 Несуществующий внешний ключ (сеанс 999) -> нарушение FOREIGN KEY
-- INSERT INTO tickets (session_id, customer_id, seat_row, seat_number, price)
-- VALUES (999, 1, 1, 1, 1000);

-- 3.3 (дополнительно) Продажа уже занятого места -> нарушение UNIQUE
-- INSERT INTO tickets (session_id, customer_id, seat_row, seat_number, price)
-- VALUES (1, 2, 3, 5, 2500);
