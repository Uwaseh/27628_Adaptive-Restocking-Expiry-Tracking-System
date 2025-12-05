# Key Performance Indicators (KPIs)
## Adaptive Restock Management System (ARMS)

This file defines all KPIs used in BI dashboards and analytics.

---

## 1. Inventory KPIs

### **1.1 Stock Availability Rate**
Formula:
```
(Products with stock > reorder_point) / (Total products) * 100
```
Purpose:
- Measures overall inventory stability.

---

### **1.2 Low-Stock Count**
Definition:
- Number of products where current_stock < reorder_point

Purpose:
- Early warning indicator for procurement teams.

---

### **1.3 Fast-Moving Products**
Criteria:
- Products with highest `SUM(-quantity)` of sales.

Purpose:
- Guides restocking and forecasting.

---

## 2. Sales KPIs

### **2.1 Monthly Sales Volume**
Formula:
```
SUM(-quantity) for transaction_type = 'SALE'
```
Purpose:
- Measures monthly performance and seasonal trends.

---

### **2.2 Sales Run Rate (Daily/Weekly)**
Formula:
```
SUM(-quantity) OVER(ORDER BY transaction_date)
```
Purpose:
- Tracks cumulative sales over time.

---

## 3. Vendor KPIs

### **3.1 Vendor Contribution Percentage**
Formula:
```
Units supplied by vendor / Total units supplied * 100
```

### **3.2 Vendor Performance Score**
Based on:
- Timeliness
- Units supplied
- Stock stability impact

---

## 4. Compliance KPIs (Triggers + Audit)

### **4.1 Blocked DML Attempts**
Definition:
- Count of audit records with allowed_flag = 'N'

### **4.2 Allowed vs Blocked Ratio**
```
COUNT(Y) : COUNT(N)
```

### **4.3 Holiday Violation Attempts**
Filter:
- reason LIKE '%HOLIDAY%'

Purpose:
- Measures adherence to organizational rules.

---

## 5. System Usage KPIs

### **5.1 Total User Activity**
```
COUNT(*) from dml_audit_log grouped by db_username
```

### **5.2 Most Active Tables**
```
GROUP BY table_name in dml_audit_log
```

---

All KPIs support business decision-making and system compliance analysis.
