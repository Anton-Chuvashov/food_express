-- FOOD-109. Создание пользователя inspector и выдача прав
drop owned by inspector;
drop role if exists inspector;

create user inspector with password 'NetoSQL2025';

grant all privileges on schema chuvashov_food to inspector;
grant usage on schema exts to inspector;

grant all privileges on all tables in schema chuvashov_food to inspector;
grant all privileges on all sequences in schema chuvashov_food to inspector;
grant execute on all functions in schema chuvashov_food to inspector;
grant execute on all procedures in schema chuvashov_food to inspector;

alter default privileges in schema chuvashov_food grant all on tables to inspector;
alter default privileges in schema chuvashov_food grant all on sequences to inspector;
alter default privileges in schema chuvashov_food grant execute on functions to inspector;