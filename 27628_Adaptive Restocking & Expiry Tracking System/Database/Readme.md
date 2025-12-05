PHASE IV – ORACLE DATABASE CREATION (Adaptive Restock MIS)

Student: Uwase Honette
Student ID: 27628
PDB Name: TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB

🔷 1. Overview

Phase IV of the MIS Capstone Project focuses on creating and configuring an Oracle Pluggable Database (PDB) that will host the schema, tables, and PL/SQL modules for the Adaptive Restock MIS system.
This README documents the complete setup, including PDB creation, tablespaces, user accounts, memory configuration, archive logging, and autoextend parameters.

🔷 2. Pluggable Database Creation
PDB Naming Format
GrpName_StudentId_FirstName_ProjectName_DB

Final PDB Name
TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB

Admin User

Username: HONETTE_ADMIN

Password: (first name)

Role: DBA (super-admin inside PDB)

Creation Script Used
CREATE PLUGGABLE DATABASE TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB
  ADMIN USER HONETTE_ADMIN IDENTIFIED BY honette
  ROLES = (DBA)
  DEFAULT TABLESPACE USERS
  FILE_NAME_CONVERT = (
    'C:\APP\RUGEROOLSEN\PRODUCT\21C\ORADATA\ORADATA\XE\PDBSEED\',
    'C:\APP\RUGEROOLSEN\PRODUCT\21C\ORADATA\ORADATA\XE\TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB\'
  );

Opening & Saving State
ALTER PLUGGABLE DATABASE TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB OPEN;
ALTER PLUGGABLE DATABASE TUESDAY_27628_HONETTE_ADAPTIVERESTOCK_DB SAVE STATE;

🔷 3. Tablespace Configuration

Three dedicated tablespaces were created for this MIS project:

Tablespace	Purpose	Initial Size	Autoextend	Max Size
AR_DATA_TS	Main application data	200 MB	20 MB	2 GB
AR_INDEX_TS	Index storage	100 MB	10 MB	1 GB
AR_TEMP_TS	Temporary storage	100 MB	10 MB	1 GB
Tablespace Creation Script
CREATE TABLESPACE AR_DATA_TS
DATAFILE '...\ar_data02.dbf'
SIZE 200M AUTOEXTEND ON NEXT 20M MAXSIZE 2G;

CREATE TABLESPACE AR_INDEX_TS
DATAFILE '...\ar_index02.dbf'
SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TEMPORARY TABLESPACE AR_TEMP_TS
TEMPFILE '...\ar_temp02.dbf'
SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

Verification
SELECT TABLESPACE_NAME, CONTENTS, STATUS
FROM DBA_TABLESPACES
WHERE TABLESPACE_NAME LIKE 'AR%';

🔷 4. Application User Setup

A schema owner user (AR_APP) was created to hold all MIS tables and stored procedures.

User Creation Script
CREATE USER AR_APP IDENTIFIED BY honette
  DEFAULT TABLESPACE AR_DATA_TS
  TEMPORARY TABLESPACE AR_TEMP_TS
  QUOTA UNLIMITED ON AR_DATA_TS
  QUOTA UNLIMITED ON AR_INDEX_TS;

Privileges
GRANT CREATE SESSION TO AR_APP;
GRANT CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO AR_APP;
GRANT CREATE PROCEDURE, CREATE TRIGGER, CREATE TYPE TO AR_APP;

Verification
SELECT USERNAME, DEFAULT_TABLESPACE, TEMPORARY_TABLESPACE, ACCOUNT_STATUS
FROM DBA_USERS
WHERE USERNAME = 'AR_APP';

🔷 5. Memory Parameters (SGA & PGA)

Memory settings were reviewed at the container database level.

Query Used
SHOW PARAMETER sga_target;
SHOW PARAMETER pga_aggregate_target;
SHOW PARAMETER memory_target;
SHOW PARAMETER memory_max_target;

Results
Parameter	Value
SGA_TARGET	1536M
PGA_AGGREGATE_TARGET	512M
MEMORY_TARGET	0 (AMM disabled)
MEMORY_MAX_TARGET	0

Oracle XE uses manual SGA/PGA tuning by default, which is appropriate for this environment.

🔷 6. Archive Logging Enabled

Enabling ARCHIVELOG mode ensures recoverability and is required for enterprise MIS systems.

Commands Executed in SQLPlus
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

Verification
ARCHIVE LOG LIST;

Result
Database log mode              Archive Mode
Automatic archival             Enabled

🔷 7. Autoextend Parameters

All datafiles for the MIS tablespaces were configured with AUTOEXTEND enabled.

Verification Query
SELECT FILE_NAME, AUTOEXTENSIBLE, INCREMENT_BY, MAXBYTES, BYTES
FROM DBA_DATA_FILES
WHERE TABLESPACE_NAME IN ('AR_DATA_TS','AR_INDEX_TS');

SELECT FILE_NAME, AUTOEXTENSIBLE, INCREMENT_BY, MAXBYTES, BYTES
FROM DBA_TEMP_FILES
WHERE TABLESPACE_NAME = 'AR_TEMP_TS';

Result Summary
Tablespace	Autoextend	Increment	Max Size
AR_DATA_TS	YES	~20 MB	2 GB
AR_INDEX_TS	YES	~10 MB	1 GB
AR_TEMP_TS	YES	~10 MB	1 GB
🔷 8. Project Directory Structure (GitHub)
phase4_database_creation/
│
├── 00_drop_pdb.sql
├── 01_create_pdb.sql
├── 02_open_save_state.sql
├── 03_tablespaces.sql
├── 04_users_and_privileges.sql
├── 05_memory_parameters.sql
├── 06_enable_archivelog.sql
│
└── README_PHASE4.md   <-- (this file)

🔷 9. Conclusion

Phase IV successfully delivered a fully configured Oracle PDB environment prepared for MIS application development.
All requirements—including PDB creation, tablespaces, user setup, memory review, autoextend settings, and archive logging—were completed and verified.