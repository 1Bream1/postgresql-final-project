-- 05_indexes.sql — индексы и анализ планов
-- ЗАПУСКАТЬ ТОЛЬКО В ТЕСТОВОЙ КОПИИ БАЗЫ (не в основной!):
--   createdb cinema_test
--   pg_restore -d cinema_test backup.dump     (или: createdb -T cinema cinema_test)
--   psql -d cinema_test -f 05_indexes.sql

-- ===== Шаг 0. Чистый старт (чтобы файл можно было запускать повторно) =====
DROP INDEX IF EXISTS idx_tickets_customer_id;
DROP INDEX IF EXISTS idx_sessions_movie_id;
DELETE FROM tickets  WHERE session_id > 15;
DELETE FROM sessions WHERE session_id > 15;
DELETE FROM customers WHERE customer_id > 12;

-- ===== Шаг 1. Увеличение объёма данных (>= 10 000 строк в tickets) =====
-- 2000 дополнительных покупателей
INSERT INTO customers (full_name, email)
SELECT 'Покупатель ' || g, 'user' || g || '@example.com'
FROM generate_series(1, 2000) AS g;

-- 1200 дополнительных сеансов (hall_id и время подобраны так, чтобы не нарушить UNIQUE (hall_id, starts_at))
INSERT INTO sessions (movie_id, hall_id, starts_at, base_price)
SELECT 1 + (g % 9),
       1 + (g % 4),
       TIMESTAMP '2027-01-01 10:00' + g * INTERVAL '1 hour',
       1500 + (g % 5) * 500
FROM generate_series(1, 1200) AS g;

-- по 10 билетов на каждый новый сеанс (2 ряда по 5 мест) = 12 000 билетов
-- c нумерует покупателей 1..N, чтобы не зависеть от значений идентификаторов
INSERT INTO tickets (session_id, customer_id, seat_row, seat_number, price, status, purchased_at)
WITH c AS (
    SELECT customer_id, ROW_NUMBER() OVER (ORDER BY customer_id) AS rn
    FROM customers
)
SELECT s.session_id,
       c.customer_id,
       1 + (seat.n - 1) / 5,
       1 + (seat.n - 1) % 5,
       s.base_price,
       'paid',
       s.starts_at - INTERVAL '2 days'
FROM sessions s
CROSS JOIN generate_series(1, 10) AS seat(n)
JOIN c ON c.rn = 13 + ((s.session_id * 7 + seat.n * 131) % 2000)   -- «случайный» из новых покупателей
WHERE s.session_id > 15;

SELECT COUNT(*) AS tickets_total FROM tickets;

-- ===== Шаг 2. План ДО индексов =====
-- Запрос эксперимента: билеты одного покупателя с названиями фильмов
ANALYZE;
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ticket_id, m.title AS movie_title, s.starts_at, t.price
FROM tickets t
JOIN sessions s ON s.session_id = t.session_id
JOIN movies   m ON m.movie_id   = s.movie_id
WHERE t.customer_id = 777;

-- ===== Шаг 3. Создание двух B-tree индексов =====
-- customer_id в tickets: частый фильтр и соединение с customers (PK это поле не покрывает)
CREATE INDEX idx_tickets_customer_id ON tickets (customer_id);
-- movie_id в sessions: частое соединение sessions -> movies и фильтр «сеансы фильма»
CREATE INDEX idx_sessions_movie_id ON sessions (movie_id);
-- (session_id в tickets отдельно не индексируем: его уже покрывает UNIQUE (session_id, seat_row, seat_number))

-- ===== Шаг 4. План ПОСЛЕ индексов (те же данные) =====
ANALYZE;
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ticket_id, m.title AS movie_title, s.starts_at, t.price
FROM tickets t
JOIN sessions s ON s.session_id = t.session_id
JOIN movies   m ON m.movie_id   = s.movie_id
WHERE t.customer_id = 777;
