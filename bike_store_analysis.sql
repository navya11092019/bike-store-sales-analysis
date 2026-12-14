Create schema Bike_store_analysis;
USE bike_store_analysis;

SELECT
    s.store_id,
    s.store_name,
    ROUND(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
        2
    ) AS total_revenue
FROM stores s
JOIN orders o
    ON s.store_id = o.store_id
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    s.store_id,
    s.store_name
ORDER BY total_revenue DESC;

SELECT
    DATE_FORMAT(o.order_date, '%Y-%m') AS order_month,
    ROUND(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
        2
    ) AS total_revenue,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_date >= '2018-06-01'
  AND o.order_date < '2018-07-01'
GROUP BY DATE_FORMAT(o.order_date, '%Y-%m');
SELECT
    ROUND(
        SUM(quantity * list_price * (1 - discount)),
        2
    ) AS total_revenue
FROM order_items;


SELECT
    o.store_id,
    ROUND(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
        2
    ) AS total_revenue
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY o.store_id
ORDER BY o.store_id;

SELECT
    order_id,
    item_id,
    COUNT(*) AS row_count
FROM order_items
GROUP BY order_id, item_id
HAVING COUNT(*) > 1;


SELECT
    order_id,
    COUNT(*) AS row_count
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;


SELECT
    COUNT(DISTINCT o.order_id) AS orders_without_store,
    ROUND(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
        2
    ) AS revenue_without_store
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
LEFT JOIN stores s
    ON o.store_id = s.store_id
WHERE s.store_id IS NULL;

use bike_store_analysis;

SELECT e.store_name AS Store_name, p.product_name AS Product_name, t.quantity AS Current_stock_quantity
FROM stocks t
JOIN Products p
	ON t.product_id = p.product_id
JOIN Stores e
	ON e.store_id = t.store_id
WHERE t.quantity < 10
ORDER BY t.quantity ASC;

SELECT e.store_name AS Store_name, p.product_name AS Product_name, t.quantity AS Current_stock_quantity
FROM stocks t
JOIN Products p
	ON t.product_id = p.product_id
JOIN Stores e
	ON e.store_id = t.store_id
WHERE t.quantity = 0;


USE bike_store_analysis;

WITH Sales_by_store_product AS (
    SELECT
        o.store_id,
        oi.product_id,
        SUM(oi.quantity) AS Total_quantity_sold,
        ROUND(
            SUM(
                oi.quantity * oi.list_price * (1 - oi.discount)
            ),
            2
        ) AS Total_revenue
    FROM orders o
    JOIN order_items oi
        ON oi.order_id = o.order_id
    GROUP BY
        o.store_id,
        oi.product_id
),

Stock_by_store_product AS (
    SELECT
        store_id,
        product_id,
        SUM(quantity) AS Current_stock_quantity
    FROM stocks
    GROUP BY
        store_id,
        product_id
)

SELECT
    s.store_id,
    st.store_name,
    p.product_id,
    p.product_name,
    s.Total_quantity_sold,
    s.Total_revenue,
    COALESCE(stock.Current_stock_quantity, 0)
        AS Current_stock_quantity
FROM Sales_by_store_product s
JOIN Stock_by_store_product stock
    ON stock.store_id = s.store_id
    AND stock.product_id = s.product_id
JOIN stores st
    ON st.store_id = s.store_id
JOIN products p
    ON p.product_id = s.product_id
WHERE s.Total_quantity_sold > 50
  AND stock.Current_stock_quantity < 10
ORDER BY
    s.Total_quantity_sold DESC;

USE bike_store_analysis;

WITH Monthly_Revenue AS (
    SELECT
        DATE_FORMAT(o.order_date, '%Y-%m') AS Year_and_month,
        SUM(
            oi.quantity * oi.list_price * (1 - oi.discount)
        ) AS Monthly_Revenue
    FROM orders o
    JOIN order_items oi
        ON o.order_id = oi.order_id
    GROUP BY DATE_FORMAT(o.order_date, '%Y-%m')
),

Previous_Month AS (
    SELECT
        Year_and_month,
        Monthly_Revenue,
        LAG(Monthly_Revenue) OVER (
            ORDER BY Year_and_month
        ) AS Previous_Month_Revenue
    FROM Monthly_Revenue
)

