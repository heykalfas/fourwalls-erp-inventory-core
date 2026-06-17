# FourWalls ERP - Enterprise Suite

A full-scale Enterprise Resource Planning (ERP) platform built using **Blazor Interactive Server**, **ASP.NET Core**, and an optimized relational database infrastructure. 

This repository showcases a highly decoupled, multi-module business intelligence and operations ecosystem engineered to manage high-throughput relational transactions, material constraints, and live workflows with sub-millisecond execution times.

## 📁 Repository & System Architecture

### 💻 Presentation & Frontend Layer
* **📁 Inventory:** Cross-location stock balancing, live adjustment ledgers, and dynamic time-travel auditing snapshots (`InventorySnapshots.razor`).
* **📁 Material Planning:** Advanced planning matrix evaluating active production demands against current physical stock allocations to flag material shortages.
* **📁 Receiving:** Multi-state workflow management coordinating line-item verification from draft statuses through permanent ledger updates.
* **📁 Additional Modules:** Scalable domain interfaces managing full corporate operations pipelines.

### 🗄️ Relational Data Infrastructure (`/initialize-erp-database.sql`)
The backend is driven by a comprehensive SQL schema optimized for high-concurrency transactional consistency and relational integrity:
* **Production Tables:** Normalization models handling complex relational dependencies across inventory states, bill of materials (BOM), and transaction headers.
* **Optimized Views:** Pre-compiled reporting boundaries designed to handle complex multi-table joins without table-lock contention.
* **Stored Procedures & Functions:** Performance-critical operations isolated at the database engine layer to streamline ledger balancing and record mutations.

---

## 🛠️ The Technical Stack & Tooling

* **UI Framework:** Blazor Interactive Server (C# Component Architecture) utilizing native JavaScript Interoperability (`IJSRuntime`) for seamless data streaming.
* **Data Access Layer:** Direct micro-ORM data mapping via **Dapper** and unmanaged `Microsoft.Data.SqlClient` context bindings to bypass heavy ORM framework overhead.
* **Reporting Engines:** Asynchronous data processing utilizing `ClosedXML` to generate native Excel workbooks without causing server-side RAM starvation.

---

## 📈 Advanced Engineering Highlights

### 1. Micro-ORM Performance Over Heavy ORMs
Critical, high-throughput accounting and fulfillment data pathways—such as the complex cross-facility inventory relocations in `InventoryTransfer.razor`—bypass restrictive Entity Framework abstractions. Instead, they leverage streamlined **Dapper micro-context execution** to minimize latency during multi-row allocations.

### 2. High-Density Document Compilation
Leverages asynchronous stream bridges to compile live tracking data straight into spreadsheet matrices, avoiding server-side memory starvation patterns when generating large data snapshots.

### 3. Engine-Level Isolation
Architected with clean execution boundaries, allowing compute-heavy logistics optimization tasks to be handled via low-level native logic or pre-compiled stored procedures without blocking principal user interface threads.
