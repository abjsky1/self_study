# 001. 스칼라 서브쿼리 & 인라인 뷰

> 📅 2026-12-11 · 실습 DB: 로컬 MySQL 3306의 `study` (`db/setup.sql`) · 기초 복습 40분 + 서브쿼리 40분 + 실습 60분
>
> - SQL을 **처음 배운다고 생각하고** 기초부터 차근차근 갑니다.
> - 모든 예제는 직접 실행해 보세요. 결과표는 같은 데이터로 **실제로 실행한 결과**예요.
>   (MySQL 8.4에서 확인했고, 여기 나오는 내용은 MySQL 8.0에서도 똑같아요.)
> - **🔍 심화** 표시가 있는 부분은 처음에는 건너뛰어도 괜찮아요. 기초가 익숙해지면 다시 읽어 보세요.

## 오늘의 목표

- [ ] SELECT, WHERE, GROUP BY, JOIN을 다시 손에 익힌다
- [ ] 서브쿼리가 "쿼리 안의 쿼리"라는 걸 이해한다
- [ ] **스칼라 서브쿼리**로 각 행 옆에 값을 하나씩 붙일 수 있다
- [ ] **인라인 뷰**로 "쿼리 결과를 표처럼" 쓸 수 있다
- [ ] 같은 문제를 두 가지 방법으로 풀고, 차이를 말할 수 있다 ← 면접 단골

## 목차