SELECT
    Year_and_month,
    ROUND(Monthly_Revenue, 2) AS Monthly_Revenue,
    ROUND(Previous_Month_Revenue, 2) AS Previous_Month_Revenue,
    ROUND(
        (Monthly_Revenue - Previous_Month_Revenue)
        / NULLIF(Previous_Month_Revenue, 0) * 100,
        2
    ) AS MoM_Growth_Percentage
FROM Previous_Month
ORDER BY Year_and_month;



WITH Order_revenue AS(
SELECT Order_id, Product_id, (quantity*list_price*(1-discount)) AS Revenue
FROM Order_items),
Brand_revenue AS (
SELECT b.Brand_name AS Brand_name, sum(r.revenue) AS Revenue
FROM Brands b
JOIN Products p
	ON p.brand_id = b.brand_id
JOIN Order_revenue r
	ON r.product_id = p.product_id
GROUP BY b.Brand_name)
SELECT Brand_name, Revenue, (revenue*100/sum(revenue) Over()) AS Percentage_contribution_on_revenue, dense_rank() OVER(order by revenue DESC) AS Revenue_rank_for_each_brand
FROM Brand_revenue;
USE Bike_store_analysis;
WITH Store_details AS(
SELECT Order_id, (quantity*list_price*(1-discount)) AS total_Revenue
FROM Order_items),
Store_names AS (
SELECT s.Store_name AS Store, sum(d.total_revenue) AS Store_revenue
FROM Store_details d
JOIN Orders o
	ON o.order_id = d.order_id
JOIN Stores s
	ON s.store_id = o.store_id
GROUP BY s.store_name)
SELECT n.store, n.store_revenue, (n.store_revenue*100/sum(n.store_revenue) over()) AS Percentage_contribution, (n.store_revenue-AVG(n.store_revenue)over()) AS DIFF_AVG, dense_rank() OVER( ORDER BY n.Store_revenue DESC) as Rank_store
FROM Store_names n;




USE Bike_store_analysis;
WITH Customer_details AS(
SELECT Customer_id, concat(first_name, " ", Last_name) AS customer_name
FROM Customers)
SELECT c.customer_id as Customer_id, c.customer_name AS Customer_name, count(distinct s.order_id) AS Total_number_of_orders_placed, SUM(o.quantity * o.list_price * (1 - o.discount)) as Total_revenue, 
CASE  
	WHEN count(distinct s.order_id) = 1 THEN 'One-time Customer'
    ELSE 'Repeat Customer'
    END AS Customer_category
FROM Customer_details c
JOIN orders s
	on s.customer_id = c.customer_id
JOIN Order_items o
	on o.order_id = s.order_id
GROUP BY c.customer_name, c.customer_id
ORDER BY Total_number_of_orders_placed DESC;

WITH Customer_product AS (
SELECT p.product_id as product_id, p.product_name AS Product_name, c.category_name AS Category_name
FROM Products p
JOIN Categories c
	ON p.category_id = c.category_id),
Category_details AS( 
SELECT t.product_name as Product, t.category_name as Category, SUM(o.quantity*o.list_price*(1-o.discount)) AS Total_revenue, dense_rank() over( partition by t.category_name ORDER BY SUM(o.quantity*o.list_price*(1-o.discount)) DESC) AS Revenue_rank
FROM Customer_product t
JOIN Order_items o
	ON t.product_id = o.product_id
GROUP BY t.product_name, t.category_name)
SELECT * FROM Category_details 
WHERE Revenue_rank <=3
ORDER BY Category, Revenue_rank
;


USE bike_store_analysis;

WITH Customer_details AS (
    SELECT
        c.customer_id AS Customer_ID,
        CONCAT(c.first_name, ' ', c.last_name) AS Customer_Name,
        COUNT(DISTINCT o.order_id) AS Total_orders,
        ROUND(
            SUM(i.quantity * i.list_price * (1 - i.discount)),
            2
        ) AS Total_revenue,
        COUNT(DISTINCT YEAR(o.order_date)) AS Purchase_years
    FROM Customers c
    JOIN Orders o
        ON o.customer_id = c.customer_id
    JOIN Order_items i
        ON i.order_id = o.order_id
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
)

