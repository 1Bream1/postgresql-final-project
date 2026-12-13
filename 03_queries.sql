-- 03_queries.sql — 10 аналитических запросов для базы кинотеатра

-- Запрос 1. WHERE, BETWEEN, ORDER BY, LIMIT
-- Цель: 5 самых дорогих сеансов с базовой ценой билета от 2000 до 5000 тг.
SELECT session_id, movie_id, hall_id, starts_at, base_price
FROM sessions
WHERE base_price BETWEEN 2000 AND 5000
ORDER BY base_price DESC, starts_at
LIMIT 5;

-- Запрос 2. ILIKE, IN, DISTINCT
-- Цель: уникальные фильмы, в названии которых есть «о», из жанров с id 1, 2 и 4.
SELECT DISTINCT title AS movie_title, genre_id
FROM movies
WHERE title ILIKE '%о%'
  AND genre_id IN (1, 2, 4)
ORDER BY movie_title;

-- Запрос 3. IS NULL, CASE
-- Цель: показать, у каких фильмов заполнено описание.
SELECT title AS movie_title,
       CASE WHEN description IS NULL THEN 'описание отсутствует'
            ELSE 'описание заполнено'
       END AS description_status
FROM movies
ORDER BY description_status, movie_title;

-- Запрос 4. INNER JOIN (4 таблицы)
-- Цель: список билетов с названием фильма, залом, временем сеанса и именем покупателя.
SELECT t.ticket_id,
       c.full_name   AS customer_name,
       m.title       AS movie_title,
       h.name        AS hall_name,
       s.starts_at,
       t.seat_row,
       t.seat_number,
       t.price
FROM tickets t
INNER JOIN sessions  s ON s.session_id  = t.session_id
INNER JOIN movies    m ON m.movie_id    = s.movie_id
INNER JOIN halls     h ON h.hall_id     = s.hall_id
INNER JOIN customers c ON c.customer_id = t.customer_id
ORDER BY s.starts_at, t.seat_row, t.seat_number;

-- Запрос 5. LEFT JOIN
-- Цель: найти покупателей, которые не купили ни одного билета.
SELECT c.customer_id, c.full_name AS customer_name, c.email
FROM customers c
LEFT JOIN tickets t ON t.customer_id = c.customer_id
WHERE t.ticket_id IS NULL
ORDER BY c.customer_id;

-- Запрос 6. GROUP BY, COUNT, SUM, AVG
-- Цель: по каждому покупателю — число билетов, сумма покупок и средняя цена билета.
SELECT c.full_name AS customer_name,
       COUNT(t.ticket_id)        AS tickets_count,
       SUM(t.price)              AS total_spent,
       ROUND(AVG(t.price), 2)    AS avg_ticket_price
FROM customers c
JOIN tickets t ON t.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY total_spent DESC;

-- Запрос 7. GROUP BY, HAVING
-- Цель: сеансы, на которые продано 3 и более билетов.
SELECT s.session_id,
       m.title AS movie_title,
       s.starts_at,
       COUNT(t.ticket_id) AS tickets_sold
FROM sessions s
JOIN movies  m ON m.movie_id   = s.movie_id
JOIN tickets t ON t.session_id = s.session_id
GROUP BY s.session_id, m.title, s.starts_at
HAVING COUNT(t.ticket_id) >= 3
ORDER BY tickets_sold DESC, s.starts_at;

-- Запрос 8. Подзапрос
-- Цель: сеансы, базовая цена которых выше средней по всем сеансам.
SELECT session_id, movie_id, starts_at, base_price
FROM sessions
WHERE base_price > (SELECT AVG(base_price) FROM sessions)
ORDER BY base_price DESC;

-- Запрос 9. CTE (WITH)
-- Цель: выручка по жанрам и выбор жанров, чья выручка выше средней по жанрам.
WITH genre_revenue AS (
    SELECT g.name AS genre_name,
           SUM(t.price) AS revenue
    FROM tickets t
    JOIN sessions s ON s.session_id = t.session_id
    JOIN movies   m ON m.movie_id   = s.movie_id
    JOIN genres   g ON g.genre_id   = m.genre_id
    GROUP BY g.name
)
SELECT genre_name, revenue
FROM genre_revenue
WHERE revenue > (SELECT AVG(revenue) FROM genre_revenue)
ORDER BY revenue DESC;

-- Запрос 10. Оконная функция ROW_NUMBER, OVER, PARTITION BY
-- Цель: пронумеровать сеансы по цене внутри каждого зала (1 — самый дорогой).
SELECT h.name AS hall_name,
       s.session_id,
       s.starts_at,
       s.base_price,
       ROW_NUMBER() OVER (PARTITION BY s.hall_id ORDER BY s.base_price DESC) AS price_rank_in_hall
FROM sessions s
JOIN halls h ON h.hall_id = s.hall_id
ORDER BY h.name, price_rank_in_hall;
