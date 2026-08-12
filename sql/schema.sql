-- AI Customer Support Analytics
-- Database schema
--
-- Run this file first, then load the CSV files from data/processed/
-- into the tables in this order:
-- customers, products, orders, refunds, shipments, chatbot

DROP TABLE IF EXISTS chatbot;
DROP TABLE IF EXISTS shipments;
DROP TABLE IF EXISTS refunds;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;


CREATE TABLE customers
(
    customer_id             character varying(20) PRIMARY KEY,
    first_name              character varying(100),
    last_name               character varying(100),
    gender                  character varying(20),
    birth_date              date,
    join_date               date,
    country                 character varying(100),
    city                    character varying(100),
    email                   character varying(150),
    phone                   character varying(50),
    preferred_language      character varying(20),
    customer_segment        character varying(50),
    marketing_opt_in        boolean,
    is_active               boolean,
    churned                 boolean,
    churn_date              date,
    customer_lifetime_value numeric(12,2)
);


CREATE TABLE products
(
    product_id            character varying(20) PRIMARY KEY,
    category              character varying(100),
    brand                 character varying(100),
    product_name          character varying(150),
    supplier              character varying(50),
    price                 numeric(12,2),
    cost                  numeric(12,2),
    profit_margin         numeric(5,2),
    rating                numeric(3,1),
    release_date          date,
    defect_rate           numeric(5,2),
    complaint_probability numeric(5,2),
    refund_probability    numeric(5,2),
    popularity_score      numeric(10,2)
);


CREATE TABLE orders
(
    order_id       character varying(20) PRIMARY KEY,
    customer_id    character varying(20) REFERENCES customers(customer_id),
    product_id     character varying(20) REFERENCES products(product_id),
    order_date     date,
    quantity       integer,
    unit_price     numeric(12,2),
    discount       numeric(5,2),
    final_amount   numeric(12,2),
    payment_method character varying(50),
    delivery_days  integer,
    order_status   character varying(50),
    returned       boolean
);


CREATE TABLE refunds
(
    refund_id     character varying(20) PRIMARY KEY,
    order_id      character varying(20) REFERENCES orders(order_id),
    reason        character varying(100),
    refund_amount numeric(12,2),
    refund_date   date
);


CREATE TABLE shipments
(
    shipment_id     character varying(20) PRIMARY KEY,
    order_id        character varying(20) REFERENCES orders(order_id),
    carrier         character varying(100),
    warehouse       character varying(100),
    shipping_date   date,
    delivery_date   date,
    delay_days      integer,
    damaged         boolean,
    delivery_status character varying(50)
);


CREATE TABLE chatbot
(
    chat_id               character varying(20) PRIMARY KEY,
    customer_id           character varying(20) REFERENCES customers(customer_id),
    order_id              character varying(20) REFERENCES orders(order_id),
    "timestamp"           timestamp without time zone,
    message               text,
    intent                character varying(100),
    product_category      character varying(100),
    sentiment             character varying(50),
    resolved              boolean,
    agent_transfer        boolean,
    response_time_seconds integer
);