SELECT
    Customer_ID,
    Customer_Name,
    Total_orders,
    Total_revenue,
    Purchase_years,
    CASE
        WHEN Purchase_years = 1 THEN 'One-Year Customer'
        ELSE 'Multi-Year Customer'
    END AS Customer_retention_category
FROM Customer_details
ORDER BY
    Purchase_years DESC,
    Total_revenue DESC;
    

USE Bike_store_analysis;
WITH Customer_details AS(
SELECT c.Customer_id, concat(c.first_name,' ',c.last_name) AS Customer_name, COUNT(DISTINCT o.Order_id) AS Total_orders, ROUND(SUM(i.quantity*i.list_price*(1-i.discount)),2) AS Customer_lifetime_Revenue 
FROM Customers c
JOIN Orders o
	ON o.customer_id = c.customer_id
JOIN Order_items i
	on i.order_id = o.order_id
GROUP BY concat(c.first_name,' ',c.last_name), c.customer_id),
Average_revenue AS(
SELECT Avg(Customer_lifetime_revenue) AS Avg_revenue
FROM Customer_details)
SELECT d.customer_id AS ID, d.customer_name AS Customer_name, d.total_orders, d.Customer_lifetime_revenue, dense_rank() over( order by d.customer_lifetime_revenue DESC) AS Rank_customer,
CASE 
	WHEN d.customer_lifetime_revenue > a.Avg_revenue THEN 'High_value'
    ELSE 'Standard_value'
    END AS Customer_segment
FROM Customer_details d
CROSS JOIN Average_revenue a
ORDER BY d.Customer_lifetime_Revenue DESC;

WITH Product_details AS(
SELECT p.product_id AS Product_id, p.product_name AS Product_name, ROUND(sum(o.quantity*o.list_price*(1-o.discount)),2) AS Total_revenue_per_product, round((sum(o.quantity*o.list_price*(1-o.discount))*100)/sum(sum(o.quantity*o.list_price*(1-o.discount))) OVER(),2) AS Percentage_revenue 
FROM Products p
JOIN Order_items o
	ON o.product_id = p.product_id
GROUP BY p.product_id, p.product_name)
SELECT *, DENSE_RANK() OVER( ORDER BY Total_revenue_per_product DESC) AS Ranking_product, ROUND(SUM(Total_revenue_per_product) over(ORDER BY Total_revenue_per_product DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW),2) AS customer_running_total
FROM Product_details
ORDER BY Total_revenue_per_product DESC;

USE bike_store_analysis;
WITH Category_details AS (
SELECT c.category_name as category, date_format(o.order_date, '%Y-%m') AS Order_month, ROUND(SUM(i.quantity*i.list_price*(1-i.discount)),2) AS Monthly_revenue, LAG(round(SUM(i.quantity*i.list_price*(1-i.discount)),2),1,0 ) OVER( Partition by c.category_name ORDER BY date_format(o.order_date, '%Y-%m') ASC) AS Previous_month_revenue
FROM Categories c
JOIN Products p
ON p.category_id = c.category_id
JOIN Order_items i
	ON i.product_id = p.product_id
JOIN Orders o
	ON i.order_id = o.order_id
GROUP BY c.category_name, date_format(o.order_date, '%Y-%m'))
SELECT *, round(((Monthly_revenue-Previous_month_revenue)/NULLIF(Previous_month_revenue,0)*100),2) AS MOM_GROWTH
FROM Category_details;


WITH Monthly_Category_Revenue AS (
    SELECT
        c.category_name AS Category,
        DATE_FORMAT(o.order_date, '%Y-%m') AS Order_month,
        SUM(
            i.quantity * i.list_price * (1 - i.discount)
        ) AS Monthly_revenue
    FROM Categories c
    JOIN Products p
        ON p.category_id = c.category_id
    JOIN Order_items i
        ON i.product_id = p.product_id
    JOIN Orders o
        ON i.order_id = o.order_id
    GROUP BY
        c.category_name,
        DATE_FORMAT(o.order_date, '%Y-%m')
),
Category_details AS (
    SELECT
        Category,
        Order_month,
        Monthly_revenue,
        LAG(Monthly_revenue) OVER (
            PARTITION BY Category
            ORDER BY Order_month
        ) AS Previous_month_revenue
    FROM Monthly_Category_Revenue
)
SELECT
    Category,
    Order_month,
    ROUND(Monthly_revenue, 2) AS Monthly_revenue,
    ROUND(Previous_month_revenue, 2) AS Previous_month_revenue,
    ROUND(
        (Monthly_revenue - Previous_month_revenue)
        / NULLIF(Previous_month_revenue, 0) * 100,
        2
    ) AS MOM_growth_percentage
