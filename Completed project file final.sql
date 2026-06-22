CREATE TABLE orders (
    order_id INT NOT NULL PRIMARY KEY,
    order_date DATE NOT NULL,
    order_time TIME NOT NULL
);

CREATE TABLE order_details (
    order_detail_id INT NOT NULL PRIMARY KEY,
    order_id INT NOT NULL,
    pizza_id TEXT NOT NULL,
    quantity INT NOT NULL
);
ALTER TABLE order_details
MODIFY pizza_id VARCHAR(50);

ALTER TABLE pizza_types
MODIFY category VARCHAR(50);

ALTER TABLE pizza_types
MODIFY name VARCHAR(100);

ALTER TABLE pizza_types
MODIFY pizza_type_id VARCHAR(50);

-- Indexes
CREATE INDEX idx_order_date
ON orders(order_date);

CREATE INDEX idx_pizza_id
ON order_details(pizza_id);

CREATE INDEX idx_category
ON pizza_types(category);

-- Role-Based Access Control
CREATE USER 'admin_user'@'localhost'
IDENTIFIED BY 'admin123';

CREATE USER 'manager_user'@'localhost'
IDENTIFIED BY 'manager123';

CREATE USER 'employee_user'@'localhost'
IDENTIFIED BY 'employee123';
-- Admin Rights
GRANT ALL PRIVILEGES
ON pizza_sales.*
TO 'admin_user'@'localhost';
-- Manager Rights
GRANT SELECT
ON pizza_sales.*
TO 'manager_user'@'localhost';
-- Employee Rights
GRANT SELECT, INSERT
ON pizza_sales.orders
TO 'employee_user'@'localhost';

GRANT SELECT, INSERT
ON pizza_sales.order_details
TO 'employee_user'@'localhost';

-- Views
-- -Total Revenue View
CREATE VIEW vw_total_revenue AS
SELECT
SUM(od.quantity * p.price)
AS TotalRevenue
FROM order_details od
JOIN pizzas p
ON od.pizza_id = p.pizza_id;
-- -Top Selling Pizza View
CREATE VIEW vw_top_pizzas AS
SELECT
pt.name,
SUM(od.quantity) AS TotalQuantity
FROM order_details od
JOIN pizzas p
ON od.pizza_id = p.pizza_id
JOIN pizza_types pt
ON p.pizza_type_id = pt.pizza_type_id
GROUP BY pt.name;

-- Stored Procedures
-- -Total Revenue Procedure
DELIMITER $$

CREATE PROCEDURE GetTotalRevenue()
BEGIN
    SELECT
    SUM(od.quantity * p.price)
    AS TotalRevenue
    FROM order_details od
    JOIN pizzas p
    ON od.pizza_id = p.pizza_id;
END $$

DELIMITER ;
CALL GetTotalRevenue();

-- -Category Revenue Procedure
DELIMITER $$

CREATE PROCEDURE CategoryRevenue()
BEGIN

SELECT
pt.category,
SUM(od.quantity * p.price)
AS Revenue

FROM order_details od

JOIN pizzas p
ON od.pizza_id = p.pizza_id

JOIN pizza_types pt
ON p.pizza_type_id = pt.pizza_type_id

GROUP BY pt.category;

END $$

DELIMITER ;
CALL CategoryRevenue();

-- Triggers
-- -Log Table
CREATE TABLE order_log (

log_id INT AUTO_INCREMENT PRIMARY KEY,

order_id INT,

action_time TIMESTAMP
DEFAULT CURRENT_TIMESTAMP

);
-- -Trigger
DELIMITER $$

CREATE TRIGGER trg_after_order_insert

AFTER INSERT

ON orders

FOR EACH ROW

BEGIN

INSERT INTO order_log(order_id)

VALUES(NEW.order_id);

END $$

DELIMITER ;

-- Window Functions
-- -Revenue Ranking
SELECT

pt.name,

SUM(od.quantity * p.price)
AS Revenue,

RANK() OVER(

ORDER BY
SUM(od.quantity * p.price) DESC

) AS PizzaRank

FROM order_details od

