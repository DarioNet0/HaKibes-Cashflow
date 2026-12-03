-- raw landing tables, loaded by scripts/load (truncate + insert)
-- column names match the csv headers written by scripts/generate

create table if not exists bronze.expenses (
    expense_id      varchar(40),
    competence_date date,
    payment_date    date,
    category        varchar(100),
    subcategory     varchar(100),
    statement_group varchar(50),
    supplier_name   varchar(150),
    supplier_cnpj   varchar(30),
    payment_method  varchar(30),
    amount          numeric(12, 2),
    status          varchar(20)
);

create table if not exists bronze.revenue (
    sale_id        varchar(40),
    sale_date      date,
    customer_id    varchar(40),
    customer_type  varchar(30),
    customer_name  varchar(150),
    document       varchar(30),
    phone          varchar(30),
    email          varchar(150),
    address        varchar(250),
    sale_category  varchar(50),
    product        varchar(50),
    unit_price     numeric(12, 2),
    quantity       int,
    payment_method varchar(30),
    sale_amount    numeric(12, 2)
);
