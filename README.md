# Stockroom — Mobile Inventory Management System

**Stockroom** is a full-stack mobile inventory management application built with **Flutter (Material Design 3)** on the frontend and **ASP.NET Core Web API (.NET 8) + Entity Framework Core + Microsoft SQL Server** on the backend.

Designed as an enterprise-grade SaaS portfolio project, Stockroom implements real-world inventory workflows, atomic stock movement transactions, role-aware JWT authentication, real-time dashboard analytics, and CSV reporting.

---

## Key Features

- **JWT Authentication & Security**
  - User login, registration, forgot/reset password flow, profile editing, and password change.
  - PBKDF2 password hashing via `IPasswordHasher<User>` and encrypted token persistence (`flutter_secure_storage`).
- **Real-Time Dashboard**
  - Live KPI cards (total products, categories, stock quantity, inventory valuation in IDR, low-stock & out-of-stock alerts, daily transactions) calculated directly from SQL Server.
  - Interactive Stock-In vs Stock-Out trend chart (7 / 14 / 30 days) and recent activity feed.
- **Product & Category Management**
  - Full CRUD with unique SKU enforcement, search, category filter, stock-status filter, sorting, and detailed product view.
  - Category management with product counts and deletion protection when referenced by products.
- **Atomic Stock In / Stock Out & Audit History**
  - Database-transactional stock movements (`IDbContextTransaction`) with server-side & client-side negative-stock prevention.
  - Immutable transaction history recording `PreviousStock`, `UpdatedStock`, `TransactionDate`, supplier/recipient, notes, and responsible user.
- **Reports & Analytics**
  - Inventory valuation breakdown by category, top moved products, low-stock & out-of-stock reports, date-range filtering, and CSV export.
- **Responsive UI & Theme Support**
  - Unified 5-tab navigation (`Dashboard`, `Produk`, `Transaksi`, `Laporan`, `Profil`) across mobile (`NavigationBar`) and tablet/desktop (`NavigationRail`), with Light/Dark/System theme preferences.

---

## Architecture & Project Structure

```text
stockroom/
├── lib/                                # Flutter Application (Feature-First Architecture)
│   ├── core/
│   │   ├── constants/                  # API endpoints & platform defaults
│   │   ├── errors/                     # Typed network/API exceptions
│   │   ├── network/                    # ApiClient, PagedResponse, SecureTokenStorage
│   │   ├── theme/                      # Material 3 Light/Dark themes & color tokens
│   │   ├── utils/                      # IDR & Indonesian date formatters, validators
│   │   ├── widgets/                    # Reusable UI kit (MetricCard, SearchBar, States)
│   │   └── app_scope.dart              # Dependency injection & shared controllers
│   ├── features/
│   │   ├── authentication/             # Login, Register, Forgot Password, Server URL config
│   │   ├── categories/                 # Category CRUD & icon mapping
│   │   ├── dashboard/                  # Real-time KPIs, movement chart, low-stock alerts
│   │   ├── products/                   # Catalog, filter/sort, editor, product detail
│   │   ├── profile/                    # Profile, change password, theme, logout
│   │   ├── reports/                    # Valuation, category breakdown, CSV export
│   │   ├── shell/                      # Responsive 5-tab navigation shell & quick FAB
│   │   └── transactions/               # Stock In/Out workflows & transaction history
│   └── main.dart
├── test/
│   └── widget_test.dart                # End-to-end widget & mock API workflow tests
└── backend/
    ├── Stockroom.sln
    ├── Stockroom.Api/                  # ASP.NET Core 8 Web API
    │   ├── Configuration/
    │   ├── Controllers/                # Auth, Categories, Products, Inventory, Dashboard, Reports
    │   ├── Data/                       # StockroomDbContext, DbSeeder, EF Core Migrations
    │   ├── DTOs/
    │   ├── Exceptions/
    │   ├── Interfaces/
    │   ├── Middleware/                 # Global exception handling middleware
    │   ├── Models/
    │   └── Services/                   # Transactional business logic
    └── Stockroom.Tests/                # xUnit business rule & service tests
```

---

## REST API Endpoints

| Module | Method | Endpoint | Description |
| :--- | :--- | :--- | :--- |
| **Auth** | `POST` | `/api/auth/login` | Authenticate user and return JWT |
| | `POST` | `/api/auth/register` | Register a new user account |
| | `POST` | `/api/auth/forgot-password` | Request password reset code |
| | `POST` | `/api/auth/reset-password` | Reset password with code |
| | `GET` / `PUT` | `/api/auth/profile` | View or update user profile |
| | `PUT` | `/api/auth/change-password` | Change account password |
| **Categories** | `GET` / `POST` | `/api/categories` | List/search or create categories |
| | `PUT` / `DELETE` | `/api/categories/{id}` | Update or safely delete category |
| **Products** | `GET` / `POST` | `/api/products` | Query (search/filter/sort/page) or create product |
| | `GET` / `PUT` / `DELETE` | `/api/products/{id}` | Product detail, update, or audit-safe delete |
| **Inventory** | `POST` | `/api/inventory/stock-in` | Atomic stock-in operation |
| | `POST` | `/api/inventory/stock-out` | Atomic stock-out with negative-stock guard |
| | `GET` | `/api/inventory/transactions` | Filtered & paginated transaction audit log |
| | `GET` | `/api/inventory/transactions/{id}` | Transaction detail |
| **Dashboard** | `GET` | `/api/dashboard/summary` | Real-time inventory KPIs & recent activity |
| | `GET` | `/api/dashboard/stock-movements` | Daily inbound/outbound chart series |
| | `GET` | `/api/dashboard/low-stock` | Low-stock and out-of-stock items |
| **Reports** | `GET` | `/api/reports/inventory` | Valuation, category breakdown, critical stock |
| | `GET` | `/api/reports/stock-movements` | Date-range movement & top-moved products |
| | `GET` | `/api/reports/export/csv` | Export inventory report as CSV |

---

## Getting Started

### Prerequisites
- **Flutter SDK** (`>= 3.47.0`, Dart `>= 3.14.0`) & **Android Studio**
- **.NET 8 SDK** (or newer)
- **Microsoft SQL Server** (`localhost` / `SQLEXPRESS`)

### 1. Run the Backend API (ASP.NET Core + SQL Server)

1. Verify your SQL Server connection string in `backend/Stockroom.Api/appsettings.Development.json`:
   ```json
   "DefaultConnection": "Server=localhost;Database=StockroomDb;Trusted_Connection=True;TrustServerCertificate=True;"
   ```
   *(If using SQL Server Express, change `Server=localhost` to `Server=localhost\\SQLEXPRESS`.)*
2. Apply migrations & launch the API:
   ```powershell
   cd backend/Stockroom.Api
   dotnet restore
   dotnet ef database update
   dotnet run
   ```
   In `Development` mode, the API automatically applies pending migrations, seeds demo data, and starts at:
   - Swagger UI: `http://localhost:5080/swagger`
   - Android Emulator API Base URL: `http://10.0.2.2:5080`
3. Default seeded account (Development only):
   - **Email:** `admin@stockroom.id`
   - **Password:** `Stockroom123!`

### 2. Run the Backend Unit Tests
```powershell
cd backend
dotnet test
```

### 3. Run the Flutter Mobile App
```powershell
flutter pub get
flutter test
flutter run
```
If testing on a physical Android device over Wi-Fi, tap the **Server API** icon on the Login screen and enter your computer's local IP address (e.g., `http://192.168.1.10:5080`).

---

## License

Portfolio project built for demonstration of full-stack mobile and backend engineering practices.
