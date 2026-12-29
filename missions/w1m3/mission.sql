USE sakila;

-- [A1] 각 테이블에 몇 행이 있나?
-- 사용 테이블 · customer, rental, payment, inventory, film, film_category, category, store
SELECT 'customer' AS table_name, COUNT(*) AS row_count
FROM customer

UNION ALL

SELECT 'rental', COUNT(*)
FROM rental

UNION ALL

SELECT 'payment', COUNT(*)
FROM payment

UNION ALL

SELECT 'inventory', COUNT(*)
FROM inventory

UNION ALL

SELECT 'film', COUNT(*)
FROM film

UNION ALL

SELECT 'film_category', COUNT(*)
FROM film_category

UNION ALL

SELECT 'category', COUNT(*)
FROM category

UNION ALL

SELECT 'store', COUNT(*)
FROM store;

-- [A2] 어떤 연결 키와 날짜에 NULL이 있나?
-- 사용 테이블 · customer, rental, payment, inventory, film, film_category, category, store
WITH checks AS (
SELECT 'customer.store_id' AS field_name, COUNT(*) - COUNT(store_id) AS nulls_found FROM customer
UNION ALL
SELECT 'customer.address_id' AS field_name, COUNT(*) - COUNT(address_id) AS nulls_found FROM customer
UNION ALL
SELECT 'customer.create_date' AS field_name, COUNT(*) - COUNT(create_date) AS nulls_found FROM customer
UNION ALL
SELECT 'customer.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM customer
UNION ALL
SELECT 'rental.customer_id' AS field_name, COUNT(*) - COUNT(customer_id) AS nulls_found FROM rental
UNION ALL
SELECT 'rental.inventory_id' AS field_name, COUNT(*) - COUNT(inventory_id) AS nulls_found FROM rental
UNION ALL
SELECT 'rental.staff_id' AS field_name, COUNT(*) - COUNT(staff_id) AS nulls_found FROM rental
UNION ALL
SELECT 'rental.rental_date' AS field_name, COUNT(*) - COUNT(rental_date) AS nulls_found FROM rental
UNION ALL
SELECT 'rental.return_date' AS field_name, COUNT(*) - COUNT(return_date) AS nulls_found FROM rental
UNION ALL
SELECT 'rental.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM rental
UNION ALL
SELECT 'payment.customer_id' AS field_name, COUNT(*) - COUNT(customer_id) AS nulls_found FROM payment
UNION ALL
SELECT 'payment.staff_id' AS field_name, COUNT(*) - COUNT(staff_id) AS nulls_found FROM payment
UNION ALL
SELECT 'payment.rental_id' AS field_name, COUNT(*) - COUNT(rental_id) AS nulls_found FROM payment
UNION ALL
SELECT 'payment.payment_date' AS field_name, COUNT(*) - COUNT(payment_date) AS nulls_found FROM payment
UNION ALL
SELECT 'payment.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM payment
UNION ALL
SELECT 'inventory.film_id' AS field_name, COUNT(*) - COUNT(film_id) AS nulls_found FROM inventory
UNION ALL
SELECT 'inventory.store_id' AS field_name, COUNT(*) - COUNT(store_id) AS nulls_found FROM inventory
UNION ALL
SELECT 'inventory.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM inventory
UNION ALL
SELECT 'film.language_id' AS field_name, COUNT(*) - COUNT(language_id) AS nulls_found FROM film
UNION ALL
SELECT 'film.original_language_id' AS field_name, COUNT(*) - COUNT(original_language_id) AS nulls_found FROM film
UNION ALL
SELECT 'film.release_year' AS field_name, COUNT(*) - COUNT(release_year) AS nulls_found FROM film
UNION ALL
SELECT 'film.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM film
UNION ALL
SELECT 'film_category.film_id' AS field_name, COUNT(*) - COUNT(film_id) AS nulls_found FROM film_category
UNION ALL
SELECT 'film_category.category_id' AS field_name, COUNT(*) - COUNT(category_id) AS nulls_found FROM film_category
UNION ALL
SELECT 'film_category.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM film_category
UNION ALL
SELECT 'category.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM category
UNION ALL
SELECT 'store.manager_staff_id' AS field_name, COUNT(*) - COUNT(manager_staff_id) AS nulls_found FROM store
UNION ALL
SELECT 'store.address_id' AS field_name, COUNT(*) - COUNT(address_id) AS nulls_found FROM store
UNION ALL
SELECT 'store.last_update' AS field_name, COUNT(*) - COUNT(last_update) AS nulls_found FROM store
)
SELECT field_name, nulls_found FROM checks
WHERE nulls_found > 0 ORDER BY field_name;