- [STEP 0. 오늘 쓸 테이블 구경하기](#step-0-오늘-쓸-테이블-구경하기)
- [STEP 1. SQL 기초 다시 보기](#step-1-sql-기초-다시-보기)
- [STEP 2. 서브쿼리란?](#step-2-서브쿼리란)
- [STEP 3. 스칼라 서브쿼리](#step-3-스칼라-서브쿼리)
- [STEP 4. 인라인 뷰](#step-4-인라인-뷰)
- [STEP 5. 오늘의 핵심: 두 방법 비교하기](#step-5-오늘의-핵심-두-방법-비교하기)

---

## STEP 0. 오늘 쓸 테이블 구경하기

### 데이터베이스를 엑셀로 생각하기

| 데이터베이스 용어      | 엑셀로 치면          | 예                       |
|------------------------|----------------------|--------------------------|
| 데이터베이스 (`study`) | 엑셀 파일 하나       | `study`                  |
| 테이블                 | 시트 하나            | `product` (상품 시트)    |
| 행 (row)               | 한 줄 = 데이터 한 건 | 상품 "무선 이어폰" 한 줄 |
| 컬럼 (column)          | 열 = 항목 이름       | `name`, `price`          |

### 오늘 쓸 5개 테이블 (작은 쇼핑몰)

| 테이블       | 뜻          | 행 수 | 주요 컬럼                                             |
|--------------|-------------|-------|-------------------------------------------------------|
| `category`   | 카테고리    | 5     | category_id, name                                     |
| `product`    | 상품        | 14    | product_id, category_id, name, price                  |
| `member`     | 회원        | 8     | member_id, name, grade, joined_at                     |
| `orders`     | 주문        | 15    | order_id, member_id, status, total_amount, ordered_at |
| `order_item` | 주문한 상품 | 25    | order_id, product_id, quantity, unit_price            |

헷갈리기 쉬운 컬럼

- `status` : 주문 상태. `COMPLETED`(완료) 또는 `CANCELLED`(취소)
- `total_amount` : 주문 총액
- `quantity` : 수량 / `unit_price` : 주문할 때의 가격

### 테이블끼리 어떻게 연결될까?

```text
category ──< product ──< order_item >── orders >── member
(카테고리)   (상품)      (주문한 상품)  (주문)     (회원)
```

`──<` 는 **"하나에 여러 개"** 라는 뜻이에요.

- 카테고리 **하나**에 상품이 **여러 개** 있어요. → `product.category_id`에 "어느 카테고리인지" 번호가 적혀 있어요.
- 회원 **한 명**이 주문을 **여러 번** 해요. → `orders.member_id`에 "누구의 주문인지" 번호가 적혀 있어요.
- 주문 **한 건**에 상품이 **여러 개** 들어 있어요. → `order_item`에 "어느 주문의 어느 상품인지"가 적혀 있어요.

이렇게 다른 테이블의 번호를 들고 있는 컬럼을 **외래 키(FK, Foreign Key)** 라고 해요.

### 직접 해보기

각 테이블을 열어 보세요. `*`는 "모든 컬럼"이라는 뜻이에요.

```sql
SELECT * FROM category;
SELECT * FROM product;
SELECT * FROM member;
SELECT * FROM orders;
SELECT * FROM order_item;
```

```text
SELECT * FROM category;
+-------------+--------------+
| category_id | name         |
+-------------+--------------+
|           1 | 전자기기     |
|           2 | 도서         |
|           3 | 의류         |
|           4 | 식품         |
|           5 | 반려동물     |      ← 상품이 하나도 없는 카테고리 (나중에 중요!)
+-------------+--------------+
```

> 💡 이 데이터에는 일부러 넣어 둔 **특이한 경우**가 있어요. 오늘 계속 등장하니 기억해 두세요.
> - **반려동물** 카테고리: 상품이 하나도 없어요.
> - **윤시우(7), 임하준(8)**: 주문을 한 번도 안 했어요.
> - **강하은(6)**: 주문은 했는데 전부 취소했어요.

---

## STEP 1. SQL 기초 다시 보기

### 1-1. SELECT … FROM : 어느 테이블에서, 어떤 컬럼을

```sql
SELECT name, price      -- 어떤 컬럼을 볼지
FROM product;           -- 어느 테이블에서
```

```text
+---------------------+--------+
| name                | price  |
+---------------------+--------+
| 무선 이어폰         | 159000 |
| 기계식 키보드       |  89000 |
| 27인치 모니터       | 329000 |
...  (14행)
```

- 문장 끝에는 세미콜론 `;`을 붙여요. "여기서 쿼리 끝"이라는 표시예요.
- `--` 뒤는 **주석**이에요. 실행되지 않는 메모예요.

### 1-2. AS : 결과 컬럼에 이름 붙이기 (별칭)

```sql
SELECT name, price, price * 0.9 AS sale_price   -- 10% 할인가를 계산하고 이름을 sale_price로
FROM product;
```

```text
+---------------------+--------+------------+
| name                | price  | sale_price |
+---------------------+--------+------------+
| 무선 이어폰         | 159000 |   143100.0 |
| 기계식 키보드       |  89000 |    80100.0 |
| 27인치 모니터       | 329000 |   296100.0 |
...
```

- 계산식에 `AS 이름`을 붙이면 결과 컬럼 이름이 생겨요. 이걸 **별칭(alias)** 이라고 해요.
- ⚠️ 별칭에는 **항상 `AS`를 붙이는 습관**을 들이세요. `AS` 없이 `member`라고만 쓰면 MySQL 8에서는 문법 에러가 나요.
  (`MEMBER OF`라는 다른 기능의 키워드로 읽히기 때문이에요.)

### 1-3. WHERE : 조건에 맞는 행만 고르기

```sql
SELECT name, price
FROM product
WHERE price >= 100000;      -- 가격이 10만 원 이상인 상품만
```

```text
+--------------------+--------+
| name               | price  |
+--------------------+--------+
| 무선 이어폰        | 159000 |
| 27인치 모니터      | 329000 |
| 패딩 점퍼          | 189000 |
+--------------------+--------+
```

조건은 여러 개를 이어 붙일 수 있어요.

```sql
SELECT name, price
FROM product
WHERE category_id = 1          -- 전자기기 중에서
  AND price < 100000;          -- 10만 원 미만
```

```text
+---------------------+-------+
| name                | price |
+---------------------+-------+
| 기계식 키보드       | 89000 |
| USB-C 허브          | 39000 |
+---------------------+-------+
```

| 연산자            | 뜻                     | 예                                                  |
|-------------------|------------------------|-----------------------------------------------------|
| `=` / `<>`        | 같다 / 다르다          | `status = 'CANCELLED'` (글자는 작은따옴표로 감싸요) |
| `>` `>=` `<` `<=` | 크다 / 크거나 같다 / … | `price >= 100000`                                   |
| `AND` / `OR`      | 그리고 / 또는          | `category_id = 1 AND price < 100000`                |
| `IN (…)`          | 목록 중 하나           | `category_id IN (4, 5)`                             |
| `IS NULL`         | 값이 비어 있다         | `p.name IS NULL` (`= NULL`이라고 쓰면 안 돼요!)     |

### 1-4. ORDER BY / LIMIT : 정렬하고 몇 개만 자르기

```sql
SELECT name, price
FROM product
ORDER BY price DESC     -- 가격 내림차순 (비싼 것부터). 오름차순은 ASC (기본값)
LIMIT 3;                -- 위에서 3개만
```

```text
+--------------------+--------+
| name               | price  |
+--------------------+--------+
| 27인치 모니터      | 329000 |
| 패딩 점퍼          | 189000 |
| 무선 이어폰        | 159000 |
+--------------------+--------+
```

### 1-5. 집계 함수 : 여러 행을 한 줄로 요약하기

```sql
SELECT COUNT(*)   AS cnt,          -- 몇 개?
       SUM(price) AS total,        -- 합계
       AVG(price) AS avg_price,    -- 평균
       MAX(price) AS max_price,    -- 최댓값
       MIN(price) AS min_price     -- 최솟값
FROM product;
```

```text
+-----+---------+------------+-----------+-----------+
| cnt | total   | avg_price  | max_price | min_price |
+-----+---------+------------+-----------+-----------+
|  14 | 1116900 | 79778.5714 |    329000 |      9900 |
+-----+---------+------------+-----------+-----------+
```

상품 **14행**이 요약돼서 **1행**이 됐어요. 이게 집계 함수예요.

### 1-6. GROUP BY : 그룹별로 요약하기

"전체 평균" 말고 "**카테고리별** 상품 수와 평균"이 궁금하다면 `GROUP BY`를 써요.

```sql
SELECT category_id,
       COUNT(*)          AS product_cnt,
       ROUND(AVG(price)) AS avg_price      -- ROUND = 반올림
FROM product
GROUP BY category_id                       -- category_id가 같은 행끼리 묶어서 요약
ORDER BY category_id;
```

```text
+-------------+-------------+-----------+
| category_id | product_cnt | avg_price |
+-------------+-------------+-----------+
|           1 |           4 |    154000 |
|           2 |           3 |     31333 |
|           3 |           4 |     76725 |
|           4 |           3 |     33333 |
+-------------+-------------+-----------+
```

머릿속 그림은 이래요.

```text
product 14행
 ├─ category_id = 1 → 4개, 평균 154000 : 무선 이어폰, 기계식 키보드, 27인치 모니터, USB-C 허브
 ├─ category_id = 2 → 3개, 평균  31333 : 데이터베이스 개론, 스프링 백엔드 입문, 알고리즘 문제 해결
 ├─ category_id = 3 → 4개, 평균  76725 : 후드 티셔츠, 청바지, 패딩 점퍼, 양말 3종 세트
 └─ category_id = 4 → 3개, 평균  33333 : 원두 커피 1kg, 닭가슴살 30팩, 견과류 선물세트
```

**그룹 결과로 거르고 싶을 때는 `HAVING`** 을 써요.

```sql
SELECT category_id, COUNT(*) AS product_cnt
FROM product
GROUP BY category_id
HAVING COUNT(*) >= 4;      -- 상품이 4개 이상인 카테고리만
```

```text
+-------------+-------------+
| category_id | product_cnt |
+-------------+-------------+
|           1 |           4 |
|           3 |           4 |
+-------------+-------------+
```

|                | WHERE                      | HAVING                   |
|----------------|----------------------------|--------------------------|
| 언제 거르나    | 묶기 **전**, 행 하나하나를 | 묶은 **후**, 그룹 결과를 |
| 집계 함수 사용 | ❌ 못 씀                   | ⭕ 쓸 수 있음            |

⚠️ 그래서 이런 쿼리는 에러가 나요. **이 에러를 기억해 두세요. STEP 2에서 서브쿼리로 해결해요.**

```sql
SELECT name FROM product WHERE price > AVG(price);   -- "평균보다 비싼 상품"을 구하고 싶은데…
-- ERROR 1111 (HY000): Invalid use of group function
```

### 1-7. JOIN : 두 테이블을 옆으로 이어 붙이기

`product`에는 카테고리 **번호**(`category_id`)만 있고 **이름**은 없어요.
이름은 `category` 테이블에 있죠. 그래서 두 테이블을 **번호가 같은 것끼리** 이어 붙여요.

```sql
SELECT p.name AS product_name,
       c.name AS category_name
FROM product p                                 -- product 테이블을 p라고 부르기로 함
JOIN category c                                -- category 테이블을 c라고 부르기로 함
  ON c.category_id = p.category_id             -- 이어 붙이는 조건: 카테고리 번호가 같은 것끼리
ORDER BY p.product_id;
```

```text
+---------------------------+---------------+
| product_name              | category_name |
+---------------------------+---------------+
| 무선 이어폰               | 전자기기      |
| 기계식 키보드             | 전자기기      |
| 27인치 모니터             | 전자기기      |
| USB-C 허브                | 전자기기      |
| 데이터베이스 개론         | 도서          |
...  (14행)
```

- `product p`처럼 테이블 뒤에 짧은 이름을 붙이는 것도 **별칭**이에요.
- `p.name`은 "p(product) 테이블의 name 컬럼"이라는 뜻이에요. 두 테이블에 모두 `name` 컬럼이 있어서, 어느 테이블 것인지 꼭 적어야 해요.

### 1-8. INNER JOIN vs LEFT JOIN : 짝이 없을 때가 다르다

식품(4)과 반려동물(5) 카테고리의 상품을 뽑아 볼게요. 반려동물은 상품이 **없어요**.

```sql
-- (1) JOIN (= INNER JOIN) : 짝이 있는 것만
SELECT c.name AS category_name, p.name AS product_name
FROM category c
JOIN product p ON p.category_id = c.category_id
WHERE c.category_id IN (4, 5);
```

```text
+---------------+------------------------+
| category_name | product_name           |
+---------------+------------------------+
| 식품          | 원두 커피 1kg          |
| 식품          | 닭가슴살 30팩          |
| 식품          | 견과류 선물세트        |
+---------------+------------------------+      ← 반려동물이 사라졌어요!
```

```sql
-- (2) LEFT JOIN : 왼쪽(FROM에 먼저 쓴 테이블)은 짝이 없어도 전부 남김
SELECT c.name AS category_name, p.name AS product_name
FROM category c
LEFT JOIN product p ON p.category_id = c.category_id
WHERE c.category_id IN (4, 5);
```

```text
+---------------+------------------------+
| category_name | product_name           |
+---------------+------------------------+
| 식품          | 원두 커피 1kg          |
| 식품          | 닭가슴살 30팩          |
| 식품          | 견과류 선물세트        |
| 반려동물      | NULL                   |      ← 짝이 없으면 NULL로 채워서 남겨요
+---------------+------------------------+
```

```text
INNER JOIN :  짝이 있는 행만         →  "양쪽 다 있어야 나온다"
LEFT JOIN  :  왼쪽 테이블은 전부     →  "왼쪽은 무조건 나온다, 짝이 없으면 NULL"
```

### 1-9. NULL과 COALESCE

- **NULL** = "값이 없음"이에요. 0도 아니고 빈 글자('')도 아니에요.
- **`COALESCE(값, 대신할 값)`** = 앞의 값이 NULL이면 뒤의 값을 써요.

```sql
SELECT c.name AS category_name,
       COALESCE(p.name, '상품 없음') AS product_name    -- NULL이면 '상품 없음'
FROM category c
LEFT JOIN product p ON p.category_id = c.category_id
WHERE c.category_id IN (4, 5);
```

```text
+---------------+------------------------+
| category_name | product_name           |
+---------------+------------------------+
| 식품          | 원두 커피 1kg          |
| 식품          | 닭가슴살 30팩          |
| 식품          | 견과류 선물세트        |
| 반려동물      | 상품 없음              |
+---------------+------------------------+
```

### 1-10. ★ SQL은 쓰는 순서와 실행 순서가 다르다

```text
쓰는 순서 :  SELECT → FROM → WHERE → GROUP BY → HAVING → ORDER BY → LIMIT
실행 순서 :  FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT
```

| 실행 순서 | 절       | 하는 일                                               |
|-----------|----------|-------------------------------------------------------|
| 1         | FROM     | 어느 테이블에서 가져올지 정한다                       |
| 2         | WHERE    | 조건에 맞는 행만 남긴다                               |
| 3         | GROUP BY | 그룹으로 묶는다                                       |
| 4         | HAVING   | 그룹 결과로 거른다                                    |
| 5         | SELECT   | 보여 줄 컬럼을 고르고 계산한다 (별칭이 여기서 생겨요) |
| 6         | ORDER BY | 정렬한다                                              |
| 7         | LIMIT    | 위에서 몇 개만 자른다                                 |

이 순서가 오늘 여러 번 나와요. "아, 그래서 안 되는구나!" 하는 순간이 올 거예요.

> ✅ **기초 체크**: 여기까지 읽었으면 `practice.sql`의 **준비운동 W1~W6**을 먼저 풀어 보세요.
> 막힘없이 풀리면 STEP 2로 넘어가요.

---

## STEP 2. 서브쿼리란?

### 2-1. 쿼리 안에 들어 있는 또 다른 쿼리

**서브쿼리(Subquery)** 는 **괄호 `( )` 안에 들어 있는 SELECT문**이에요.
STEP 1-6에서 에러가 났던 "평균보다 비싼 상품"을 서브쿼리로 풀어 볼게요.

**1단계. 평균부터 구한다**

```sql
SELECT AVG(price) FROM product;
```

```text
+------------+
| AVG(price) |
+------------+
| 79778.5714 |
+------------+
```

**2단계. 그 숫자로 비교한다**

```sql
SELECT name, price FROM product WHERE price > 79778.5714;
```

**3단계. 숫자 자리에 1단계 쿼리를 통째로 넣는다** ← 이게 서브쿼리!

```sql
SELECT name, price
FROM product
WHERE price > (SELECT AVG(price) FROM product);
--            └────────── 서브쿼리 ──────────┘
```

```text
+---------------------+--------+
| name                | price  |
+---------------------+--------+
| 무선 이어폰         | 159000 |
| 기계식 키보드       |  89000 |
| 27인치 모니터       | 329000 |
| 패딩 점퍼           | 189000 |
+---------------------+--------+
```

2단계와 3단계의 결과가 똑같아요. 3단계는 이렇게 실행돼요.

1. **안쪽** 괄호 쿼리가 먼저 실행돼서 `79778.5714`가 나와요.
2. 그 값이 괄호 자리에 들어가서 2단계 쿼리와 똑같아져요.
3. **바깥** 쿼리가 실행돼요.

숫자를 직접 적으면 상품 가격이 바뀔 때마다 고쳐야 하지만, 서브쿼리는 항상 **최신 평균**으로 계산해요.

### 2-2. 서브쿼리는 위치에 따라 이름이 달라요

```text
SELECT  name,
        (SELECT ...) AS 컬럼이름     ← ① SELECT 절에 있으면 : 스칼라 서브쿼리   (오늘 STEP 3)
FROM    (SELECT ...) AS t            ← ② FROM 절에 있으면   : 인라인 뷰         (오늘 STEP 4)
WHERE   price > (SELECT ...)         ← ③ WHERE 절에 있으면  : 중첩 서브쿼리     (2-1에서 본 것, 다음 시간에 자세히)
```

### 2-3. 바깥 쿼리를 참조하는가? (연관 / 비연관)

|      | 비연관 서브쿼리                 | 연관 서브쿼리                            |
|------|---------------------------------|------------------------------------------|
| 뜻   | 안쪽 쿼리가 **혼자서도** 실행됨 | 안쪽 쿼리가 **바깥 쿼리의 값**을 빌려 씀 |
| 실행 | 한 번 계산하면 끝               | 바깥 **행마다** 다시 계산                |

```text
비연관 예 : (SELECT AVG(price) FROM product)
연관 예   : (SELECT COUNT(*) FROM orders o WHERE o.member_id = m.member_id)
```

연관 서브쿼리의 `m.member_id`는 안쪽이 아니라 **바깥 쿼리의 테이블(m)** 이에요. 그래서 혼자서는 실행할 수 없어요.
감이 잘 안 와도 괜찮아요. STEP 3에서 그림으로 볼게요.

---

## STEP 3. 스칼라 서브쿼리

### 3-1. 뜻: "값 하나"를 돌려주는 서브쿼리

스칼라(scalar)는 **값 하나**라는 뜻이에요. 표로 치면 **칸 하나**(1행 1열)예요.
주로 **SELECT 절**에 써서 결과의 각 행 옆에 **값을 하나 붙일 때** 사용해요.

### 3-2. 비연관 스칼라 서브쿼리: 모든 행에 같은 값 붙이기

```sql
SELECT name, price,
       (SELECT ROUND(AVG(price)) FROM product) AS avg_price   -- 전체 평균을 옆에 붙이기
FROM product;
```

```text
+---------------------+--------+-----------+
| name                | price  | avg_price |
+---------------------+--------+-----------+
| 무선 이어폰         | 159000 |     79779 |
| 기계식 키보드       |  89000 |     79779 |
| 27인치 모니터       | 329000 |     79779 |
...  (14행 모두 79779)
```

### 3-3. 연관 스칼라 서브쿼리: 행마다 다른 값 붙이기

"회원 목록 옆에 **그 회원의** 주문 건수를 붙이고 싶다."

```sql
SELECT m.member_id,
       m.name,
       (SELECT COUNT(*)
          FROM orders o
         WHERE o.member_id = m.member_id) AS order_cnt   -- m.member_id = 바깥(member)의 값
FROM member m;
```

```text
+-----------+-----------+-----------+
| member_id | name      | order_cnt |
+-----------+-----------+-----------+
|         1 | 김민준    |         3 |
|         2 | 이서연    |         3 |
|         3 | 박지호    |         2 |
|         4 | 최수아    |         4 |
|         5 | 정도윤    |         2 |
|         6 | 강하은    |         1 |
|         7 | 윤시우    |         0 |
|         8 | 임하준    |         0 |
+-----------+-----------+-----------+
```

**어떻게 실행되는지 그림으로 보면:**

```text
바깥 member 1번째 행 (member_id = 1, 김민준)
   └─▶ 안쪽 실행: SELECT COUNT(*) FROM orders o WHERE o.member_id = 1  →  3
바깥 member 2번째 행 (member_id = 2, 이서연)
   └─▶ 안쪽 실행: SELECT COUNT(*) FROM orders o WHERE o.member_id = 2  →  3
   ...
바깥 member 7번째 행 (member_id = 7, 윤시우)
   └─▶ 안쪽 실행: SELECT COUNT(*) FROM orders o WHERE o.member_id = 7  →  0
```

바깥 행을 **하나씩 들고** 안쪽으로 들어가서 값을 받아 오는 거예요.
그래서 바깥 행이 8개면 안쪽도 8번 실행돼요. 이게 스칼라 서브쿼리의 **장점(쉽고 직관적)** 이자 **단점(행이 많으면 느림)** 이에요.

### 3-4. ★ 꼭 외울 3가지 규칙

| 상황                | 결과                                                     |
|---------------------|----------------------------------------------------------|
| 결과가 **2행 이상** | `ERROR 1242 (21000): Subquery returns more than 1 row`   |
| 컬럼이 **2개 이상** | `ERROR 1241 (21000): Operand should contain 1 column(s)` |
| 결과가 **0행**      | 에러가 아니라 **NULL**                                   |

"칸 하나" 자리에 두 줄이나 두 칸을 넣을 수는 없으니까 에러가 나요. 0행일 때도 직접 확인해 볼게요.

```sql
SELECT m.member_id, m.name,
       (SELECT MAX(o.ordered_at) FROM orders o WHERE o.member_id = m.member_id) AS last_order,
       (SELECT COUNT(*)          FROM orders o WHERE o.member_id = m.member_id) AS cnt,
       (SELECT o.order_id        FROM orders o WHERE o.member_id = m.member_id
                                                 AND o.status = 'CANCELLED')    AS cancelled_id
FROM member m
WHERE m.member_id IN (5, 6, 7);
```

```text
+-----------+-----------+---------------------+------+--------------+
| member_id | name      | last_order          | cnt  | cancelled_id |
+-----------+-----------+---------------------+------+--------------+
|         5 | 정도윤    | 2026-11-21 09:30:00 |    2 |         1013 |
|         6 | 강하은    | 2026-12-05 15:45:00 |    1 |         1014 |
|         7 | 윤시우    | NULL                |    0 |         NULL |
+-----------+-----------+---------------------+------+--------------+
```

여기서 두 가지를 꼭 짚고 넘어가세요.

1. **윤시우(7)는 주문이 없는데도 행이 사라지지 않았어요.**
   스칼라 서브쿼리는 바깥 쿼리의 **행 수를 바꾸지 않아요.** 짝이 없으면 NULL이 들어갈 뿐이에요.
   → 결과적으로 **LEFT JOIN과 같은 효과**예요. (1-8 기억나죠?)
2. **똑같이 주문이 0건인데 `MAX()`는 NULL, `COUNT()`는 0이에요.**
   집계 함수는 대상 행이 하나도 없어도 결과를 한 줄 만들어요. 이때 **`COUNT`만 0**이고, `SUM`·`MAX`·`AVG`는 **NULL**이에요.
   → STEP 5에서 함정으로 다시 나와요.

### 3-5. 🔍 심화: 성능은 언제 조심해야 하나

```text
EXPLAIN SELECT m.name, (SELECT COUNT(*) FROM orders o WHERE o.member_id = m.member_id) cnt FROM member m;

| id | select_type        | table | type | key               | ref               |
|  1 | PRIMARY            | m     | ALL  | NULL              | NULL              |
|  2 | DEPENDENT SUBQUERY | o     | ref  | idx_orders_member | study.m.member_id |
```

- `EXPLAIN`을 쿼리 앞에 붙이면 **실행 계획**(DB가 이 쿼리를 어떻게 실행할지)을 보여 줘요.
- `DEPENDENT SUBQUERY` = 바깥 행에 **의존**하는 서브쿼리 = 바깥 행마다 다시 실행된다는 뜻이에요.
- **바깥 행이 많으면** 그만큼 반복돼요. 안쪽 조건 컬럼(`orders.member_id`)에 **인덱스**가 없으면 매번 테이블 전체를 읽어서 아주 느려져요.
- 같은 테이블에서 값이 **2개 이상** 필요할 때 스칼라 서브쿼리를 2개 쓰면 같은 테이블을 2번 읽어요. → STEP 5처럼 인라인 뷰로 한 번에 구하는 게 좋아요.
- 참고로 Oracle에는 같은 입력값의 결과를 재사용하는 **스칼라 서브쿼리 캐싱**이 있어요. MySQL에서는 이 캐싱에 기대지 말고 "행마다 실행된다"고 생각하세요.
- 백엔드 비유: JPA의 **N+1 문제**(목록 1번 조회 + 행마다 1번씩 추가 조회)와 구조가 닮았어요.

---

## STEP 4. 인라인 뷰

### 4-1. 뜻: 쿼리 결과를 "표"처럼 쓰기

FROM 절에는 원래 **테이블 이름**이 들어가죠. 그 자리에 **SELECT문을 괄호로 감싸서** 넣은 것이 **인라인 뷰(Inline View)** 예요.
SELECT의 결과도 결국 **행과 컬럼이 있는 표**라서, 테이블처럼 쓸 수 있거든요.

### 4-2. 첫 예제: 안쪽 쿼리부터 따로 실행해 보기

**1단계. 안쪽 쿼리만 먼저 실행**해서 어떤 표가 나오는지 봐요.

```sql
SELECT category_id, COUNT(*) AS product_cnt
FROM product
GROUP BY category_id;
```

```text
+-------------+-------------+
| category_id | product_cnt |       ← 이 결과를 "t"라는 임시 표라고 생각하면
+-------------+-------------+
|           1 |           4 |
|           2 |           3 |
|           3 |           4 |
|           4 |           3 |
+-------------+-------------+
```

**2단계. 괄호로 감싸서 FROM 자리에 넣고, 이름(t)을 붙여요.**

```sql
SELECT *
FROM (SELECT category_id, COUNT(*) AS product_cnt
        FROM product
       GROUP BY category_id) t         -- ← 인라인 뷰. 이름은 t
WHERE t.product_cnt >= 4;              -- 이제 product_cnt를 진짜 컬럼처럼 쓸 수 있어요
```

```text
+-------------+-------------+
| category_id | product_cnt |
+-------------+-------------+
|           1 |           4 |
|           3 |           4 |
+-------------+-------------+
```

(이 예제는 1-6의 `HAVING`으로도 풀 수 있어요. 여기서는 "쿼리 결과를 표처럼 쓴다"는 감을 잡는 게 목적이에요.)

> 💡 **인라인 뷰 문제를 푸는 요령**
> 1. 안쪽 쿼리를 **먼저 혼자 실행**해서 결과표를 눈으로 확인한다.
> 2. 그 표를 괄호로 감싸고 이름을 붙인다.
> 3. 바깥 쿼리에서 그 표를 테이블처럼 쓴다.

### 4-3. MySQL 규칙: 인라인 뷰에는 이름(별칭)이 꼭 있어야 해요

```sql
SELECT * FROM (SELECT category_id, COUNT(*) FROM product GROUP BY category_id);
-- ERROR 1248 (42000): Every derived table must have its own alias
--                     (모든 파생 테이블에는 별칭이 있어야 합니다)
```

- 괄호 뒤에 `t`나 `AS t`처럼 이름을 꼭 붙이세요. (Oracle은 생략해도 되지만 MySQL은 안 돼요.)
- 안쪽의 `COUNT(*)` 같은 계산 컬럼에도 별칭(`AS product_cnt`)을 붙여야 바깥에서 부르기 편해요.
- MySQL 공식 문서에서는 인라인 뷰를 **Derived Table(파생 테이블)** 이라고 불러요. 에러 메시지에 나온 말이 이거예요.

### 4-4. 쓰는 이유 ① 먼저 요약하고, 나중에 붙이기

> "**그 회원의 평균 주문 금액**보다 큰 주문을 찾아라."

1-6에서 봤듯이 `WHERE total_amount > AVG(total_amount)`는 에러가 나요.
그래서 **회원별 평균표를 먼저 만들고**, 원래 주문 테이블에 **JOIN으로 붙여요**.

```sql
SELECT o.order_id, o.member_id, o.total_amount, a.avg_amount
FROM orders o
JOIN (SELECT member_id, ROUND(AVG(total_amount)) AS avg_amount   -- ① 회원별 평균표 (a)
        FROM orders
       GROUP BY member_id) a
  ON a.member_id = o.member_id                                   -- ② 주문 옆에 "그 회원 평균"을 붙임
WHERE o.total_amount > a.avg_amount                              -- ③ 비교
ORDER BY o.order_id;
```

```text
+----------+-----------+--------------+------------+
| order_id | member_id | total_amount | avg_amount |
+----------+-----------+--------------+------------+
|     1001 |         1 |       209000 |     199000 |
|     1002 |         1 |       329000 |     199000 |
|     1005 |         2 |       189000 |     130567 |
|     1007 |         3 |       167000 |     128000 |
|     1008 |         4 |       248000 |     161250 |
|     1012 |         5 |        98500 |      91250 |
+----------+-----------+--------------+------------+
```

```text
① 인라인 뷰 a (회원별 평균표)
+-----------+------------+
| member_id | avg_amount |
+-----------+------------+
|         1 |     199000 |
|         2 |     130567 |
|       ... |        ... |
+-----------+------------+

② orders와 member_id로 JOIN → 주문마다 "그 회원 평균"이 옆에 붙음
+----------+-----------+--------------+------------+
| order_id | member_id | total_amount | avg_amount |
+----------+-----------+--------------+------------+
|     1001 |         1 |       209000 |     199000 |   ③ 209000 > 199000 → 남김
|     1002 |         1 |       329000 |     199000 |   ③ 329000 > 199000 → 남김
|     1003 |         1 |        59000 |     199000 |   ③  59000 > 199000 → 버림
|      ... |       ... |          ... |        ... |
+----------+-----------+--------------+------------+
```

### 4-5. 쓰는 이유 ② SELECT에서 만든 값을 WHERE에서 쓰고 싶을 때

```sql
SELECT name, price * 0.9 AS sale_price FROM product WHERE sale_price > 100000;
-- ERROR 1054 (42S22): Unknown column 'sale_price' in 'where clause'
```

1-10의 **실행 순서**를 떠올려 보세요. WHERE(2번째)가 SELECT(5번째)보다 **먼저** 실행돼요.
WHERE를 실행하는 시점에는 `sale_price`가 아직 만들어지지 않은 거예요.

인라인 뷰로 감싸면, 바깥 쿼리 입장에서는 `sale_price`가 **이미 만들어진 진짜 컬럼**이 돼요.

```sql
SELECT *
FROM (SELECT name, price * 0.9 AS sale_price FROM product) t
WHERE t.sale_price > 100000;
```

```text
+--------------------+------------+
| name               | sale_price |
+--------------------+------------+
| 무선 이어폰        |   143100.0 |
| 27인치 모니터      |   296100.0 |
| 패딩 점퍼          |   170100.0 |
+--------------------+------------+
```

- `ORDER BY`에서는 별칭을 바로 쓸 수 있어요. ORDER BY(6번째)는 SELECT(5번째) **다음**이니까요.
- 이 예제는 `WHERE price * 0.9 > 100000`처럼 식을 다시 써도 돼요. 하지만 실습 Q8에 나오는 `ROW_NUMBER()` 같은 **윈도 함수**는 WHERE에 직접 쓸 수가 없어서, 인라인 뷰가 꼭 필요해요.

### 4-6. 쓰는 이유 ③ Top-N (SQLD 자격증을 준비한다면)

- **MySQL**에서는 `ORDER BY price DESC LIMIT 3`이면 끝이에요. 인라인 뷰가 필요 없어요.
- **Oracle**(SQLD 시험)은 `ROWNUM`(행 번호)이 **ORDER BY보다 먼저** 매겨져요. 그래서 정렬한 뒤에 자르려면 인라인 뷰가 필요해요.

```sql
-- ❌ Oracle에서 틀린 방법: 아무 3건을 먼저 뽑고, 그 3건만 정렬함
SELECT name, price FROM product WHERE ROWNUM <= 3 ORDER BY price DESC;

-- ✅ Oracle에서 맞는 방법: 인라인 뷰에서 먼저 정렬 → 바깥에서 3건 자르기
SELECT * FROM (SELECT name, price FROM product ORDER BY price DESC) WHERE ROWNUM <= 3;
```

(Oracle 12c부터는 `FETCH FIRST 3 ROWS ONLY`도 쓸 수 있어요. 이 예제는 MySQL에서는 실행되지 않아요.)

### 4-7. 🔍 심화: MySQL은 인라인 뷰를 어떻게 실행할까? (merge vs materialize)

```text
-- (a) 단순한 인라인 뷰
EXPLAIN SELECT * FROM (SELECT product_id, name, price FROM product WHERE price > 50000) t WHERE t.price < 200000;
| id | select_type | table   |
|  1 | SIMPLE      | product |          ← 인라인 뷰가 사라졌다!

-- (b) GROUP BY가 있는 인라인 뷰
EXPLAIN SELECT m.name, s.cnt FROM member m
        LEFT JOIN (SELECT member_id, COUNT(*) cnt FROM orders GROUP BY member_id) s ON s.member_id = m.member_id;
| id | select_type | table      |
|  1 | PRIMARY     | m          |
|  1 | PRIMARY     | <derived2> |      ← 임시 테이블
|  2 | DERIVED     | orders     |
```

- **Merge (a)**: 단순한 인라인 뷰는 MySQL이 바깥 쿼리와 **합쳐서** 평범한 쿼리처럼 실행해요.
- **Materialize (b)**: 집계 함수·윈도 함수, `GROUP BY`, `DISTINCT`, `LIMIT`, `UNION` 등이 있으면 합칠 수 없어요.
  그래서 결과를 **임시 테이블로 만들어 둔 뒤** 사용해요(`DERIVED`, `<derived2>`).
  - 임시 테이블은 클수록 비싸요 → **인라인 뷰 안에서 최대한 걸러서 작게** 만드세요.
  - 원래 임시 테이블에는 인덱스가 없지만, 조인에 필요하면 MySQL이 자동으로 만들기도 해요(`<auto_key0>`).
- 인라인 뷰 안의 `ORDER BY`는 (LIMIT이 없으면) **최종 순서를 보장하지 않아요.** 최종 정렬은 항상 **바깥**에서 하세요.

---

## STEP 5. 오늘의 핵심: 두 방법 비교하기

"회원별 주문 건수(주문 없는 회원도 포함)"를 **두 가지 방법**으로 만들어 볼게요.

```sql
-- (A) 스칼라 서브쿼리  (STEP 3-3과 같은 쿼리)
SELECT m.member_id, m.name,
       (SELECT COUNT(*) FROM orders o WHERE o.member_id = m.member_id) AS order_cnt
FROM member m;

-- (B) 인라인 뷰 + LEFT JOIN
SELECT m.member_id, m.name,
       COALESCE(s.order_cnt, 0) AS order_cnt
FROM member m
LEFT JOIN (SELECT member_id, COUNT(*) AS order_cnt     -- 회원별 주문 건수표 (s)
             FROM orders
            GROUP BY member_id) s
  ON s.member_id = m.member_id;
```

두 결과는 똑같아요. 그런데 (B)에는 왜 `LEFT JOIN`과 `COALESCE`가 필요할까요?

```text
(B)에서 COALESCE를 빼고 s.order_cnt를 그대로 보면(raw_cnt):
+-----------+-----------+-----------+---------+
| member_id | name      | order_cnt | raw_cnt |
+-----------+-----------+-----------+---------+
|         6 | 강하은    |         1 |       1 |
|         7 | 윤시우    |         0 |    NULL |   ← 인라인 뷰 s에 7번 회원 행이 아예 없음 → NULL
|         8 | 임하준    |         0 |    NULL |
+-----------+-----------+-----------+---------+
```

- 인라인 뷰 `s`는 **주문이 있는 회원만** 갖고 있어요(`orders`에서 만든 표니까요).
  그냥 `JOIN`하면 윤시우·임하준이 **사라져요.** → 그래서 `LEFT JOIN`
- `LEFT JOIN`으로 살린 행은 `s.order_cnt`가 **NULL**이에요. 하지만 (A)의 `COUNT`는 **0**이었죠. → 그래서 `COALESCE(…, 0)`

### 비교 정리

| 관점         | (A) 스칼라 서브쿼리                  | (B) 인라인 뷰 + JOIN              |
|--------------|--------------------------------------|-----------------------------------|
| 짝이 없는 행 | 자동으로 남음 (COUNT는 0)            | LEFT JOIN을 써야 남음 + NULL 처리 |
| 값이 여러 개 | 값마다 서브쿼리 (같은 테이블 반복)   | 한 번 요약해서 같이 꺼냄          |
| 실행 방식    | 바깥 **행 하나씩** 반복              | **전체를 한 번에** 요약           |
| 유리할 때    | 결과 행이 **적을 때** (상세, 페이징) | 결과 행이 **많을 때** (통계)      |
| 읽기         | 짧고 직관적                          | 길지만 구조가 분명                |

> 💡 **면접에서 이렇게 답하면 좋아요.**
> "상황에 따라 다릅니다. 기준은 바깥 결과 행 수예요. 행이 적으면 스칼라 서브쿼리가 간단하고 충분히 빠르고,
> 행이 많거나 같은 테이블에서 여러 값을 가져와야 하면 인라인 뷰로 한 번에 요약해서 조인하는 게 유리합니다."

> 💡 **실무 패턴: 둘을 섞어 쓰기.** 인라인 뷰로 **10건만 먼저 남기고**, 그 10건에만 스칼라 서브쿼리를 붙이면
> 서브쿼리는 **딱 10번**만 실행돼요. → 실습 Q9

---

## 🔍 심화: 백엔드 개발자 관점 (JPA와 연결)

- JPA 표준 JPQL은 서브쿼리를 전통적으로 **WHERE / HAVING 절**에서만 정의해 왔어요.
  Hibernate 6(Spring Boot 3)부터는 HQL에서 **FROM 절 서브쿼리**도 쓸 수 있어요.
- Querydsl(JPA)은 JPQL 기반이라 FROM 절 서브쿼리를 지원하지 않아요. 그래서 실무에서는 보통 이렇게 해요.
  1. 조인으로 바꿔서 풀 수 있는지 먼저 검토한다
  2. 쿼리를 2개로 나누고 애플리케이션에서 합친다
  3. 네이티브 쿼리로 작성한다
- 면접 꼬리질문 대비: **"JPA를 쓰는데 인라인 뷰가 필요하면 어떻게 하셨나요?"**

---

## 오늘의 3줄 요약

1. **서브쿼리** = 괄호 안의 SELECT문. 안쪽 결과를 바깥 쿼리가 가져다 쓴다.
2. **스칼라 서브쿼리**(SELECT 절) = 값 하나. 짝이 없으면 NULL이라 행이 사라지지 않지만, 바깥 행마다 실행된다.
   **인라인 뷰**(FROM 절) = 쿼리 결과를 표처럼 쓴다. MySQL은 별칭 필수. "먼저 요약 → 나중에 JOIN"에 쓴다.
3. 바깥 행이 **적으면 스칼라**, **많으면 인라인 뷰 + JOIN**. 둘을 서로 바꿔 쓸 수 있어야 한다.

## 다음 할 일

1. [`practice.sql`](practice.sql) 풀기: **준비운동 W1~W6 → Q1~Q7** (필수), Q8~Q9 (도전)
2. [`interview.md`](interview.md) 질문에 **소리 내서** 답해 보기 (답을 펼치기 전에!)
3. 풀이를 저장하고 **"채점해줘"** 라고 보내기