JOIN pizzas p
ON od.pizza_id = p.pizza_id

JOIN pizza_types pt
ON p.pizza_type_id = pt.pizza_type_id

GROUP BY pt.name;

-- -Dense Rank
SELECT

pt.name,

SUM(od.quantity * p.price)
AS Revenue,

DENSE_RANK() OVER(

ORDER BY
SUM(od.quantity * p.price) DESC

) AS RankNo

FROM order_details od

JOIN pizzas p
ON od.pizza_id = p.pizza_id

JOIN pizza_types pt
ON p.pizza_type_id = pt.pizza_type_id

GROUP BY pt.name;

-- Transaction Management
-- -Commit 
START TRANSACTION;

INSERT INTO orders

VALUES

(1001,CURDATE(),CURTIME());

COMMIT;

-- -Rollback
START TRANSACTION;

INSERT INTO orders

VALUES

(1002,CURDATE(),CURTIME());

ROLLBACK;

-- -Savepoint
START TRANSACTION;

INSERT INTO orders

VALUES

(1003,CURDATE(),CURTIME());

SAVEPOINT sp1;

INSERT INTO orders

VALUES

(1004,CURDATE(),CURTIME());

ROLLBACK TO sp1;

COMMIT;


-- Retrieve the total number of orders placed.
SELECT 
    COUNT(order_id) AS total_orders
FROM
    orders;

-- Calculate the total revenue generated from pizza sales.
SELECT 
    SUM(o.quantity * p.price) AS total_revenue
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id;

-- Identify the highest-priced pizza.
SELECT 
    t.name, p.price
FROM
    pizza_types t
        JOIN
    pizzas p ON t.pizza_type_id = p.pizza_type_id
ORDER BY price DESC
LIMIT 1;

-- Identify the most common pizza size ordered.
SELECT 
    p.size, COUNT(o.order_detail_id) AS quantity
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id
GROUP BY size
ORDER BY COUNT(o.order_detail_id) DESC
LIMIT 1;

-- List the top 5 most ordered pizza types along with their quantities.
SELECT 
    t.name, SUM(o.quantity)
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id
        JOIN
    pizza_types t ON t.pizza_type_id = p.pizza_type_id
GROUP BY t.name
ORDER BY SUM(o.quantity) DESC
LIMIT 5;

-- Join the necessary tables to find the total quantity of each pizza category ordered.
SELECT 
    t.category, SUM(o.quantity)
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id
        JOIN
    pizza_types t ON t.pizza_type_id = p.pizza_type_id
GROUP BY t.category;

-- Determine the distribution of orders by hour of the day.
SELECT 
    HOUR(order_time), COUNT(order_id)
FROM
    orders
GROUP BY HOUR(order_time);

-- Join relevant tables to find the category-wise distribution of pizzas.
SELECT 
    category, COUNT(name)
FROM
    pizza_types
GROUP BY category;

-- Group the orders by date and calculate the average number of pizzas ordered per day.
SELECT 
    ROUND(AVG(quantity), 0)
FROM
    (SELECT 
        o.order_date, SUM(d.quantity) AS quantity
    FROM
        order_details d
    JOIN orders o ON o.order_id = d.order_id
    GROUP BY o.order_date) AS order_quantity;
    
-- Determine the top 3 most ordered pizza types based on revenue.
SELECT 
    t.name, ROUND(SUM(p.price * o.quantity), 2) AS revenue
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id
        JOIN
    pizza_types t ON t.pizza_type_id = p.pizza_type_id
GROUP BY t.name
ORDER BY revenue DESC
LIMIT 3;

-- Calculate the percentage contribution of each pizza type to total revenue.
SELECT 
    t.category, ROUND((SUM(p.price * o.quantity) / (SELECT 
    SUM(o.quantity * p.price) AS total_revenue
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id)) * 100, 2) AS revenue
FROM
    order_details o
        JOIN
    pizzas p ON o.pizza_id = p.pizza_id
        JOIN
    pizza_types t ON t.pizza_type_id = p.pizza_type_id
GROUP BY t.category
ORDER BY revenue DESC;

