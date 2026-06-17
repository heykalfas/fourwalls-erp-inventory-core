# FourWalls ERP - Inventory & Material Planning Suite

A high-performance, enterprise-grade Inventory Management and Material Requirements Planning (MRP) module built using **Blazor Interactive Server**, **ASP.NET Core**, and optimized data access layers. 

This repository highlights real-world enterprise engineering: managing high-throughput supply chain operations, unmanaged/managed execution thresholds, asynchronous stock mutations, and complex state synchronization.

## 🚀 Core Features & Modules Demonstrated

* **Material Requirements Planning (MRP):** Dynamic allocation tracking (`MaterialPlanning.razor`) that balances open jobs against material availability and tracks short/low stock states.
* **Algorithmic Reordering Control:** Interactive reorder metrics dashboard (`InventoryReorderDashboard.razor`) built to scale calculation loads dynamically.
* **Low-Latency Inventory Transactions & Transfers:** Fast ledger balancing routines utilizing modern asynchronous execution paradigms (`InventoryTransfer.razor` via direct Dapper data orchestration).
* **Historical Auditing & Reporting:** Dynamic time-travel reporting (`InventorySnapshots.razor`) supporting cross-platform exports to Excel (`ClosedXML`) and raw CSV format.
* **Receiving Workflow Engine:** A resilient multi-state receiving engine (`ReceivingList.razor` / `ReceivingDetail.razor`) moving documents seamlessly through Draft, Posted, and Cancelled lifecycle pipelines.

## 🛠️ The Architectural Stack

* **Frontend Presentation:** Blazor Interactive Server (C# Component Architecture), Vanilla CSS, and Native JavaScript Interoperability (`IJSRuntime`) for seamless DOM/file operations.
* **Data Access Layer:** High-speed micro-ORM orchestration via **Dapper** and raw ADO.NET pipelines optimized for enterprise-scale transaction volumes (`Microsoft.Data.SqlClient`).
* **Performance Boundary:** Modular architecture designed to decouple heavy analytical computations (such as safety-stock standard deviations or lead-time simulations) from core web threads.

---

## 📈 Technical Engineering Highlights Showcase

### 1. High-Performance State Management & UI Polish
The UI avoids expensive third-party framework overhead by leveraging highly optimized Blazor data-binding patterns, custom conditional CSS injection, and stateful tracking loops to provide instantaneous user updates across complex tabular matrices.

### 2. Micro-ORM Performance Over Heavy ORMs
Instead of traditional Entity Framework bottlenecks, critical system operations—like the multi-location stock adjustment routines in `InventoryTransfer.razor`—are executed via fast **Dapper** command contexts, minimizing reflection overhead and keeping database transaction times to a microsecond minimum.

### 3. Native File Interoperability
Leverages asynchronous JS isolation barriers to stream enterprise data into local Excel workbooks using `ClosedXML`, avoiding server-side RAM starvation when compiling heavy data snapshots.

---

## 🏗️ How to Run the Implementation

1. Ensure you have the **.NET 8.0 SDK** (or newer) installed.
2. Clone this repository locally.
3. Configure your enterprise connection strings within the `appsettings.json` file.
4. Execute the following command from the root directory:
   ```bash
   dotnet run --project src/FourWallsERP.UI
