# FourWalls ERP - Enterprise Suite

A robust, multi-module Enterprise Resource Planning (ERP) platform built using **Blazor Interactive Server**, **ASP.NET Core**, and an optimized relational database infrastructure. 

This repository showcases a highly decoupled enterprise architecture engineered to handle high-throughput relational transactions, complex material requirements planning (MRP), and live workflow orchestration with sub-millisecond database execution times.

---

## 📁 Core System Modules

### 💻 Presentation & Frontend Layer
* **📁 Inventory:** Coordinates cross-location stock balancing, live transaction ledgers, and dynamic time-travel auditing snapshots (`InventorySnapshots.razor`) utilizing high-density data streams.
* **📁 Material Requirements Planning (MRP):** Features an advanced planning matrix (`MaterialPlanning.razor`) that evaluates active production orders against current physical stock allocations to flag item shortages dynamically.
* **📁 Supply Chain & Receiving Lifecycle:** Multi-state document workflow validation (`ReceivingList.razor` / `ReceivingDetail.razor`) ensuring line-item updates progress securely from draft statuses through permanent ledger post operations.
* **📁 Purchasing:** Built to handle operational procurement flows, vendor order management, and multi-line item tracking pipelines.

### 🗄️ Relational Data Infrastructure (`/Database`)
The backend is driven by an extensive relational SQL schema optimized for transactional consistency, data integrity, and high-concurrency workloads:
* **Production Tables:** Normalization models built to manage complex operational dependencies across physical parts, inventory states, and transactional headers.
* **Optimized Views:** Pre-compiled reporting boundaries designed to execute multi-table ledger joins efficiently without table-lock contention.
* **Stored Procedures & Functions:** Performance-critical operations isolated right at the database engine layer to streamline ledger mutations and record indexing.

---

## 🛠️ The Technical Stack & Tooling

* **UI Framework:** Blazor Interactive Server (C# Component Framework) optimized with isolated UI states, low-overhead styling paradigms, and native JavaScript Interoperability (`IJSRuntime`).
* **Data Access Layer:** Direct micro-ORM data mapping via **Dapper** and unmanaged `Microsoft.Data.SqlClient` connection contexts to completely bypass heavy ORM framework overhead.
* **Reporting Engines:** Asynchronous data processing utilizing `ClosedXML` to generate native Excel workbooks without causing server-side memory starvation patterns.

---

## 📈 Advanced Architectural Highlights Demonstrated

### 1. Micro-ORM Performance Over Heavy ORMs
Critical, high-throughput accounting and fulfillment pathways—such as the complex cross-facility inventory relocations found in `InventoryTransfer.razor`—bypass restrictive abstractions. Instead, they leverage streamlined **Dapper micro-context execution** to eliminate overhead during heavy multi-row mutations.

### 2. Live SignalR State Synchronization
The application exploits Blazor's real-time SignalR circuit to deliver instantaneous tabular updates, dynamic visual styling changes, and automated warning indicators straight to the administrative dashboard without relying on heavy client-side JavaScript frameworks.

### 3. Engine-Level Computational Isolation
Designed with clear boundaries, allowing compute-heavy logistics tracking or massive inventory evaluation loops to be offloaded into pre-compiled stored procedures or standalone native logic, ensuring main UI threads remain perfectly fluid.
