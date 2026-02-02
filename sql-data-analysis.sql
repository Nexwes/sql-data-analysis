/* Анализ базы данных StackOverflow - сервиса вопросов и ответов о программировании. Данные за 2008 год и ранее.
Описание данных:
Таблица stackoverflow.badges - хранит информацию о значках, которые присуждаются за разные достижения.
Таблица stackoverflow.post_types - содержит информацию о типе постов(Question и Answer).
Таблица stackoverflow.posts - содержит информацию о постах.
Таблица stackoverflow.users - содержит информацию о пользователях.
Таблица stackoverflow.vote_types - содержит информацию о типах голосов. Голос — это метка, которую пользователи ставят посту.
Таблица stackoverflow.votes - содержит информацию о голосах за посты.
*/

-- Задание 1. Вывод общей суммы просмотров у постов, опубликованных в каждый месяц 2008 года.

SELECT DISTINCT DATE_TRUNC('month', creation_date)::date as date,
       SUM(views_count) AS total_views
       FROM stackoverflow.posts 
WHERE EXTRACT(YEAR FROM creation_date::date) = 2008

GROUP BY date
ORDER BY total_views DESC;
-- Выявила повышенную активность в сентябре и октябре, что можно связать с началом учебного года.

-- Задание 2. Вывод имён самых активных пользователей, которые в первый месяц после регистрации в сумме по имени дали более 100 ответов.
-- Для каждого имени выводим количество уникальных user_id

SELECT
  use.display_name,
  COUNT(DISTINCT user_id) AS cnt
FROM
  stackoverflow.users AS use
  JOIN stackoverflow.posts AS pos ON use.id = pos.user_id
WHERE
  post_type_id = 2
  AND DATE_TRUNC('day', pos.creation_date) >= DATE_TRUNC('day', use.creation_date)
  AND DATE_TRUNC('day', pos.creation_date) <= DATE_TRUNC('day', use.creation_date) + INTERVAL '1 month'
GROUP BY
  use.display_name
HAVING
  COUNT(pos.id) > 100
ORDER BY
  use.display_name
  
-- Задание 3. Вывод количества постов за 2008 год по месяцам. Оставляем только посты от пользователей, зарегестрированных в сентябре 2008
-- и которые сделали минимум 1 пост в декабре того же года.
  
SELECT
  DATE_TRUNC('month', pos.creation_date)::date,
  COUNT(pos.id)
FROM
  stackoverflow.users AS use
  JOIN stackoverflow.posts AS pos ON use.id = pos.user_id
WHERE
  use.id IN (
    SELECT DISTINCT
      use.id
    FROM
      stackoverflow.users AS use
      JOIN stackoverflow.posts AS pos ON use.id = pos.user_id
    WHERE
      use.creation_date::date BETWEEN '2008-09-01' AND '2008-09-30'
      AND pos.creation_date::date BETWEEN '2008-12-01' AND '2008-12-31'
  )
GROUP BY
  DATE_TRUNC('month', pos.creation_date)
ORDER BY
  DATE_TRUNC('month', pos.creation_date) desc
-- Выявили аномалии в данных. Пользователи, зарегестрированные в сентябре, были активны в августе.
  
-- Задание 4. Вывод идентификатора пользователя, даты создания поста, количество просмотров поста, сумма просмотров постов автора с накоплением.
  
  SELECT
  user_id,
  creation_date,
  views_count,
  SUM(views_count) OVER (
    PARTITION BY
      user_id
    ORDER BY
      creation_date
  )
FROM
  stackoverflow.posts
ORDER BY
  user_id,
  creation_date

-- Задание 5. Вывод процента, который показывает, насколько изменилось количество постов в текущем месяце по сравнению с предыдущим.

  SELECT *,
       ROUND((100 * CAST(posts_count AS numeric) / LAG(posts_count, 1) OVER (ORDER BY posts_count DESC) - 100),2) AS percentage   
FROM (SELECT EXTRACT(MONTH FROM creation_date) AS creation_month,
             COUNT(id) AS posts_count
      FROM stackoverflow.posts 
      WHERE creation_date BETWEEN '2008-09-01' AND '2008-12-31'
      GROUP BY creation_month
      ORDER BY creation_month) AS f
      
-- Задание 6. Находим пользователя, который опубликовал больше всего постов с момента регистрации. Выводим его активность за октябрь 2008 года.
      
SELECT week_creation,
       creation_date
FROM
  (SELECT *,
          ROW_NUMBER() OVER (PARTITION BY week_creation
                             ORDER BY creation_date DESC) AS number_posts
   FROM
     (SELECT id,
             title,
             user_id,
             EXTRACT(WEEK FROM creation_date) AS week_creation,
             creation_date
      FROM stackoverflow.posts
      WHERE EXTRACT(month FROM creation_date) = 10
        AND user_id IN
          (SELECT user_id
           FROM stackoverflow.posts
           GROUP BY user_id
           ORDER BY COUNT(user_id) DESC
           LIMIT 1)) AS p_1) AS p_2
WHERE number_posts = 1;
  