FROM Category_details
ORDER BY Category, Order_month;
USE bike_store_analysis;
WITH Revenue AS(
SELECT s.Store_id AS ID, s.store_name AS Store_name, Round(Sum(i.Quantity*i.list_price*(1-i.discount)),2) as store_Revenue
FROM stores s
JOIN Orders o
	on o.store_id = s.store_id
JOIN Order_items i
	on i.order_id = o.order_id
GROUP BY s.store_id, s.store_name),
Highest_revenue as (
SELECT MAX(Store_REVENUE) as Highest_revenue FROM Revenue)
SELECT r.ID AS ID, r.Store_name AS Store_name, r.store_revenue AS Store_revenue, ROUND((r.Store_revenue*100)/sum(r.Store_revenue) over(),2) AS Percentage_contribution, DENSE_RANK() over(ORDER BY r.Store_revenue DESC) AS Store_rank, round((r.Store_revenue-h.Highest_revenue),2) as Difference_from_top_store
FROM Revenue r
CROSS JOIN Highest_revenue h
ORDER BY r.Store_revenue DESC;  


USE bike_store_analysis;

WITH Stock_by_store_product AS (
    SELECT
        store_id,
        product_id,
        SUM(quantity) AS Current_stock_quantity
    FROM stocks
    GROUP BY store_id, product_id
),

Sales_by_store_product AS (
    SELECT
        o.store_id,
        oi.product_id,
        SUM(oi.quantity) AS Total_quantity_sold,
        ROUND(
            SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
            2
        ) AS Total_revenue_at_store
    FROM orders o
    JOIN order_items oi
        ON oi.order_id = o.order_id
    GROUP BY
        o.store_id,
        oi.product_id
),

Store_details AS (
    SELECT
        t.store_id AS Store_id,
        t.store_name AS Store_name,
        p.product_id,
        p.product_name AS Product_name,
        sb.Current_stock_quantity,
        COALESCE(s.Total_quantity_sold, 0) AS Total_quantity_sold,
        COALESCE(s.Total_revenue_at_store, 0) AS Total_revenue_at_store
    FROM stores t
    JOIN Stock_by_store_product sb
        ON sb.store_id = t.store_id
    JOIN products p
        ON p.product_id = sb.product_id
    LEFT JOIN Sales_by_store_product s
        ON s.store_id = t.store_id
        AND s.product_id = p.product_id
)

SELECT
    *,
    CASE
        WHEN Current_stock_quantity = 0
            THEN 'OUT_OF_STOCK'
        WHEN Total_quantity_sold > 50
             AND Current_stock_quantity < 10
            THEN 'High Sales & Low Stock'
        WHEN Total_quantity_sold > 50
             AND Current_stock_quantity >= 10
            THEN 'High Sales'
        ELSE 'Normal'
    END AS Inventory_risk_category
FROM Store_details
ORDER BY Store_id, Product_id;





USE bike_store_analysis;

WITH Customer_details AS (
    SELECT
        c.Customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS Customer_name,
        ROUND(
            SUM(i.quantity * i.list_price * (1 - i.discount)), 2
        ) AS Total_revenue,
        DENSE_RANK() OVER (
            ORDER BY SUM(i.quantity * i.list_price * (1 - i.discount)) DESC
        ) AS Revenue_rank
    FROM Customers c
    JOIN Orders o
        ON o.customer_id = c.customer_id
    JOIN Order_items i
        ON i.order_id = o.order_id
    GROUP BY c.customer_id, c.first_name, c.last_name
),
Customer_contribution AS (
    SELECT
        *,
        ROUND(
            Total_revenue * 100.0 / SUM(Total_revenue) OVER (),
            2
        ) AS Percentage_contribution
    FROM Customer_details
)
SELECT *
FROM Customer_contribution
WHERE Revenue_rank <= 20
ORDER BY Revenue_rank;

