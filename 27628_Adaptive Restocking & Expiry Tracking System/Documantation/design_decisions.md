# Design Decisions
## Adaptive Restock Management System (ARMS)

This document explains the major design decisions made during development, along with the reasoning behind each choice.

---

## 1. Use of PL/SQL for Business Logic
**Decision:** Implement key business logic using stored procedures, functions, and triggers.  
**Reasoning:**  
- Ensures logic executes close to the data  
- Improves performance  
- Enforces consistency  
- Reduces application-level complexity  

---

## 2. Centralized Restriction Function
**Decision:** Create a single function `IS_DML_ALLOWED()` to validate weekday and holiday rules.  
**Reasoning:**  
- Centralized maintenance  
- Avoids duplicating logic inside multiple triggers  
- Efficient and reusable  

---

## 3. Use of Simple and Compound Triggers
### a. Simple Trigger (PRODUCT)
- Used for row-by-row validation  
- Ideal for single-row operations  

### b. Compound Trigger (TRANSACTION_LOG)
- Efficient for bulk updates  
- Collects all PKs into a list  
- Inserts one audit log entry per statement  

**Reasoning:**  
Oracle recommends compound triggers to avoid row-by-row overhead in bulk DML situations.

---

## 4. Separate Audit Log Table
**Decision:** Log all DML attempts (allowed or denied) to `DML_AUDIT_LOG`.  
**Reasoning:**  
- Provides full traceability  
- Enables BI dashboards  
- Supports accountability  
- Allows forensic review  
- Simplifies compliance reporting  

---

## 5. Holiday Table Instead of Hardcoding Dates
**Decision:** Use `HOLIDAY_CALENDAR` instead of embedding dates in code.  
**Reasoning:**  
- Business users can update holidays  
- No code modifications needed  
- Scalable for future years  

---

## 6. Use of Window Functions for Analytics
**Decision:** Implement LAG, LEAD, ROW_NUMBER, RANK, DENSE_RANK.  
**Reasoning:**  
- Enables high-level BI analytics  
- Supports forecasting and trend analysis  
- Provides KPIs for dashboards  

---

## 7. Data Layer Independence
**Decision:** Use separate tablespaces for ARUSER data (`AR_DATA_TS`, `AR_TEMP_TS`).  
**Reasoning:**  
- Prevents accidental modification of SYS-owned tables  
- Improves storage management  
- Enhances security and isolation  

---

## 8. Modular Folder Structure for GitHub
**Decision:** Organize scripts by purpose:  
- `/queries`  
- `/business_intelligence`  
- `/database`  
- `/audit`  

**Reasoning:**  
- Enhances readability  
- Improves grading clarity  
- Supports professional coding standards  

---

## 9. Error Handling Strategy
**Decision:** Implement predefined exceptions and custom errors (ORA-20999, ORA-21000).  
**Reasoning:**  
- Produces meaningful messages  
- Helps debugging and user understanding  
- Ensures triggers fail gracefully  

---

## 10. Summary
These design decisions ensure the ARMS system is:  
- Maintainable  
- Compliant  
- Efficient  
- Scalable  
- Ready for enterprise BI integration  

