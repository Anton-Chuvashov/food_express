do $body$
declare
    v_client_id uuid;
    v_order_id uuid;
    v_order_id_2 uuid;
    v_product_id uuid;
    v_rating numeric;
begin
    -- 1. Берем ID
    select client_id into v_client_id from chuvashov_food.client limit 1;
    
    -- Проверка: если база пуста, останавливаем тест и пишем предупреждение
    if v_client_id is null then
        raise notice 'ОШИБКА: В таблице client нет данных! Сначала запустите insert_test_data(10).';
        return;
    end if;

    select order_id into v_order_id from chuvashov_food."order" limit 1;
    select order_id into v_order_id_2 from chuvashov_food."order" where order_id != v_order_id limit 1;
    select product_id into v_product_id from chuvashov_food.product limit 1;

    -- Очищаем старые отзывы на это блюдо
    delete from chuvashov_food.review where entity_id = v_product_id and entity_type = 'блюдо';

    -- 2. Вставляем ПЕРВЫЙ отзыв (рейтинг 5)
    insert into chuvashov_food.review (client_id, review_timestamp, entity_id, entity_type, order_id, rating)
    values (v_client_id, current_timestamp, v_product_id, 'блюдо', v_order_id, 5);

    -- 3. Проверяем триггер
    select rating into v_rating from chuvashov_food.product where product_id = v_product_id;
    raise notice 'Рейтинг после 1-го отзыва (5): %', v_rating;

    -- 4. Вставляем ВТОРОЙ отзыв (рейтинг 3)
    if v_order_id_2 is not null then
        insert into chuvashov_food.review (client_id, review_timestamp, entity_id, entity_type, order_id, rating)
        values (v_client_id, current_timestamp, v_product_id, 'блюдо', v_order_id_2, 3);

        -- 5. Снова проверяем
        select rating into v_rating from chuvashov_food.product where product_id = v_product_id;
        raise notice 'Рейтинг после 2-х отзывов (5 и 3, ожидаем 4.00): %', v_rating;
    else
        raise notice 'В базе только один заказ, второй отзыв не добавлен.';
    end if;
end $body$;