# FourWalls ERP - Enterprise Suite

A robust, full-scale Enterprise Resource Planning (ERP) platform built using **Blazor Interactive Server**, **ASP.NET Core**, and optimized data access patterns. 

This repository showcases a highly decoupled, multi-module business intelligence and operations ecosystem engineered to manage complex database transactions, material constraints, and live document workflows with high-throughput state synchronization.

## 📁 Modular System Architecture

The ecosystem is engineered around clean domain separation, featuring fully realized dashboard controllers and database-backed views for core business domains:

* **📁 Inventory Control & Operations:** Cross-location stock balancing, live adjustment ledgers, and dynamic time-travel auditing snapshots (`InventorySnapshots.razor`) supporting high-density exports via `ClosedXML`.
* **📁 Material Requirements Planning (MRP):** Advanced planning matrix (`MaterialPlanning.razor`) that evaluates active production demands against current physical stock allocations to flag material shortages.
* **📁 Supply Chain & Receiving Lifecycle:** Multi-state workflow management (`ReceivingList.razor` / `ReceivingDetail.razor`) coordinating line-item verification from draft statuses through permanent ledger updates.
* **📁 Sales & Purchasing Orchestration:** *(Add a brief highlight bullet about your Sales/Purchasing modules here based on the files you just uploaded!)*

---

## 🛠️ The Technical Stack & Tooling

* **Presentation UI Layer:** Blazor Interactive Server (C# Component Framework) optimized with isolated UI states, low-overhead CSS styling paradigms, and native JavaScript Interoperability (`IJSRuntime`).
* **High-Performance Data Access:** Direct micro-ORM data mapping via **Dapper** and unmanaged `Microsoft.Data.SqlClient` context bindings to handle relational transactions with sub-millisecond execution overhead.
* **Serialization & Document Engineering:** Asynchronous file streaming utilizing `ClosedXML` to generate native Excel workbooks without causing server-side RAM starvation.

---

## 📈 Advanced Architectural Highlights Demonstrated

### 1. High-Performance Transaction Segregation
Critical accounting and fulfillment data pathways—such as the complex cross-facility inventory relocations in `InventoryTransfer.razor`—bypass restrictive heavy ORM abstractions. Instead, they leverage streamlined **Dapper micro-context execution**, eliminating standard framework overhead during heavy multi-row allocations.

### 2. Resilient Microsecond State Sync
The application circumvents heavy client-side scripting overhead by exploiting Blazor's real-time SignalR circuit, delivering instantaneous tabular sort updates, dynamic component styling updates, and automated alert rendering directly to the user interface.

### 3. Native Enterprise Interop Boundaries
Designed with architectural separation hooks, allowing compute-intensive analytical logic (such as safety-stock optimizations or linear supply routing algorithms) to run on low-level native binaries without interrupting principal user threads.

---

## 🏗️ Deployment & Execution Setup

1. Ensure the **.NET 8.0 SDK** (or newer) is installed locally.
2. Clone this repository to your target workspace.
3. Apply your relational connection matrices inside the root configuration project.
4. Spin up the application host terminal:
   ```bash
   dotnet run --project src/FourWallsERP.UI
