# Dashboards for Business Intelligence
## Adaptive Restock Management System (ARMS)

Dashboards provide visual insights into inventory stability, sales movement, vendor behavior, and system compliance.

---

## 1. Inventory Health Dashboard
### Visuals:
- **Current Stock by Product** (Bar Chart)
- **Low-Stock Alerts** (Red Indicators)
- **Stock Variance Trends** (Line Chart)
- **Top 10 Fast-Moving Products** (Horizontal Bar)

### Key Questions Answered:
- Which products need urgent restocking?
- What categories move fastest?
- Are reorder points being violated?

---

## 2. Sales & Transaction Dashboard
### Visuals:
- **Monthly Sales Trends** (Line Chart)
- **Weekly Sales Breakdown** (Area Chart)
- **Sales by Vendor** (Pie/Donut Chart)
- **Running Total Sales** using Window Functions

### Insights Provided:
- Sales growth/decline detection
- Peak demand periods
- Vendor-driven sales contributions

---

## 3. Vendor Performance Dashboard
### Visuals:
- **Units Supplied per Vendor**
- **Average Restock Response Time** (If available)
- **Vendor Reliability Score**

### Answers:
- Which vendor supplies the most products?
- Which vendors contribute to stock shortages?

---

## 4. Compliance & Audit Dashboard
### Visuals:
- **Blocked DML Attempts Per Day** (Bar)
- **Allowed vs Blocked Operations** (Stacked Bar)
- **Reason Breakdown** (Pie Chart: Weekday, Holiday)
- **User Activity Logs**

Main Purpose:
- Monitor enforcement of business rules
- Identify possible misuse or attempted data manipulation

---