WITH Customer_year AS(
select o.customer_id AS Customer_id, Year(o.Order_date) AS Purchased_year, sum(i.quantity*i.list_price*(1-i.discount)) AS Total_revenue
FROM Orders o
JOIN Order_items i
	ON o.order_id = i.order_id
GROUP BY o.customer_id, Year(o.Order_date)),
Customer_details AS(
select c.customer_id, concat(c.first_name,' ',c.last_name) AS Customer_name, MIN(y.purchased_year) as First_Purchase_Year, MAX(y.purchased_year) AS Most_Recent_Purchase_Year, COUNT(DISTINCT y.purchased_year) as Number_of_Different_Years_with_Purchases, SUM(y.total_revenue) AS Total_revenue
FROM Customers c
join customer_year y
	ON y.customer_id = c.customer_id
GROUP BY c.customer_id, concat(c.first_name,' ',c.last_name)),
Year_details AS(
select *, Case 
when Number_of_Different_Years_with_Purchases = 1 THEN 'Single-Year Customer'
ELSE 'Multi-Year Customer'
END AS customer_retetion_category
from Customer_details)
SELECT * FROM Year_details 
order by Number_of_Different_Years_with_Purchases DESC, Total_revenue DESC;

WITH Year_details AS(
select Date_format(o.Order_date, '%Y-%m') Name_of_year, ROUND(SUM(i.quantity*i.list_price*(1-discount)),2) as Monthly_revenue, LAG(ROUND(SUM(i.quantity*i.list_price*(1-discount)),2),1,NULL) OVER(Order by Date_format(o.Order_date, '%Y-%m')) AS Previous_revenue
FROM orders o
JOIN Order_items i
	ON i.order_id = o.order_id
GROUP BY Date_format(o.Order_date, '%Y-%m')),
Monthly_growth AS (
select *, concat(ROUND(
    (Monthly_revenue - Previous_revenue) * 100.0
    / NULLIF(Previous_revenue, 0),
    2
),'%') AS Month_over_month_percentage, sum(Monthly_revenue) OVER( ORDER BY Name_of_year 
ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_total
FROM Year_details)
SELECT * from Monthly_growth;

WITH Store_details as(
SELECT s.store_id AS Store_id, s.store_name AS Store_name, DATE_FORMAT(o.order_date, '%Y-%m') AS Year_and_month, ROUND(SUM(i.quantity*i.list_price*(1-discount)),2) as Monthly_revenue, LAG(ROUND(SUM(i.quantity*i.list_price*(1-discount)),2),1,NULL) OVER(Partition by s.store_id Order by Date_format(o.Order_date, '%Y-%m')) AS Previous_revenue
FROM Stores s
JOIN Orders o
	ON o.store_id = s.store_id
JOIN Order_items i
	ON i.order_id = o.order_id
GROUP BY s.store_id, s.store_name, DATE_FORMAT(o.order_date, '%Y-%m')), 
Monthly_growth AS( 
select *, concat(ROUND(
    (Monthly_revenue - Previous_revenue) * 100.0
    / NULLIF(Previous_revenue, 0),
    2
),'%') AS Month_over_month_percentage, dense_rank() OVER( partition by Year_and_month ORDER BY Monthly_revenue desc) AS Ranking
FROM Store_details)
select * from Monthly_growth
Order by Year_and_month ASC, Ranking ASC;

use bike_store_analysis;
SELECT
    store_id,
    product_id,
    SUM(quantity) AS Current_stock
FROM stocks
GROUP BY store_id, product_id
ORDER BY store_id, product_id;

SELECT
    o.store_id,
    oi.product_id,
    SUM(oi.quantity) AS Total_quantity_sold
FROM orders o
JOIN order_items oi
    ON oi.order_id = o.order_id
GROUP BY
    o.store_id,
    oi.product_id
ORDER BY
    o.store_id,
    oi.product_id;

SELECT
    o.store_id,
    oi.product_id,
    ROUND(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)),
        2
    ) AS Total_revenue
FROM orders o
JOIN order_items oi
    ON oi.order_id = o.order_id
GROUP BY
    o.store_id,
    oi.product_id
ORDER BY
    o.store_id,
    oi.product_id;
    