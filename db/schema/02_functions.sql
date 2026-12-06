-- FOOD-102. Генератор тестовых данных.
set search_path to chuvashov_food, exts, public;
create or replace procedure insert_test_data(value int)
language plpgsql as $$
declare
    i int;
    v_client_id uuid;
    v_address_id uuid;
    v_rest_id uuid;
    v_courier_id uuid;
    v_order_id uuid;
    v_product_id uuid;
    v_cat_id uuid;
begin
    -- Адреса
    for i in 1..(value * 5) loop
        insert into address (street, house_number) 
        values ('Улица ' || i, i::text) returning address_id into v_address_id;
    end loop;

    -- Клиенты
    for i in 1..value loop
        insert into client (login, password, phone_number) 
        values ('client_' || i, md5(random()::text), '7900' || lpad(i::text, 7, '0'))
        returning client_id into v_client_id;
    end loop;

    -- Категории
    for i in 1..value loop
        insert into product_category (product_category_name) values ('Категория ' || i);
    end loop;

    -- Рестораны
    for i in 1..value loop
        select address_id into v_address_id from address order by street limit 1 offset (i - 1);
        
        insert into restaurant (restaurant_name, address_id, work_start, work_end, status)
        values ('Ресторан ' || i, v_address_id, '10:00', '22:00', 'активен')
        returning restaurant_id into v_rest_id;
    end loop;

    -- Курьеры
    for i in 1..value loop
        insert into courier (fio, phone_number, status, hire_date, coefficient)
        values ('Курьер ' || i, '7911' || lpad(i::text, 7, '0'), 'свободен', current_date, 0.1)
        returning courier_id into v_courier_id;
    end loop;

    -- Блюда
    for i in 1..(value * 5) loop
        select restaurant_id into v_rest_id from restaurant order by random() limit 1;
        select product_category_id into v_cat_id from product_category order by random() limit 1;
        
        insert into product (product_name, product_category_id, price, restaurant_id, status)
        values ('Блюдо ' || i, v_cat_id, 500, v_rest_id, 'доступно')
        returning product_id into v_product_id;
    end loop;

    -- Заказы
    for i in 1..(value * 5) loop
        select client_id into v_client_id from client order by random() limit 1;
        select address_id into v_address_id from address order by random() limit 1;
        select restaurant_id into v_rest_id from restaurant order by random() limit 1;
        select courier_id into v_courier_id from courier order by random() limit 1;
        select product_id into v_product_id from product order by random() limit 1;

        insert into "order" (client_id, address_id, restaurant_id, courier_id, order_timestamp, order_amount, commission, total_amount, status, pay_status)
        values (v_client_id, v_address_id, v_rest_id, v_courier_id, current_timestamp, 1000, 100, 1100, 'доставлен', 'оплачен')
        returning order_id into v_order_id;
        
        insert into order_structure (order_id, product_id, quantity) values (v_order_id, v_product_id, 2);
    end loop;
end;
$$;

-- FOOD-103. Удаление тестовых данных.
create or replace procedure erase_test_data()
language plpgsql as $$
begin
    truncate table review, payment, order_structure, "order", courier_pay, product, product_category, restaurant, courier, client_address, address, client cascade;
end;
$$;

-- FOOD-104. Процедура добавления блюда.
create or replace procedure add_product(
    p_name varchar,
    p_cat_id uuid,
    p_price numeric,
    p_rest_id uuid,
    p_status product_status,
    p_desc text default null,
    p_photo text default null
)
language plpgsql as $$
begin
    insert into product (product_name, product_category_id, price, restaurant_id, status, description, photo_url)
    values (p_name, p_cat_id, p_price, p_rest_id, p_status, p_desc, p_photo);
exception
    when foreign_key_violation then
        raise exception 'Ошибка: Указанный ресторан или категория не существуют.';
    when check_violation then
        raise exception 'Ошибка: Цена не может быть отрицательной.';
end;
$$;

-- FOOD-105. Триггер пересчёта рейтинга.
create or replace function rating_change() returns trigger
language plpgsql as $$
begin
    if tg_op = 'DELETE' then
        if old.entity_type = 'блюдо' then
            update product set rating = (select avg(rating) from review where entity_type = 'блюдо' and entity_id = old.entity_id) where product_id = old.entity_id;
        elsif old.entity_type = 'ресторан' then
            update restaurant set rating = (select avg(rating) from review where entity_type = 'ресторан' and entity_id = old.entity_id) where restaurant_id = old.entity_id;
        end if;
        return old;
    else
        if new.entity_type = 'блюдо' then
            update product set rating = (select avg(rating) from review where entity_type = 'блюдо' and entity_id = new.entity_id) where product_id = new.entity_id;
        elsif new.entity_type = 'ресторан' then
            update restaurant set rating = (select avg(rating) from review where entity_type = 'ресторан' and entity_id = new.entity_id) where restaurant_id = new.entity_id;
        end if;
        return new;
    end if;
end;
$$;

drop trigger if exists trg_rating_change on review;
create trigger trg_rating_change
after insert or update or delete on review
for each row execute function rating_change();