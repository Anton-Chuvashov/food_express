-- Практическое задание 2. Студент: Чувашов А.А.

--Задание 2. Генератор тестовых данных (FOOD-102).
set search_path to chuvashov_food, public;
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