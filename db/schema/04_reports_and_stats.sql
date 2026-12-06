set search_path to chuvashov_food, exts, public;

-- FOOD-106. Статистика по ресторанам
create or replace function get_statistic()
returns table (
    restaurant_name varchar, 
    best_product_name varchar, 
    total_amount numeric, 
    avg_amount numeric, 
    best_user varchar
)
language plpgsql as $$
#variable_conflict use_column
begin
    return query
    with delivered_orders as (
        select order_id, restaurant_id, client_id, total_amount
        from "order"
        where status = 'доставлен'
    ),
    prod_stats as (
        select p.restaurant_id, p.product_name, sum(os.quantity) as qty
        from product p
        join order_structure os on os.product_id = p.product_id
        join delivered_orders do2 on do2.order_id = os.order_id
        group by p.restaurant_id, p.product_name
    ),
    best_prod as (
        select distinct on (restaurant_id) restaurant_id, product_name
        from prod_stats
        order by restaurant_id, qty desc, random()
    ),
    user_stats as (
        select do2.restaurant_id, c.login, count(*) as order_count
        from delivered_orders do2
        join client c on c.client_id = do2.client_id
        group by do2.restaurant_id, c.login
    ),
    best_usr as (
        select distinct on (restaurant_id) restaurant_id, login
        from user_stats
        order by restaurant_id, order_count desc, random()
    )
    select 
        r.restaurant_name, 
        bp.product_name, 
        coalesce(sum(do2.total_amount), 0) as total_amount, 
        coalesce(avg(do2.total_amount), 0) as avg_amount, 
        bu.login
    from restaurant r
    left join delivered_orders do2 on r.restaurant_id = do2.restaurant_id
    left join best_prod bp on r.restaurant_id = bp.restaurant_id
    left join best_usr bu on r.restaurant_id = bu.restaurant_id
    group by r.restaurant_name, bp.product_name, bu.login;
end;
$$;

-- FOOD-107. Зарплата курьеров
create or replace procedure courier_salary()
language plpgsql as $$
declare
    r record;
    v_cnt int;
    v_new_coef numeric;
    v_salary numeric;
    v_month int := extract(month from current_date);
    v_year int := extract(year from current_date);
begin
    for r in select * from courier loop
        -- Считаем доставки за текущий месяц
        select count(*) into v_cnt
        from "order"
        where courier_id = r.courier_id
          and status = 'доставлен'
          and extract(month from order_timestamp) = v_month
          and extract(year from order_timestamp) = v_year;

        -- Считаем зарплату за текущий месяц
        select coalesce(sum(commission), 0) * r.coefficient into v_salary
        from "order"
        where courier_id = r.courier_id
          and status = 'доставлен'
          and extract(month from order_timestamp) = v_month
          and extract(year from order_timestamp) = v_year;

        -- Записываем в courier_pay (если запись есть - обновляем)
        insert into courier_pay (year, month, courier_id, amount, coefficient_used)
        values (v_year, v_month, r.courier_id, v_salary, r.coefficient)
        on conflict (year, month, courier_id) do update
        set amount = excluded.amount, coefficient_used = excluded.coefficient_used;

        -- Определяем новый коэффициент и обновляем только работающих
        if r.status != 'уволен' then
            if v_cnt <= 150 then v_new_coef := 0.1;
            elsif v_cnt <= 250 then v_new_coef := 0.2;
            elsif v_cnt <= 500 then v_new_coef := 0.3;
            else v_new_coef := 0.5;
            end if;

            update courier set coefficient = v_new_coef where courier_id = r.courier_id;
        end if;
    end loop;
end;
$$;

-- FOOD-108. Отчет "Сколько денег"
create or replace view how_much_money as
with recursive months as (
    select date_trunc('month', min(order_timestamp))::date as m 
    from "order" 
    where status = 'доставлен'
    union all
    select (m + interval '1 month')::date 
    from months 
    where m < (select max(date_trunc('month', order_timestamp))::date from "order" where status = 'доставлен')
),
order_stats as (
    select date_trunc('month', order_timestamp)::date as m,
           sum(order_amount) as sum_no_comm,
           sum(total_amount) as sum_with_comm
    from "order"
    where status = 'доставлен'
    group by 1
),
pay_stats as (
    select make_date(year, month, 1) as m, sum(amount) as c_pay
    from courier_pay
    group by 1
)
select 
    to_char(mo.m, 'YYYY-MM') as year_month,
    coalesce(os.sum_no_comm, 0) as sum_no_commission,
    coalesce(os.sum_with_comm, 0) as sum_with_commission,
    coalesce(os.sum_with_comm, 0) - coalesce(os.sum_no_comm, 0) as commission,
    lag(coalesce(os.sum_with_comm, 0) - coalesce(os.sum_no_comm, 0)) over (order by mo.m) as prev_commission,
    (coalesce(os.sum_with_comm, 0) - coalesce(os.sum_no_comm, 0)) - lag(coalesce(os.sum_with_comm, 0) - coalesce(os.sum_no_comm, 0)) over (order by mo.m) as commission_diff,
    coalesce(ps.c_pay, 0) as courier_pay,
    (coalesce(os.sum_with_comm, 0) - coalesce(os.sum_no_comm, 0)) - coalesce(ps.c_pay, 0) as net_profit
from months mo
left join order_stats os on os.m = mo.m
left join pay_stats ps on ps.m = mo.m;