-- Rossmann Retail Sales database schema (MySQL 8)
-- Run this file first, then load the data with src/load_to_mysql.py

CREATE DATABASE IF NOT EXISTS retail_sales_db;
USE retail_sales_db;

DROP TABLE IF EXISTS sales;
DROP TABLE IF EXISTS stores;

-- One row per store (from store.csv)
CREATE TABLE stores (
    store_id                     INT PRIMARY KEY,
    store_type                   CHAR(1)     NOT NULL,
    assortment                   CHAR(1)     NOT NULL,
    competition_distance         INT         NULL,
    competition_open_since_month TINYINT     NULL,
    competition_open_since_year  SMALLINT    NULL,
    promo2                       TINYINT(1)  NOT NULL,
    promo2_since_week            TINYINT     NULL,
    promo2_since_year            SMALLINT    NULL,
    promo_interval               VARCHAR(20) NULL
);

-- One row per store per day (from train.csv)
CREATE TABLE sales (
    store_id       INT        NOT NULL,
    sale_date      DATE       NOT NULL,
    day_of_week    TINYINT    NOT NULL,
    sales          INT        NOT NULL,
    customers      INT        NOT NULL,
    is_open        TINYINT(1) NOT NULL,
    promo          TINYINT(1) NOT NULL,
    state_holiday  CHAR(1)    NOT NULL,
    school_holiday TINYINT(1) NOT NULL,
    PRIMARY KEY (store_id, sale_date),
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    INDEX idx_sale_date (sale_date)
);
