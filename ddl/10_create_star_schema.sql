-- 10_create_star_schema.sql | MetroEats Milestone 3: DDL for the star schema (PostgreSQL)
-- Surrogate keys (_key) are integers; natural keys keep the source ID. SCD2 dimensions carry
-- effective_date / expiration_date (exclusive upper bound, 9999-12-31 = open) / is_current.
DROP SCHEMA IF EXISTS star CASCADE;
CREATE SCHEMA star;

CREATE TABLE star.dim_date (
    date_key            INT          PRIMARY KEY,           -- yyyymmdd
    full_date           DATE         NOT NULL,
    year_number         SMALLINT     NOT NULL,
    quarter_number      SMALLINT     NOT NULL,
    month_number        SMALLINT     NOT NULL,
    month_name          VARCHAR(10)  NOT NULL,
    month_start         DATE         NOT NULL,
    day_of_month        SMALLINT     NOT NULL,
    day_of_week_number  SMALLINT     NOT NULL,              -- 1 = Monday ... 7 = Sunday
    day_of_week_name    VARCHAR(10)  NOT NULL,
    is_weekend          BOOLEAN      NOT NULL,
    is_partial_month    BOOLEAN      NOT NULL               -- month not fully covered by the data
);

CREATE TABLE star.dim_customer (
    customer_key         INT          PRIMARY KEY,           -- surrogate key
    customer_natural_key INT          NOT NULL,              -- original customer_id
    first_name           VARCHAR(50)  NOT NULL,
    last_name            VARCHAR(50)  NOT NULL,
    customer_name        VARCHAR(101) NOT NULL,
    email                VARCHAR(120),                       -- 10% missing in the source
    phone                VARCHAR(20),
    zip                  VARCHAR(10)  NOT NULL,
    city                 VARCHAR(60)  NOT NULL,
    state                CHAR(2)      NOT NULL,
    loyalty_tier         VARCHAR(10)  NOT NULL CHECK (loyalty_tier IN ('Bronze','Silver','Gold')),
    signup_date          DATE         NOT NULL,
    effective_date       DATE         NOT NULL,
    expiration_date      DATE         NOT NULL DEFAULT '9999-12-31',
    is_current           CHAR(1)      NOT NULL DEFAULT 'Y' CHECK (is_current IN ('Y','N'))
);

CREATE TABLE star.dim_restaurant (
    restaurant_key         INT          PRIMARY KEY,
    restaurant_natural_key INT          NOT NULL,
    restaurant_name        VARCHAR(100) NOT NULL,
    cuisine                VARCHAR(40)  NOT NULL,
    zip                    VARCHAR(10)  NOT NULL,
    city                   VARCHAR(60)  NOT NULL,
    state                  CHAR(2)      NOT NULL,
    commission_rate        NUMERIC(4,2) NOT NULL CHECK (commission_rate BETWEEN 0 AND 1),
    is_active              BOOLEAN      NOT NULL,
    effective_date         DATE         NOT NULL,
    expiration_date        DATE         NOT NULL DEFAULT '9999-12-31',
    is_current             CHAR(1)      NOT NULL DEFAULT 'Y' CHECK (is_current IN ('Y','N'))
);

CREATE TABLE star.dim_driver (
    driver_key         INT          PRIMARY KEY,
    driver_natural_key INT          NOT NULL,
    driver_name        VARCHAR(100) NOT NULL,
    vehicle_type       VARCHAR(20)  NOT NULL,
    region             VARCHAR(20)  NOT NULL,
    hire_date          DATE         NOT NULL,
    status             VARCHAR(20)  NOT NULL CHECK (status IN ('Active','Inactive')),
    effective_date     DATE         NOT NULL,
    expiration_date    DATE         NOT NULL DEFAULT '9999-12-31',
    is_current         CHAR(1)      NOT NULL DEFAULT 'Y' CHECK (is_current IN ('Y','N'))
);

CREATE TABLE star.dim_item (                                 -- Type 1: no history kept
    item_key          INT          PRIMARY KEY,
    item_natural_key  INT          NOT NULL UNIQUE,
    item_name         VARCHAR(100) NOT NULL,
    item_category     VARCHAR(40)  NOT NULL
                      CHECK (item_category IN ('Appetizer','Entree','Side','Dessert','Drink')),
    list_price        NUMERIC(8,2) NOT NULL CHECK (list_price > 0)
);

-- Grain: one row per order (order-level measure: tip)
CREATE TABLE star.fct_order (
    order_id           INT          PRIMARY KEY,
    date_key           INT          NOT NULL REFERENCES star.dim_date (date_key),
    customer_key       INT          NOT NULL REFERENCES star.dim_customer (customer_key),
    restaurant_key     INT          NOT NULL REFERENCES star.dim_restaurant (restaurant_key),
    driver_key         INT          NOT NULL REFERENCES star.dim_driver (driver_key),
    order_status       VARCHAR(20)  NOT NULL CHECK (order_status IN ('delivered','cancelled')),
    payment_method     VARCHAR(20)  NOT NULL CHECK (payment_method IN ('card','paypal','apple_pay')),
    line_count         INT          NOT NULL,
    gross_amount       NUMERIC(12,2) NOT NULL,
    discount_amount    NUMERIC(12,2) NOT NULL,
    net_amount         NUMERIC(12,2) NOT NULL,
    tip_amount         NUMERIC(8,2)  NOT NULL DEFAULT 0 CHECK (tip_amount >= 0),
    tip_was_recorded   BOOLEAN      NOT NULL,
    outlier_line_count INT          NOT NULL DEFAULT 0
);

-- Grain: one row per order line item (order_id + line_no)
CREATE TABLE star.fct_order_line (
    order_id            INT          NOT NULL REFERENCES star.fct_order (order_id),
    line_no             SMALLINT     NOT NULL,
    date_key            INT          NOT NULL REFERENCES star.dim_date (date_key),
    customer_key        INT          NOT NULL REFERENCES star.dim_customer (customer_key),
    restaurant_key      INT          NOT NULL REFERENCES star.dim_restaurant (restaurant_key),
    driver_key          INT          NOT NULL REFERENCES star.dim_driver (driver_key),
    item_key            INT          NOT NULL REFERENCES star.dim_item (item_key),
    order_status        VARCHAR(20)  NOT NULL CHECK (order_status IN ('delivered','cancelled')),
    payment_method      VARCHAR(20)  NOT NULL,
    quantity            INT          NOT NULL CHECK (quantity > 0),      -- additive
    unit_price          NUMERIC(8,2) NOT NULL,                           -- non-additive (a rate)
    gross_amount        NUMERIC(12,2) NOT NULL,                          -- additive
    discount_amount     NUMERIC(12,2) NOT NULL DEFAULT 0,                -- additive
    net_amount          NUMERIC(12,2) NOT NULL,                          -- additive
    discount_was_null   BOOLEAN      NOT NULL,
    is_quantity_outlier BOOLEAN      NOT NULL,
    PRIMARY KEY (order_id, line_no)
);

CREATE INDEX ix_fct_order_line_date       ON star.fct_order_line (date_key);
CREATE INDEX ix_fct_order_line_customer   ON star.fct_order_line (customer_key);
CREATE INDEX ix_fct_order_line_restaurant ON star.fct_order_line (restaurant_key);
CREATE INDEX ix_fct_order_line_item       ON star.fct_order_line (item_key);
