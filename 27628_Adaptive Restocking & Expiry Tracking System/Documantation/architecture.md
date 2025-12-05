# System Architecture
## Adaptive Restock Management System (ARMS)

### 1. Overview
The ARMS system is built on a modular architecture that separates data storage, business logic, auditing, and BI analytics. This ensures scalability, maintainability, and adaptability to future requirements.

The architecture follows four main layers:
1. **Database Layer (Core Tables)**
2. **PL/SQL Logic Layer (Procedures, Functions, Triggers)**
3. **Compliance & Auditing Layer**
4. **Business Intelligence Layer**

---

## 2. Database Layer
This layer contains all persistent data tables:
- PRODUCT  
- STOCK_LEVEL  
- TRANSACTION_LOG  
- APP_USER  
- HOLIDAY_CALENDAR  
- DML_AUDIT_LOG  

**Key Principles:**
- Normalized structure
- Enforced foreign keys
- Indexes for transaction-heavy columns
- Separation of concerns (transactional vs audit data)

---

## 3. Logic Layer (PL/SQL)
This layer contains:
- Stored procedures
- Functions
- Cursors
- Window functions
- Packages

### Responsibilities:
- Manage inventory updates
- Calculate totals and KPIs
- Support ETL-style BI preparation
- Provide reusable backend logic

---

## 4. Compliance & Auditing Layer
This layer enforces operational restrictions and monitors system usage.

### Includes:
- Restriction rules (weekday + holiday)
- DML approval validation function
- Simple trigger for PRODUCT table
- Compound trigger for TRANSACTION_LOG
- Centralized audit logging procedure

### Purpose:
- Prevent unauthorized data changes
- Maintain legal and organizational compliance
- Provide traceability for BI and audits

---

## 5. Business Intelligence Layer
Uses aggregated queries and window functions to generate insights.

### Key Components:
- Analytics queries
- KPI definitions
- Dashboards and visualization design

---

## 6. Architecture Diagram (Conceptual)

```
+-----------------------------+
|     Business Intelligence   |
| Dashboards | KPIs | Reports|
+-----------------------------+
            ↑
+-----------------------------+
|    Compliance & Auditing    |
+-----------------------------+
            ↑
+-----------------------------+
|       PL/SQL Logic Layer    |
+-----------------------------+
            ↑
+-----------------------------+
|       Database Tables       |
+-----------------------------+
```

---

## 7. Summary
The ARMS architecture is designed for:
- High data integrity
- Traceable operations
- Accurate analytics
- Sustainable system growth

