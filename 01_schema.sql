-- 01_schema.sql — База данных кинотеатра (PostgreSQL)
-- Порядок: сначала родительские таблицы, затем зависимые.

DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS sessions;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS movies;
DROP TABLE IF EXISTS halls;
DROP TABLE IF EXISTS genres;

-- Жанры фильмов (справочник)
CREATE TABLE genres (
    genre_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       varchar(50) NOT NULL UNIQUE
);

-- Фильмы
CREATE TABLE movies (
    movie_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    genre_id      integer NOT NULL REFERENCES genres (genre_id),
    title         varchar(150) NOT NULL,
    description   text,                                   -- может быть NULL
    duration_min  integer NOT NULL CHECK (duration_min > 0),
    release_year  integer NOT NULL CHECK (release_year BETWEEN 1950 AND 2100),
    age_rating    varchar(3) NOT NULL DEFAULT '12+'
                  CHECK (age_rating IN ('0+', '6+', '12+', '16+', '18+')),
    is_active     boolean NOT NULL DEFAULT true           -- идёт ли в прокате
);

-- Залы
CREATE TABLE halls (
    hall_id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name            varchar(50) NOT NULL UNIQUE,
    seat_rows       integer NOT NULL CHECK (seat_rows > 0),
    seats_per_row   integer NOT NULL CHECK (seats_per_row > 0)
);

-- Сеансы (показ фильма в зале в определённое время)
CREATE TABLE sessions (
    session_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    movie_id     integer NOT NULL REFERENCES movies (movie_id),
    hall_id      integer NOT NULL REFERENCES halls (hall_id),
    starts_at    timestamp NOT NULL,
    base_price   numeric(8, 2) NOT NULL CHECK (base_price > 0),
    UNIQUE (hall_id, starts_at)                           -- в зале один сеанс в одно время
);

-- Покупатели
CREATE TABLE customers (
    customer_id   integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name     varchar(100) NOT NULL,
    email         varchar(100) NOT NULL UNIQUE,
    phone         varchar(20),                            -- может быть NULL
    registered_at date NOT NULL DEFAULT CURRENT_DATE
);

-- Билеты (главная таблица операций)
CREATE TABLE tickets (
    ticket_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_id    integer NOT NULL REFERENCES sessions (session_id),
    customer_id   integer REFERENCES customers (customer_id),  -- NULL = покупка в кассе без регистрации
    seat_row      integer NOT NULL CHECK (seat_row > 0),
    seat_number   integer NOT NULL CHECK (seat_number > 0),
    price         numeric(8, 2) NOT NULL CHECK (price >= 0),
    status        varchar(10) NOT NULL DEFAULT 'paid'
                  CHECK (status IN ('booked', 'paid', 'used')),
    purchased_at  timestamp NOT NULL DEFAULT now(),
    UNIQUE (session_id, seat_row, seat_number)            -- одно место на сеанс продаётся один раз
);