-- [0-1] 활성 고객을 성과 이름 순으로 보면?
-- 사용 테이블 · customer
SELECT customer_id, last_name, first_name
FROM customer WHERE active = 1
ORDER BY last_name, first_name, customer_id;

-- [0-2] 대여료 4 이상인 영화의 제목과 등급은?
-- 사용 테이블 · film
SELECT title, rating FROM film WHERE rental_rate >= 4 ORDER BY title;

-- [0-3] 등급별 영화 수와 평균 대여료는?
-- 사용 테이블 · film
SELECT rating, COUNT(*) AS films, AVG(rental_rate) AS avg_rate
FROM film GROUP BY rating ORDER BY rating;

-- [0-4] 고객의 연락처와 소속 매장은?
-- 사용 테이블 · customer, store
SELECT c.first_name, c.last_name, c.email, s.store_id
FROM customer c JOIN store s ON s.store_id = c.store_id;

-- [0-5] 평균보다 대여료가 비싼 영화는?
-- 사용 테이블 · film
SELECT title, rental_rate FROM film
WHERE rental_rate > (SELECT AVG(rental_rate) FROM film);

-- [1-1] 카테고리별 대여 수와 매출은?
-- 사용 테이블 · rental, inventory, film, film_category, category, payment
SELECT ca.category_id, ca.name, COUNT(DISTINCT r.rental_id) AS rentals,
       COALESCE(SUM(p.amount), 0) AS revenue
FROM rental r
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f ON f.film_id = i.film_id
JOIN film_category fc ON fc.film_id = f.film_id
JOIN category ca ON ca.category_id = fc.category_id
LEFT JOIN payment p ON p.rental_id = r.rental_id
GROUP BY ca.category_id, ca.name
ORDER BY revenue DESC, ca.category_id;

-- [1-2] 한 번도 대여하지 않은 고객은?
-- 사용 테이블 · customer, rental
SELECT c.customer_id, c.first_name, c.last_name, c.email
FROM customer c LEFT JOIN rental r ON r.customer_id = c.customer_id
WHERE r.rental_id IS NULL;

-- [1-2b] 미대여 고객이 정말 0명인가?
-- 사용 테이블 · customer, rental
SELECT COUNT(*) AS customers,
       COUNT(*) - COUNT(DISTINCT r.customer_id) AS never_rented
FROM customer c LEFT JOIN (SELECT DISTINCT customer_id FROM rental) r
  ON r.customer_id = c.customer_id;

-- [1-3] 30회 이상 대여한 고객은 얼마를 지불했나?
-- 사용 테이블 · rental, payment
WITH frequent AS (
  SELECT customer_id, COUNT(*) AS rentals FROM rental
  GROUP BY customer_id HAVING COUNT(*) >= 30
)
SELECT f.customer_id, f.rentals, COALESCE(SUM(p.amount), 0) AS paid
FROM frequent f LEFT JOIN payment p ON p.customer_id = f.customer_id
GROUP BY f.customer_id, f.rentals ORDER BY f.rentals DESC, f.customer_id;

-- [1-4] 소속 매장별 활성 고객 수와 전체 대여 및 매출은?
-- 사용 테이블 · store, customer, rental, payment
WITH activity AS (
  SELECT s.store_id,
         COUNT(DISTINCT CASE WHEN c.active = 1 THEN c.customer_id END) AS active_customers,
         COUNT(CASE WHEN c.active = 1 THEN c.customer_id END) AS active_without_distinct,
         COUNT(DISTINCT r.rental_id) AS rentals
  FROM store s LEFT JOIN customer c ON c.store_id = s.store_id
  LEFT JOIN rental r ON r.customer_id = c.customer_id
  GROUP BY s.store_id
), sales AS (
  SELECT c.store_id, SUM(p.amount) AS revenue
  FROM customer c JOIN payment p ON p.customer_id = c.customer_id
  GROUP BY c.store_id
)
SELECT a.*, COALESCE(s.revenue, 0) AS revenue
FROM activity a LEFT JOIN sales s ON s.store_id = a.store_id ORDER BY a.store_id;

