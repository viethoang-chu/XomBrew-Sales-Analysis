# ☕ XomBrew Coffee — Phân tích Doanh thu & Vận hành Chuỗi Cà phê (01/2025 – 06/2025)

**Công cụ sử dụng:** Python (Pandas, SQLAlchemy) | PostgreSQL | Power BI (DAX) | Git/GitHub

## 1. Bối cảnh & Mục tiêu dự án
Chuỗi XomBrew Coffee vận hành 3 cơ sở (**Astoria**, **Hell's Kitchen** và **Lower Manhattan**). Trong 6 tháng đầu năm 2025, ban quản lý cần một hệ thống báo cáo dựa trên dữ liệu để theo dõi đà tăng trưởng doanh thu, đo lường hiệu suất vận hành từng cửa hàng, tối ưu lịch xếp ca nhân sự theo giờ cao điểm và tìm cơ hội tăng giá trị đơn hàng (Upsell / Cross-sell).

**Các câu hỏi kinh doanh trọng tâm:**
1. Xu hướng doanh thu qua các tháng biến động ra sao và nhu cầu có bị lệch theo các ngày trong tuần không?
2. Cửa hàng nào vận hành hiệu quả nhất trên mỗi giờ mở cửa và khung giờ vàng rơi vào thời điểm nào?
3. Nhóm sản phẩm nào gánh phần lớn doanh thu (Pareto 80/20), và làm thế nào để tăng giá trị giỏ hàng trung bình (AOV) thông qua size đồ uống và bán kèm?

---

## 2. Quy trình xử lý dữ liệu (Data Pipeline)
`Excel thô (149.116 dòng)` ➔ **Python (ETL & Feature Engineering)** ➔ **PostgreSQL (Phân tích SQL)** ➔ **Power BI (Dashboard tương tác)**

* **Làm sạch & Tạo biến mới (Python):** Xử lý 1.952 dòng bị lỗi khoảng trắng thừa ở cột `product_detail`; tạo các biến nghiệp vụ gồm `revenue`, khung ca làm việc `time_of_day`, tách `size` đồ uống (`Sm`/`Rg`/`Lg`) bằng Regex, và ghép `basket_id` để tái lập 116.790 lượt giỏ hàng; tự động nạp dữ liệu vào PostgreSQL qua SQLAlchemy.
* **Phân tích chuyên sâu (PostgreSQL):** Xây dựng 8 truy vấn sử dụng **CTEs** và **Window Functions** (`LAG`, `DENSE_RANK`, tổng cộng dồn) để tính tốc độ tăng trưởng MoM, doanh thu theo giờ mở cửa, tỷ trọng Pareto và tỷ lệ mua kèm bánh.
* **Trực quan hóa (Power BI):** Thiết lập 7 chỉ số **DAX** động (bao gồm `Rev per Operating Hour` và `Bakery Attach Rate %`) trên bộ Dashboard 3 trang.

---

## 3. Từ điển Dữ liệu (Data Dictionary)

| Tên cột | Kiểu dữ liệu | Nguồn | Ý nghĩa nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `transaction_id` | Integer | Dữ liệu gốc | Mã định danh duy nhất cho từng dòng giao dịch |
| `transaction_date` | Date | Dữ liệu gốc | Ngày phát sinh giao dịch (01/01/2025 – 30/06/2025) |
| `transaction_time` | Time | Dữ liệu gốc | Giờ phát sinh giao dịch (`HH:MM:SS`) |
| `transaction_qty` | Integer | Dữ liệu gốc | Số lượng sản phẩm bán ra trong dòng giao dịch |
| `store_id` / `store_location` | Int / String | Dữ liệu gốc | Mã và tên 3 cơ sở (`Astoria`, `Hell's Kitchen`, `Lower Manhattan`) |
| `product_category` | String | Dữ liệu gốc | Nhóm ngành hàng lớn (`Coffee`, `Tea`, `Bakery`, `Drinking Chocolate`...) |
| `product_type` | String | Dữ liệu gốc | Loại sản phẩm cụ thể (`Barista Espresso`, `Brewed Chai tea`...) |
| `product_detail` | String | Dữ liệu gốc | Tên chi tiết sản phẩm kèm size (đã làm sạch 1.952 lỗi khoảng trắng) |
| `unit_price` | Float | Dữ liệu gốc | Đơn giá bán lẻ của sản phẩm (USD) |
| `revenue` | Float | Tạo mới (Python) | Doanh thu dòng giao dịch (`transaction_qty * unit_price`) |
| `size` | String | Tạo mới (Regex) | Kích cỡ đồ uống tách từ tên sản phẩm (`Sm`, `Rg`, `Lg`, `Standard / N/A`) |
| `time_of_day` | String | Tạo mới (Python) | Khung ca bán hàng (`Morning`, `Midday`, `Afternoon`, `Evening`) |
| `basket_id` | String | Tạo mới (Python) | Mã giỏ hàng ước lượng ghép từ ngày + giờ + mã cửa hàng để tính AOV |

---

## 4. Phát hiện chính (Key Insights) & Đề xuất hành động

### Tổng quan kinh doanh (Overview)
* **Đà tăng trưởng mạnh mẽ:** Tổng doanh thu 6 tháng đạt **$698,81K** với **214,47K sản phẩm** và **116,79K giỏ hàng** (AOV: **$5,98**). Doanh thu tăng hơn gấp đôi từ **$81,7K (Tháng 1)** lên **$166,5K (Tháng 6)** (+103,8%).
* **Hiệu suất cửa hàng:** **Astoria** dẫn đầu với **$98,70/giờ mở cửa**, vượt trội hơn Hell's Kitchen ($87,11/giờ) và Lower Manhattan ($84,74/giờ) dù mở cửa ít hơn 2 tiếng mỗi ngày (13 tiếng so với 15 tiếng).
* **Đề xuất:** Thử nghiệm mở thêm khung giờ tối (19h–20h) tại Astoria hoặc nhân rộng mô hình vận hành tinh gọn của Astoria sang 2 cơ sở còn lại.

### Vận hành & Xếp ca (Store Operations)
* **Ca sáng gánh gần nửa doanh thu:** Khung **Morning (6h–10h)** tạo ra **$0,34M (~48,6% tổng doanh thu)**, đạt đỉnh rõ rệt trong khung **8h–10h sáng** ở cả 3 cửa hàng.
* **Đề xuất:** Điều chuyển nhân sự bán thời gian tăng cường cho khung cao điểm 7h30–10h30; đồng thời triển khai ưu đãi khung giờ thấp điểm (14h–19h) để kéo thêm lưu lượng khách buổi chiều – tối.

### Sản phẩm & Tối ưu giỏ hàng (Product & Upsell)
* **Tập trung theo quy luật Pareto:** Top 10 nhóm sản phẩm đóng góp **~79% tổng doanh thu**, dẫn đầu là **Barista Espresso ($91,4K)**, **Brewed Chai Tea ($77,1K)** và **Hot Chocolate ($72,4K)**.
* **Khách chuộng size lớn nhưng ít mua kèm bánh:** Trong nhóm đồ uống có chia size ($484,12K), **size Lớn (`Lg`) chiếm tới 49,15%** doanh thu (so với 41,26% của size Vừa `Rg` và chỉ 9,58% của size Nhỏ `Sm`). Tuy nhiên, tỷ lệ mua nước kèm bánh (**Bakery Attach Rate**) mới đạt **17,87%**.
* **Đề xuất:** Triển khai **Combo Cà phê sáng + Bánh ngọt** trong khung 8h–10h nhằm đẩy tỷ lệ mua kèm lên mức 25%+; rà soát cắt giảm hoặc gom mã các sản phẩm bán chậm (như Green Beans, Packaged Chocolate) để giảm chi phí tồn kho.

---

## 5. Giao diện Dashboard

### Trang 1: Tổng quan kinh doanh (Executive Sales Overview)
![Executive Overview](dashboard/1_overview.png)

### Trang 2: Vận hành & Bản đồ nhiệt giờ cao điểm (Store Operations)
![Store Operations](dashboard/2_operations.png)

### Trang 3: Sản phẩm & Cơ hội Upsell (Product & Upsell)
![Product & Upsell](dashboard/3_products.png)

*(Xem bản xuất đầy đủ dạng PDF tại [`report/xombrew_dashboard.pdf`](report/xombrew_dashboard.pdf))*

---

## 6. Cấu trúc thư mục dự án
```text
XomBrew-Sales-Analysis/
├── data/
│   ├── XomBrewCoffee.xlsx          # Dữ liệu gốc (149.116 dòng)
│   └── xombrew_cleaned.csv         # Dữ liệu sau khi làm sạch & tạo biến
├── notebooks/
│   └── 01_data_cleaning_eda.ipynb  # Quy trình ETL, EDA bằng Python & nạp SQL
├── sql/
│   └── 02_business_analysis.sql    # 8 truy vấn PostgreSQL (CTEs, Window Functions)
├── dashboard/
│   ├── xombrew_dashboard.pbix      # File nguồn Power BI Desktop
│   ├── xombrew_theme.json          # File JSON tùy chỉnh bảng màu Power BI
│   ├── 1_overview.png              # Ảnh chụp Trang 1
│   ├── 2_operations.png            # Ảnh chụp Trang 2
│   └── 3_products.png              # Ảnh chụp Trang 3
├── report/
│   └── xombrew_dashboard.pdf       # Báo cáo xuất PDF 3 trang
└── README.md                       # Tài liệu mô tả dự án
```
