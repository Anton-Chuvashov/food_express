-- Практическое задание 2. Студент: Чувашов А.А.

-- FOOD-101. Создание схемы, типов и таблиц.
drop schema if exists chuvashov_food cascade;
create schema chuvashov_food;
set search_path to chuvashov_food, exts, public;

create extension if not exists "uuid-ossp";

-- Создание Enum-типов
create type restaurant_status as enum ('активен', 'неактивен');
create type product_status as enum ('доступно', 'нет_в_наличии', 'архив');
create type courier_status as enum ('свободен', 'занят', 'на_доставке', 'уволен');
create type order_status as enum ('создан', 'готовится', 'в_доставке', 'доставлен', 'отменён');
create type pay_status as enum ('ожидает', 'оплачен', 'ошибка');
create type payment_status as enum ('успех', 'ошибка', 'в_обработке');
create type payment_type as enum ('карта', 'наличные', 'безнал');
create type entity_type as enum ('блюдо', 'ресторан', 'заказ');

-- Создание таблиц
create table client (
    client_id uuid primary key default uuid_generate_v4(),
    login varchar(50) unique not null,
    password varchar(32) not null,
    phone_number char(11) unique not null
);

create table address (
    address_id uuid primary key default uuid_generate_v4(),
    street varchar(100) not null,
    house_number varchar(20) not null,
    apartment_office varchar(20) null
);

create table client_address (
    client_id uuid references client(client_id) on delete cascade,
    address_id uuid references address(address_id) on delete cascade,
    primary key (client_id, address_id)
);

create table restaurant (
    restaurant_id uuid primary key default uuid_generate_v4(),
    restaurant_name varchar(100) not null,
    address_id uuid unique not null references address(address_id),
    description text,
    work_start time not null,
    work_end time not null,
    company_details text,
    rating numeric(3,2) default null,
    status restaurant_status not null
);

create table courier (
    courier_id uuid primary key default uuid_generate_v4(),
    fio varchar(150) not null,
    phone_number char(11) unique not null,
    status courier_status not null,
    hire_date date not null,
    dismissal_date date null,
    coefficient numeric(3,2) not null check (coefficient between 0.1 and 0.5)
);

create table courier_pay (
    year int,
    month int check (month between 1 and 12),
    courier_id uuid references courier(courier_id) on delete cascade,
    amount numeric(10,2) not null,
    coefficient_used numeric(3,2) not null,
    primary key (year, month, courier_id)
);

create table product_category (
    product_category_id uuid primary key default uuid_generate_v4(),
    product_category_name varchar(100) not null
);

create table product (
    product_id uuid primary key default uuid_generate_v4(),
    product_name varchar(100) not null,
    product_category_id uuid references product_category(product_category_id) not null,
    price numeric(10,2) not null check (price >= 0),
    restaurant_id uuid references restaurant(restaurant_id) not null,
    photo_url text null,
    rating numeric(3,2) default null,
    status product_status not null,
    description text
);

create table "order" (
    order_id uuid primary key default uuid_generate_v4(),
    courier_id uuid references courier(courier_id) null,
    client_id uuid references client(client_id) not null,
    address_id uuid references address(address_id) not null,
    restaurant_id uuid references restaurant(restaurant_id) not null,
    order_timestamp timestamp not null,
    delivery_timestamp timestamp null,
    order_amount numeric(10,2) not null,
    commission numeric(10,2) not null,
    total_amount numeric(10,2) not null check (total_amount >= 1000),
    status order_status not null,
    pay_status pay_status not null,
    description text
);

create table payment (
    payment_id uuid primary key default uuid_generate_v4(),
    order_id uuid references "order"(order_id) not null,
    payment_type payment_type not null,
    amount numeric(10,2) not null,
    transaction_id varchar(100) unique not null,
    transaction_timestamp timestamp not null,
    status payment_status not null
);

create table order_structure (
    order_id uuid references "order"(order_id) on delete cascade,
    product_id uuid references product(product_id) not null,
    quantity numeric(10,2) not null check (quantity > 0),
    primary key (order_id, product_id)
);

create table review (
    review_id uuid primary key default uuid_generate_v4(),
    client_id uuid references client(client_id) not null,
    review_timestamp timestamp not null,
    entity_id uuid not null,
    entity_type entity_type not null,
    order_id uuid references "order"(order_id) not null,
    description text,
    photo_url text null,
    rating numeric(2,1) not null check (rating between 1 and 5)
);