-- [2-1] 개인 평균을 초과한 결제는?
-- 사용 테이블 · payment
WITH detail AS (
  SELECT customer_id, payment_id, payment_date, amount,
         AVG(amount) OVER (PARTITION BY customer_id) AS personal_avg
  FROM payment
)
SELECT * FROM detail WHERE amount > personal_avg ORDER BY customer_id, payment_id;

-- [2-2] 등급별 고객 수와 매출은?
-- 사용 테이블 · customer, payment
WITH totals AS (
  SELECT c.customer_id, COALESCE(SUM(p.amount), 0) AS paid
  FROM customer c LEFT JOIN payment p ON p.customer_id = c.customer_id
  GROUP BY c.customer_id
), tiers AS (
  SELECT paid, CASE WHEN paid >= 150 THEN 'VIP'
                    WHEN paid >= 75 THEN 'NORMAL' ELSE 'LIGHT' END AS tier
  FROM totals
)
SELECT tier, COUNT(*) AS customers, SUM(paid) AS revenue FROM tiers GROUP BY tier;

-- [2-3] 빈 달을 포함한 월 매출과 전월 대비 변화는?
-- 사용 테이블 · payment
WITH RECURSIVE monthly AS (
  SELECT CAST(DATE_FORMAT(payment_date, '%Y-%m-01') AS DATE) AS m, SUM(amount) AS revenue, COUNT(*) AS payments
  FROM payment GROUP BY CAST(DATE_FORMAT(payment_date, '%Y-%m-01') AS DATE)
), calendar AS (
  SELECT MIN(m) AS m, MAX(m) AS last_m FROM monthly HAVING COUNT(*) > 0
  UNION ALL
  SELECT DATE_ADD(m, INTERVAL 1 MONTH), last_m FROM calendar WHERE m < last_m
), filled AS (
  SELECT c.m, COALESCE(t.payments, 0) AS payments, COALESCE(t.revenue, 0) AS revenue
  FROM calendar c LEFT JOIN monthly t ON t.m = c.m
), compared AS (
  SELECT filled.*, LAG(revenue) OVER (ORDER BY m) AS previous_revenue FROM filled
)
SELECT *, revenue - previous_revenue AS delta FROM compared ORDER BY m;

-- [3-1] 카테고리 매출 합계가 결제 원장과 같은가?
-- 사용 테이블 · rental, inventory, film, film_category, category, payment
WITH grouped AS (
SELECT ca.category_id, ca.name, COUNT(DISTINCT r.rental_id) AS rentals,
       COALESCE(SUM(p.amount), 0) AS revenue
FROM rental r
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f ON f.film_id = i.film_id
JOIN film_category fc ON fc.film_id = f.film_id
JOIN category ca ON ca.category_id = fc.category_id
LEFT JOIN payment p ON p.rental_id = r.rental_id
GROUP BY ca.category_id, ca.name
), audit AS (
  SELECT (SELECT SUM(amount) FROM payment) AS ledger, SUM(revenue) AS categorized FROM grouped
), exceptions AS (
SELECT p.payment_id, p.rental_id, COUNT(ca.category_id) AS paths
FROM payment p LEFT JOIN rental r ON r.rental_id = p.rental_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN film f ON f.film_id = i.film_id
LEFT JOIN film_category fc ON fc.film_id = f.film_id
LEFT JOIN category ca ON ca.category_id = fc.category_id
GROUP BY p.payment_id, p.rental_id HAVING COUNT(ca.category_id) <> 1
)
SELECT (SELECT COUNT(*) FROM exceptions) AS invalid_paths, audit.*, categorized - ledger AS difference FROM audit;

-- [3-2] 매장별 대여 수가 원본 대여와 일치하는가?
-- 사용 테이블 · store, customer, rental
WITH by_store AS (
  SELECT s.store_id, COUNT(DISTINCT r.rental_id) AS rentals
  FROM store s LEFT JOIN customer c ON c.store_id = s.store_id
  LEFT JOIN rental r ON r.customer_id = c.customer_id GROUP BY s.store_id
), exceptions AS (
SELECT r.rental_id, COUNT(s.store_id) AS paths
FROM rental r LEFT JOIN customer c ON c.customer_id = r.customer_id
LEFT JOIN store s ON s.store_id = c.store_id
GROUP BY r.rental_id HAVING COUNT(s.store_id) <> 1
)
SELECT (SELECT COUNT(*) FROM exceptions) AS invalid_paths, SUM(rentals) AS attributed, (SELECT COUNT(*) FROM rental) AS original_count,
       SUM(rentals) - (SELECT COUNT(*) FROM rental) AS difference FROM by_store;
