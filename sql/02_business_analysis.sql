-- ============================================================
-- DỰ ÁN: XOMBREW COFFEE SALES ANALYSIS (01/2025 - 06/2025)
-- CÔNG CỤ: PostgreSQL
-- ============================================================

-- 1. TỔNG QUAN KINH DOANH (Executive KPIs)
-- Mục đích: Kiểm tra các chỉ số đầu bảng (Doanh thu, Số ly, Số lượt mua, AOV)
SELECT 
    COUNT(*) AS total_line_items,
    COUNT(DISTINCT basket_id) AS total_baskets,
    SUM(transaction_qty) AS total_units_sold,
    ROUND(SUM(revenue)::numeric, 2) AS total_revenue,
    ROUND((SUM(revenue) / COUNT(DISTINCT basket_id))::numeric, 2) AS avg_order_value_aov
FROM transactions;


-- 2. XU HƯỚNG DOANH THU THEO THÁNG & TĂNG TRƯỞNG MoM (%)
-- Kỹ thuật: CTE (WITH) + Window Function LAG() để so sánh tháng này với tháng trước
WITH monthly_sales AS (
    SELECT 
        month_num,
        month_name,
        COUNT(DISTINCT basket_id) AS total_baskets,
        ROUND(SUM(revenue)::numeric, 2) AS monthly_revenue
    FROM transactions
    GROUP BY month_num, month_name
)
SELECT 
    month_num,
    month_name,
    total_baskets,
    monthly_revenue,
    LAG(monthly_revenue) OVER (ORDER BY month_num) AS prev_month_revenue,
    ROUND(
        ((monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY month_num)) 
        / NULLIF(LAG(monthly_revenue) OVER (ORDER BY month_num), 0)) * 100, 
        2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY month_num;


-- 3. PHÂN TÍCH THEO NGÀY TRONG TUẦN (Day of Week Pattern)
-- Lưu ý tư duy: Phải chia cho số ngày xuất hiện thực tế (COUNT DISTINCT transaction_date)
-- vì trong 6 tháng, Thứ 3 chỉ xuất hiện 25 lần còn các thứ khác 26 lần.
SELECT 
    day_of_week_num,
    day_name,
    COUNT(DISTINCT transaction_date) AS num_days,
    COUNT(DISTINCT basket_id) AS total_baskets,
    ROUND(SUM(revenue)::numeric, 2) AS total_revenue,
    ROUND((SUM(revenue) / COUNT(DISTINCT transaction_date))::numeric, 2) AS avg_daily_revenue
FROM transactions
GROUP BY day_of_week_num, day_name
ORDER BY day_of_week_num;


-- 4. SO SÁNH HIỆU SUẤT 3 CỬA HÀNG & DOANH THU / GIỜ MỞ CỬA
-- Điểm ăn tiền: Astoria chỉ mở 13 tiếng/ngày (7h-19h), còn 2 quán kia mở 15 tiếng (6h-20h).
SELECT 
    store_location,
    COUNT(DISTINCT hour) AS operating_hours_per_day,
    COUNT(DISTINCT basket_id) AS total_baskets,
    SUM(transaction_qty) AS total_units,
    ROUND(SUM(revenue)::numeric, 2) AS total_revenue,
    ROUND((SUM(revenue) / COUNT(DISTINCT basket_id))::numeric, 2) AS aov,
    ROUND(
        (SUM(revenue) / (COUNT(DISTINCT hour) * COUNT(DISTINCT transaction_date)))::numeric, 
        2
    ) AS rev_per_operating_hour
FROM transactions
GROUP BY store_location
ORDER BY rev_per_operating_hour DESC;


-- 5. TOP 3 KHUNG GIỜ VÀNG (PEAK HOURS) CỦA RIÊNG TỪNG CỬA HÀNG
-- Kỹ thuật: Window Function DENSE_RANK() PARTITION BY store_location
WITH hourly_store_sales AS (
    SELECT 
        store_location,
        hour,
        COUNT(DISTINCT basket_id) AS total_baskets,
        ROUND(SUM(revenue)::numeric, 2) AS hourly_revenue,
        DENSE_RANK() OVER (
            PARTITION BY store_location 
            ORDER BY SUM(revenue) DESC
        ) AS hour_rank
    FROM transactions
    GROUP BY store_location, hour
)
SELECT 
    store_location,
    hour,
    total_baskets,
    hourly_revenue,
    hour_rank
FROM hourly_store_sales
WHERE hour_rank <= 3
ORDER BY store_location, hour_rank;


-- 6. PHÂN TÍCH PARETO 80/20 THEO NHÓM SẢN PHẨM (Product Type)
-- Kỹ thuật: Running Total (SUM() OVER ORDER BY) để tính % doanh thu cộng dồn
WITH product_rev AS (
    SELECT 
        product_category,
        product_type,
        SUM(transaction_qty) AS total_units,
        ROUND(SUM(revenue)::numeric, 2) AS total_revenue
    FROM transactions
    GROUP BY product_category, product_type
)
SELECT 
    product_category,
    product_type,
    total_units,
    total_revenue,
    ROUND((total_revenue / SUM(total_revenue) OVER ()) * 100, 2) AS rev_share_pct,
    ROUND(
        (SUM(total_revenue) OVER (ORDER BY total_revenue DESC) 
        / SUM(total_revenue) OVER ()) * 100, 
        2
    ) AS cumulative_rev_pct
FROM product_rev
ORDER BY total_revenue DESC;


-- 7. HIỆU QUẢ BÁN SIZE ĐỒ UỐNG (Size Mix - Upsell Opportunity)
-- Chỉ lọc các đồ uống có chia size (Sm, Rg, Lg)
SELECT 
    size,
    SUM(transaction_qty) AS total_units,
    ROUND(SUM(revenue)::numeric, 2) AS total_revenue,
    ROUND((SUM(revenue) / SUM(SUM(revenue)) OVER ()) * 100, 2) AS rev_share_pct
FROM transactions
WHERE size IN ('Sm', 'Rg', 'Lg')
GROUP BY size
ORDER BY total_revenue DESC;


-- 8. PHÂN TÍCH BÁN KÈM (CROSS-SELLING / BASKET ANALYSIS)
-- Mục đích: Trong các giỏ hàng có mua đồ uống (Coffee/Tea/Chocolate),
-- bao nhiêu % khách mua kèm Bánh (Bakery) hoặc Syrup (Flavours)?
WITH basket_summary AS (
    SELECT 
        basket_id,
        MAX(CASE WHEN product_category IN ('Coffee', 'Tea', 'Drinking Chocolate') THEN 1 ELSE 0 END) AS has_beverage,
        MAX(CASE WHEN product_category = 'Bakery' THEN 1 ELSE 0 END) AS has_bakery,
        MAX(CASE WHEN product_category = 'Flavours' THEN 1 ELSE 0 END) AS has_flavours
    FROM transactions
    GROUP BY basket_id
)
SELECT 
    COUNT(*) AS total_beverage_baskets,
    SUM(has_bakery) AS baskets_with_bakery,
    ROUND(AVG(has_bakery) * 100, 2) AS bakery_attach_rate_pct,
    SUM(has_flavours) AS baskets_with_flavours,
    ROUND(AVG(has_flavours) * 100, 2) AS flavours_attach_rate_pct
FROM basket_summary
WHERE has_beverage = 1;
