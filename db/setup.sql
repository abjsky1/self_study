-- =========================================================
-- Self Study 실습 DB 만들기 : 간단한 쇼핑몰 (스키마 + 데이터)
--   member ─< orders ─< order_item >─ product >─ category
--
-- 실행 방법 : README의 "실습 DB" 참고 (파일 전체를 한 번에 실행)
-- 이미 study DB가 있으면 아래 CREATE DATABASE에서 에러가 나고 멈춥니다.
--   (기존 데이터를 덮어쓰지 않도록 IF NOT EXISTS를 일부러 뺐어요)
-- =========================================================
SET NAMES utf8mb4;
CREATE DATABASE study DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE study;
CREATE TABLE category (
    category_id   INT          PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL
);

CREATE TABLE product (
    product_id    INT          PRIMARY KEY,
    category_id   INT          NOT NULL,
    name          VARCHAR(100) NOT NULL,
    price         INT          NOT NULL,
    CONSTRAINT fk_product_category FOREIGN KEY (category_id) REFERENCES category (category_id)
);

CREATE TABLE member (
    member_id     INT          PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL,
    grade         VARCHAR(10)  NOT NULL,          -- BASIC / SILVER / GOLD
    joined_at     DATE         NOT NULL
);

CREATE TABLE orders (                              -- ORDER는 예약어라 복수형 사용
    order_id      INT          PRIMARY KEY,
    member_id     INT          NOT NULL,
    status        VARCHAR(20)  NOT NULL,          -- COMPLETED / CANCELLED
    total_amount  INT          NOT NULL,          -- 주문 총액 (order_item 합계와 일치)
    ordered_at    DATETIME     NOT NULL,
    CONSTRAINT fk_orders_member FOREIGN KEY (member_id) REFERENCES member (member_id),
    INDEX idx_orders_member (member_id)
);

CREATE TABLE order_item (
    order_item_id INT          PRIMARY KEY,
    order_id      INT          NOT NULL,
    product_id    INT          NOT NULL,
    quantity      INT          NOT NULL,
    unit_price    INT          NOT NULL,          -- 주문 당시 가격
    CONSTRAINT fk_item_orders  FOREIGN KEY (order_id)   REFERENCES orders (order_id),
    CONSTRAINT fk_item_product FOREIGN KEY (product_id) REFERENCES product (product_id),
    INDEX idx_item_order (order_id),
    INDEX idx_item_product (product_id)
);


-- =========================================================
-- 실습 데이터
--  * 일부러 넣어 둔 "함정" 데이터
--    - 반려동물(5) 카테고리 : 상품이 하나도 없음
--    - 윤시우(7), 임하준(8) : 주문이 한 건도 없음
--    - 강하은(6)            : 주문은 있지만 전부 취소(CANCELLED)
-- =========================================================

INSERT INTO category (category_id, name) VALUES
(1, '전자기기'),
(2, '도서'),
(3, '의류'),
(4, '식품'),
(5, '반려동물');

INSERT INTO product (product_id, category_id, name, price) VALUES
(101, 1, '무선 이어폰',        159000),
(102, 1, '기계식 키보드',       89000),
(103, 1, '27인치 모니터',      329000),
(104, 1, 'USB-C 허브',          39000),
(201, 2, '데이터베이스 개론',   32000),
(202, 2, '스프링 백엔드 입문',  27000),
(203, 2, '알고리즘 문제 해결',  35000),
(301, 3, '후드 티셔츠',         49000),
(302, 3, '청바지',              59000),
(303, 3, '패딩 점퍼',          189000),
(304, 3, '양말 3종 세트',        9900),
(401, 4, '원두 커피 1kg',       25000),
(402, 4, '닭가슴살 30팩',       42000),
(403, 4, '견과류 선물세트',     33000);

INSERT INTO member (member_id, name, grade, joined_at) VALUES
(1, '김민준', 'GOLD',   '2025-03-02'),
(2, '이서연', 'SILVER', '2025-05-17'),
(3, '박지호', 'BASIC',  '2025-08-09'),
(4, '최수아', 'GOLD',   '2025-01-20'),
(5, '정도윤', 'BASIC',  '2026-02-11'),
(6, '강하은', 'SILVER', '2026-06-30'),
(7, '윤시우', 'BASIC',  '2026-10-05'),
(8, '임하준', 'BASIC',  '2026-11-28');

INSERT INTO orders (order_id, member_id, status, total_amount, ordered_at) VALUES
(1001, 1, 'COMPLETED', 209000, '2026-09-03 10:12:00'),
(1002, 1, 'COMPLETED', 329000, '2026-10-15 21:40:00'),
(1003, 1, 'COMPLETED',  59000, '2026-12-01 09:05:00'),
(1004, 2, 'COMPLETED', 127700, '2026-09-20 14:30:00'),
(1005, 2, 'CANCELLED', 189000, '2026-10-02 11:11:00'),
(1006, 2, 'COMPLETED',  75000, '2026-11-11 20:00:00'),
(1007, 3, 'COMPLETED', 167000, '2026-10-08 08:45:00'),
(1008, 4, 'COMPLETED', 248000, '2026-08-14 16:20:00'),
(1009, 4, 'COMPLETED', 159000, '2026-09-28 13:00:00'),
(1010, 4, 'COMPLETED', 110000, '2026-11-03 19:25:00'),
(1011, 4, 'COMPLETED', 128000, '2026-12-08 22:10:00'),
(1012, 5, 'COMPLETED',  98500, '2026-11-20 12:00:00'),
(1013, 5, 'CANCELLED',  84000, '2026-11-21 09:30:00'),
(1014, 6, 'CANCELLED', 329000, '2026-12-05 15:45:00'),
(1015, 3, 'COMPLETED',  89000, '2026-12-09 18:00:00');

INSERT INTO order_item (order_item_id, order_id, product_id, quantity, unit_price) VALUES
( 1, 1001, 101, 1, 159000),
( 2, 1001, 401, 2,  25000),
( 3, 1002, 103, 1, 329000),
( 4, 1003, 202, 1,  27000),
( 5, 1003, 201, 1,  32000),
( 6, 1004, 301, 2,  49000),
( 7, 1004, 304, 3,   9900),
( 8, 1005, 303, 1, 189000),
( 9, 1006, 402, 1,  42000),
(10, 1006, 403, 1,  33000),
(11, 1007, 104, 2,  39000),
(12, 1007, 102, 1,  89000),
(13, 1008, 303, 1, 189000),
(14, 1008, 302, 1,  59000),
(15, 1009, 101, 1, 159000),
(16, 1010, 401, 3,  25000),
(17, 1010, 203, 1,  35000),
(18, 1011, 102, 1,  89000),
(19, 1011, 104, 1,  39000),
(20, 1012, 304, 5,   9900),
(21, 1012, 301, 1,  49000),
(22, 1013, 402, 2,  42000),
(23, 1014, 103, 1, 329000),
(24, 1015, 401, 1,  25000),
(25, 1015, 201, 2,  32000);
