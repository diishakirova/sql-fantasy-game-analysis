/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Шакирова Динара Гумеровна
 * Дата: 19.07.2025
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:
SELECT 
COUNT(u.id) AS total_users,
SUM(payer) AS paying_users,
ROUND (AVG(payer)::NUMERIC,4) AS paying_share
FROM fantasy.users u;

-- 1.2. Доля платящих пользователей в разрезе расы персонажа:
SELECT
u.race_id,  
r.race, 
COUNT(id) AS total_users,
SUM (payer) AS paying_users,
ROUND (AVG(payer)::NUMERIC,4) AS paying_share
FROM fantasy.users u
LEFT JOIN fantasy.race r ON u.race_id= r.race_id
GROUP BY u.race_id, r.race 
ORDER BY paying_share DESC;



-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
SELECT COUNT(transaction_id) AS total_transactions,
SUM (amount) AS total_revenue,
MIN (amount) AS min_amount,
MAX (amount) AS max_amount,
ROUND (AVG(amount):: NUMERIC,2) AS avg_amount,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amount) AS median_amount,
stddev(amount) AS stddev_amount
FROM fantasy.events e;

-- 2.2: Аномальные нулевые покупки:
--выведем кол-во покупок с аномальной нулевой стоимостью и их долю--
SELECT COUNT(*) AS zero_amount_purchases,
ROUND(COUNT(*)*100.0/(SELECT COUNT (*)FROM fantasy.events WHERE amount IS NOT NULL),2) AS zero_amount_share
FROM fantasy.events e 
WHERE amount=0;

--выведем кол-во купивших игоков и кол-во покупок--
SELECT
    e.item_code,
    i.game_items AS item_name,
    COUNT(*) AS total_purchases, -- сколько раз купили--
    COUNT(DISTINCT id) AS unique_buyers  -- сколько игроков купили--
FROM fantasy.events e
JOIN fantasy.items i ON e.item_code = i.item_code
WHERE e.amount = 0
GROUP BY e.item_code, i.game_items
ORDER BY total_purchases DESC;


-- 2.3: Популярные эпические предметы:
SELECT 
i.item_code,
i.game_items,
COUNT(*) AS item_purchases, --количество покупок предмета--
ROUND (COUNT(*)*100.0/SUM (COUNT(*))OVER(),2) AS purchase_share_percent,--доля среди всех покупок--
COUNT(DISTINCT e.id) AS unique_buyers,--уникальные игроки купившие этот предмет--
ROUND (COUNT(DISTINCT e.id)*100.0/(SELECT COUNT (DISTINCT id)
FROM fantasy.events
WHERE amount>0 AND item_code IS NOT NULL),2) AS buyer_share_percent
FROM fantasy.events e 
JOIN fantasy.items i ON e.item_code =i.item_code 
WHERE e.amount >0 
GROUP BY i.item_code, i.game_items
ORDER BY unique_buyers DESC;


-- Часть 2. Решение ad hoc-задачbи
-- Задача: Зависимость активности игроков от расы персонажа:
WITH
users_per_race AS (
  SELECT 
    u.race_id, 
    r.race,
    COUNT(id) AS total_users 
  FROM fantasy.users u
  LEFT JOIN fantasy.race r ON u.race_id = r.race_id
  GROUP BY u.race_id, r.race
),
--Игроки с покупками(ненулевыми) по расе--
buyers_per_race AS (
  SELECT 
    u.race_id,
    COUNT(DISTINCT u.id) AS buyers, --игроки с покупками--
    SUM(e.amount) AS total_spent, --сумма всех покупок--
    COUNT(e.transaction_id) AS total_purchases, --всего покупок--
    COUNT(DISTINCT CASE WHEN u.payer=1 THEN u.id END) AS paying_buyers --платящие игроки--
  FROM fantasy.events e
  JOIN fantasy.users u ON e.id = u.id
  WHERE e.amount > 0 --только оплаченные покупки--
  GROUP BY u.race_id
)
--Финальныйрасчет--
SELECT 
  u.race_id,
  u.race,
  u.total_users, --всего игроков--
  b.buyers, --игроки с покупками--
  ROUND((b.buyers*100.0/u.total_users)::NUMERIC,2) AS buyer_share_percent, --доля игроков с покупками--
  ROUND((b.paying_buyers*100.0/b.buyers)::NUMERIC,2) AS paying_share_among_buyers, --доля платящих--
  ROUND((b.total_purchases*1.0/b.buyers)::NUMERIC,2) AS avg_purchases_per_buyer, --среднее покупок на игрока--
  ROUND((b.total_spent*1.0/b.total_purchases)::NUMERIC,2) AS avg_amount_per_purchase, --средняя сумма покупки--
  ROUND((b.total_spent*1.0/b.buyers)::NUMERIC,2) AS avg_spent_per_buyer --средние затраты на игрока--
FROM users_per_race u
JOIN buyers_per_race b ON u.race_id = b.race_id
ORDER BY avg_spent_per_buyer DESC;



