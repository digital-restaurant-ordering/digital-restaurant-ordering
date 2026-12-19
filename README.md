# Digital Restaurant Ordering System
## Backend Documentation

**Project:** Digital Restaurant Ordering System  
**Backend Architecture:** Modular Monolith  
**Backend Runtime:** Node.js  
**Framework:** Express.js 5  
**Database:** PostgreSQL (Neon)  
**Authentication:** Firebase Authentication + Firebase Admin SDK  
**Real-time Communication:** Socket.IO  
**API Style:** RESTful API  
**Current API Version:** v1

---

# 1. Project Overview

The Digital Restaurant Ordering System is a multi-restaurant platform designed to digitize restaurant operations, customer ordering, kitchen workflows, payment records, and inventory management.

The backend provides centralized business logic and data management for three primary interfaces:

1. **Customer Interface** – Customers browse restaurants, explore menus, place orders, make payments, and track their orders.
2. **Restaurant Management Dashboard** – Restaurant staff manage restaurants, branches, menus, orders, payments, tables, inventory, and reports according to their assigned permissions.
3. **Kitchen Display System (KDS)** – Kitchen staff receive orders, manage food preparation, and update preparation statuses.

The backend is responsible for:

- Authentication and authorization.
- User profile synchronization.
- Restaurant and branch management.
- Menu and modifier management.
- Order creation and processing.
- Payment record management.
- Kitchen order management.
- Inventory management.
- Business reporting.
- Real-time order notifications.

## 1.1 Main Business Requirements

- Support multiple restaurant companies.
- Each restaurant can operate multiple branches.
- Customers must register and authenticate before placing orders.
- Support dine-in, pickup, and delivery.
- Support cash and digital payment methods.
- Support USD and KHR currencies.
- Support restaurant-specific and branch-specific data.
- Support different staff roles and permissions.
- Calculate order totals on the backend.
- Preserve historical product names and prices in order records.
- Maintain order and payment histories.
- Support kitchen order status updates.
- Maintain ingredient and branch inventory records.

---

# 2. System Architecture

## 2.1 Modular Monolith Architecture

The backend follows a **Modular Monolith Architecture**.

A Modular Monolith is a single deployable application organized into independent business modules.

Instead of deploying restaurants, orders, payments, and inventory as separate microservices, all modules run inside one Node.js application.

Each module has its own responsibility, routes, controllers, services, and database access logic.

### Architecture Diagram

```text
                    CLIENT APPLICATIONS
                             |
              +--------------+--------------+
              |              |              |
          Customer       Admin Dashboard   Kitchen
          Interface                         Display
              |              |              |
              +--------------+--------------+
                             |
                         HTTP / HTTPS
                             |
                    NODE.JS BACKEND
                             |
                    EXPRESS.JS 5
                             |
                  API ROUTER (/api/v1)
                             |
              +--------------+--------------+
              |              |              |
          Middleware     Module Router    Socket.IO
              |              |              |
       +------+-----+--------+-------------------------+
       |            |        |                         |
   Authenticate  Authorize  Validation              Realtime
       |            |        |                         |
       +------------+--------+-------------------------+
                             |
                     BUSINESS MODULES
                             |
        +----------+----------+----------+----------+
        |          |          |          |          |
      Users   Restaurants   Branches    Menu      Orders
        |          |          |          |          |
     Modifiers   Tables    Kitchen    Payments  Inventory
                             |
                          Reports
                             |
                     SERVICE LAYER
                             |
                   REPOSITORY / SQL
                             |
                     PostgreSQL
                          NEON
```

## 2.2 Architectural Layers

### A. Routes Layer

Responsible for defining API endpoints and connecting requests to controllers.

Responsibilities:

- Define HTTP methods and URL paths.
- Attach authentication middleware.
- Attach authorization middleware.
- Apply request validation.
- Connect routes to controllers.

Example:

```js
router.get("/", authenticate, getRestaurants);
```

### B. Controller Layer

Responsible for handling HTTP requests and responses.

Responsibilities:

- Read request parameters.
- Read request bodies.
- Call the appropriate service.
- Return JSON responses.
- Forward unexpected errors to error-handling middleware.

Controllers should not contain complicated business logic or large SQL queries.

### C. Service Layer

Responsible for business logic.

Responsibilities:

- Validate business rules.
- Coordinate repository operations.
- Calculate order totals.
- Verify availability.
- Manage transactions.
- Enforce business workflows.
- Coordinate multiple database operations.

### D. Repository Layer

Responsible for database communication.

Responsibilities:

- Execute PostgreSQL queries.
- Insert, retrieve, update, and delete records.
- Use parameterized queries.
- Handle database transactions through the provided database client.

Keep database queries out of controllers. Repository files should be used consistently as the project adopts this layer.

### E. Middleware Layer

Responsible for processing requests before they reach controllers.

Examples:

- Authentication.
- Authorization.
- Error handling.
- Request validation.
- Request logging where appropriate.

---

# 3. Technology Stack

## 3.1 Backend Runtime and Framework

| Technology | Purpose |
|---|---|
| Node.js | JavaScript runtime |
| Express.js 5 | HTTP server and REST API framework |
| JavaScript ES Modules | Modular code organization |
| Nodemon | Automatic server restart during development |

### Why Node.js?

Node.js allows the backend to use JavaScript and provides an event-driven, non-blocking runtime suitable for API and real-time applications.

### Why Express.js?

Express provides:

- Routing.
- Middleware.
- Request and response handling.
- REST API development.
- Integration with PostgreSQL and Firebase.
- Error-handling support.

Express is a separate npm package installed inside the Node.js project.

## 3.2 Database

**PostgreSQL + Neon**

PostgreSQL is the relational database management system used to store application data.

Neon provides managed PostgreSQL hosting.

Responsibilities:

- Store customer profiles.
- Store restaurant and branch information.
- Store menus and food prices.
- Store orders and order items.
- Store payment records.
- Store inventory information.
- Support reporting and analytics.

Backend database library:

- `pg` (node-postgres)

Database access uses a PostgreSQL connection pool.

## 3.3 Authentication

**Firebase Authentication + Firebase Admin SDK**

Firebase Authentication handles customer and staff sign-in.

Firebase Admin SDK is used by the backend to verify Firebase ID tokens.

Responsibilities:

- Verify user identity.
- Validate ID tokens.
- Retrieve authenticated Firebase UID.
- Protect private API endpoints.
- Connect Firebase users with PostgreSQL user records.

Firebase handles authentication credentials. PostgreSQL stores the application's user profile and business relationships.

## 3.4 Real-time Communication

**Socket.IO**

Socket.IO provides real-time communication between the backend and connected clients.

Planned uses:

- Notify kitchen staff when a new order arrives.
- Notify staff when an order is updated.
- Notify customers when order status changes.
- Notify relevant dashboards of operational updates.

Socket.IO events must be authenticated and authorized. A client must only join rooms corresponding to resources it is permitted to access.

## 3.5 Security and Configuration

| Package | Purpose |
|---|---|
| dotenv | Load environment configuration |
| helmet | Set HTTP security headers |
| cors | Configure cross-origin access |
| firebase-admin | Verify Firebase authentication |
| pg | PostgreSQL access |
| express | HTTP application framework |
| socket.io | Real-time communication |
| nodemon | Development server |

## 3.6 Testing

The project uses Node.js's built-in test runner.

```bash
npm test
```

Tests should cover:

- Service logic.
- API endpoints.
- Authentication.
- Authorization.
- Database operations.
- Business workflows.
- Error handling.

---

# 4. Project Folder Structure

```text
backend/
│
├── src/
│   │
│   ├── config/
│   │   ├── database.js
│   │   └── firebase-admin.js
│   │
│   ├── middleware/
│   │   ├── authenticate.js
│   │   ├── authorize.js
│   │   ├── errorHandler.js
│   │   └── validation.js
│   │
│   ├── modules/
│   │   │
│   │   ├── users/
│   │   ├── restaurants/
│   │   ├── branches/
│   │   ├── categories/
│   │   ├── menu/
│   │   ├── modifiers/
│   │   ├── tables/
│   │   ├── orders/
│   │   ├── payments/
│   │   ├── kitchen/
│   │   ├── inventory/
│   │   └── reports/
│   │
│   ├── routes/
│   │   └── index.js
│   │
│   ├── utils/
│   │
│   ├── app.js
│   └── server.js
│
├── database/
│   ├── migrations/
│   ├── seeds/
│   └── queries/
│       ├── crud/
│       ├── business/
│       └── reports/
│
├── tests/
│
├── scripts/
│
├── .env
├── .env.example
├── .gitignore
└── package.json
```

## 4.1 Module Structure

Each business module should follow a consistent structure.

Example:

```text
modules/
└── restaurants/
    ├── restaurant.routes.js
    ├── restaurant.controller.js
    ├── restaurant.service.js
    └── restaurant.repository.js
```

| File | Responsibility |
|---|---|
| restaurant.routes.js | Defines API endpoints |
| restaurant.controller.js | Handles HTTP requests |
| restaurant.service.js | Implements business rules |
| restaurant.repository.js | Executes database queries |

Not every module needs all four files immediately. Follow the project's conventions and introduce files when required.

---

# 5. Database Architecture

## 5.1 Database Overview

The application uses PostgreSQL with 19 main tables.

### Users and Restaurant Management

1. `users`
2. `restaurants`
3. `branches`
4. `restaurant_memberships`

### Menu Management

5. `categories`
6. `menu_items`
7. `branch_menu_items`
8. `modifiers`

### Restaurant Operations

9. `restaurant_tables`
10. `kitchen_stations`

### Order Management

11. `orders`
12. `order_items`
13. `order_item_modifiers`
14. `order_history`

### Payments

15. `payments`

### Inventory Management

16. `ingredients`
17. `inventory`
18. `menu_item_ingredients`
19. `inventory_transactions`

## 5.2 Important Database Relationships

- One restaurant has many branches.
- One restaurant has many categories.
- One category has many menu items.
- One menu item can be available at multiple branches.
- Each branch can have different prices for the same menu item.
- One menu item can have multiple modifiers.
- One branch has many restaurant tables.
- One branch has many kitchen stations.
- One customer can place many orders.
- One order contains many order items.
- One order item can contain multiple modifier snapshots.
- One order can have multiple payment records.
- One order can have multiple history records.
- One restaurant has many ingredients.
- One branch maintains its own ingredient inventory.

## 5.3 Database Rules

- Use UUID primary keys.
- Use foreign keys to maintain relationships.
- Use PostgreSQL constraints to protect data integrity.
- Use parameterized SQL queries.
- Use database transactions for multi-step business operations.
- Store monetary values using `NUMERIC`, not floating-point types.
- Keep USD and KHR amounts separate.
- Preserve historical order item and modifier names and prices.
- Do not delete important historical business records.

---

# 6. Authentication and Authorization

## 6.1 Authentication Flow

Firebase Authentication handles the login process.

The backend verifies Firebase ID tokens through Firebase Admin SDK.

```text
Customer / Staff
      |
      | Sign in
      v
Firebase Authentication
      |
      | Firebase ID Token
      v
Frontend Application
      |
      | Authorization: Bearer <ID_TOKEN>
      v
Express Backend
      |
      v
authenticate Middleware
      |
      | Verify ID Token
      v
Firebase Admin SDK
      |
      | Verified Firebase UID
      v
PostgreSQL Users Table
      |
      v
Authorized API Processing
```

## 6.2 Firebase ID Token

A Firebase ID token is a temporary authentication token.

It is different from:

- Firebase UID: Persistent Firebase user identifier.
- PostgreSQL user ID: UUID identifying the user's database record.

The frontend sends the ID token in the HTTP Authorization header:

```http
Authorization: Bearer FIREBASE_ID_TOKEN
```

The backend verifies it with:

```js
const decodedToken = await auth.verifyIdToken(token);
```

Never use a Firebase UID as an authentication token.

## 6.3 User Synchronization

After successful authentication, the frontend can call:

```http
POST /api/v1/users/sync
```

The backend:

1. Verifies the Firebase ID token.
2. Extracts the Firebase UID.
3. Finds or creates the PostgreSQL user profile.
4. Returns the synchronized user profile.

Firebase owns login credentials. PostgreSQL owns application profile data.

## 6.4 User Roles

The application supports these roles:

| Role | Responsibility |
|---|---|
| Customer | Browse restaurants and place orders |
| Admin | Manage restaurant operations |
| Manager | Manage assigned restaurant operations |
| Cashier | Handle payment and cashier operations |
| Server | Manage dine-in service and orders |
| Cook | Manage kitchen preparation |
| Driver | Handle delivery operations |

Staff memberships and roles are stored in `restaurant_memberships`.

The `customer` is an application user and is not a staff membership role in that table.

## 6.5 Authorization Rules

- Authentication confirms who the user is.
- Authorization confirms what the user is allowed to do.
- Staff permissions must be checked against active restaurant memberships.
- Branch-specific memberships must be respected.
- Restaurant-level memberships must be interpreted according to the existing access rules.
- Customers can access their own profiles and orders.
- Customers cannot assign themselves staff roles.
- Users cannot modify another restaurant's data without authorization.

Never trust a role supplied in a request body.

---

# 7. API Design

## 7.1 API Base URL

Development:

```text
http://localhost:5000/api/v1
```

Production:

```text
https://your-backend-domain.com/api/v1
```

## 7.2 API Versioning

All REST API endpoints use:

```text
/api/v1
```

Future API changes that introduce incompatible behavior should use a new API version rather than silently breaking existing clients.

## 7.3 HTTP Methods

| Method | Purpose |
|---|---|
| GET | Retrieve data |
| POST | Create data or execute an operation |
| PATCH | Partially update data |
| PUT | Replace a resource where appropriate |
| DELETE | Delete a resource where appropriate |

## 7.4 API Response Convention

Successful response:

```json
{
  "success": true,
  "message": "Operation completed successfully.",
  "data": {}
}
```

Error response:

```json
{
  "success": false,
  "message": "Something went wrong."
}
```

Validation error:

```json
{
  "success": false,
  "message": "Validation failed.",
  "errors": [
    {
      "field": "email",
      "message": "A valid email address is required."
    }
  ]
}
```

## 7.5 HTTP Status Codes

| Status | Meaning |
|---|---|
| 200 | Successful request |
| 201 | Resource created |
| 204 | Successful request with no response body |
| 400 | Invalid request |
| 401 | Authentication required |
| 403 | Permission denied |
| 404 | Resource not found |
| 409 | Resource conflict |
| 422 | Business rule validation failed |
| 500 | Internal server error |

---

# 8. API Modules and Responsibilities

## 8.1 Users Module

Responsible for user profile synchronization and management.

Implemented endpoints:

| Method | Endpoint | Description |
|---|---|---|
| POST | `/users/sync` | Synchronize Firebase user |
| GET | `/users/me` | Retrieve current profile |
| PATCH | `/users/me` | Update current profile |

## 8.2 Restaurants Module

Responsible for:

- Creating restaurants.
- Retrieving restaurant information.
- Updating restaurant details.
- Activating or deactivating restaurants.

## 8.3 Branches Module

Responsible for:

- Creating branches.
- Retrieving restaurant branches.
- Updating branch information.
- Managing branch availability.

## 8.4 Categories Module

Responsible for:

- Creating food categories.
- Retrieving categories.
- Updating categories.
- Managing category availability and sorting.

## 8.5 Menu Module

Responsible for:

- Creating menu items.
- Retrieving menu items.
- Updating food information.
- Managing food images.
- Managing branch-specific prices and availability.

## 8.6 Modifiers Module

Responsible for:

- Creating food modifiers.
- Updating modifier prices.
- Managing modifier availability.
- Retrieving modifiers for menu items.

Examples:

- Extra cheese.
- Extra beef.
- Large size.
- Extra rice.

## 8.7 Tables Module

Responsible for:

- Creating restaurant tables.
- Managing table capacity.
- Managing table availability.
- Retrieving table information.
- Supporting dine-in table identification through QR tokens.

## 8.8 Orders Module

Responsible for:

- Creating customer orders.
- Retrieving order information.
- Retrieving customer order history.
- Managing order statuses.
- Calculating order totals.
- Saving order item snapshots.
- Recording order history.

Supported order types:

- `dine_in`
- `pickup`
- `delivery`

Supported statuses:

- `placed`
- `accepted`
- `preparing`
- `ready`
- `completed`
- `canceled`
- `refunded`

## 8.9 Payments Module

Responsible for:

- Creating payment records.
- Retrieving payment information.
- Updating payment status.
- Recording transaction references.
- Supporting refund records and payment history.

Supported methods:

- `cash`
- `card`
- `bank_transfer`
- `qr_payment`
- `digital_wallet`

Supported payment statuses:

- `pending`
- `paid`
- `failed`
- `refunded`
- `partially_refunded`

Never store raw card numbers, CVV values, or sensitive payment credentials.

## 8.10 Kitchen Module

Responsible for:

- Retrieving incoming orders.
- Managing kitchen stations.
- Grouping order items by preparation station.
- Updating preparation status.
- Tracking ready items.

Supported item preparation statuses:

- `pending`
- `accepted`
- `preparing`
- `ready`
- `served`
- `canceled`

## 8.11 Inventory Module

Responsible for:

- Managing ingredients.
- Managing branch inventory.
- Recording stock movements.
- Tracking low-stock ingredients.
- Managing ingredient requirements for menu items.

Supported transaction types:

- `stock_in`
- `stock_out`
- `adjustment`
- `waste`

## 8.12 Reports Module

Responsible for:

- Sales reports.
- Revenue reports.
- Order statistics.
- Menu performance.
- Branch performance.
- Payment statistics.
- Inventory reports.
- Dashboard analytics.

---

# 9. Core Business Workflows

## 9.1 Customer Ordering Workflow

```text
Customer Registers / Signs In
            |
            v
Firebase Authentication
            |
            v
Backend Verifies ID Token
            |
            v
User Profile Synchronization
            |
            v
Browse Restaurants
            |
            v
Select Branch
            |
            v
Browse Menu
            |
            v
Select Food and Modifiers
            |
            v
Add Items to Cart
            |
            v
Choose Ordering Type
            |
            v
Submit Order
            |
            v
Backend Validates Order
            |
            v
Calculate Prices and Totals
            |
            v
Save Order and Order Items
            |
            v
Record Initial Order History
            |
            v
Notify Restaurant / Kitchen
            |
            v
Track Order Status
            |
            v
Complete Order and Payment
```

## 9.2 Order Calculation

The backend must calculate order totals.

The frontend may display estimated totals, but the backend must retrieve authoritative prices and validate all values before saving an order.

Basic calculation:

```text
Subtotal = Sum of all order item line totals

Tax Amount = Calculated tax

Service Charge = Applicable service charge

Discount Amount = Valid discount

Total = Subtotal
      + Tax Amount
      + Service Charge
      - Discount Amount
```

The backend must not trust:

- Frontend-submitted prices.
- Frontend-submitted totals.
- Frontend-submitted discounts.
- Unavailable menu items.
- Invalid modifiers.

## 9.3 Order Status Workflow

```text
placed
   |
   v
accepted
   |
   v
preparing
   |
   v
ready
   |
   v
completed
```

Cancellation and refunds must follow the appropriate business rules.

Every order status change must be recorded in `order_history`.

Payment status must remain separate from order status.

## 9.4 Payment Workflow

```text
Order Created
      |
      v
Payment Record Created
      |
      v
Payment Pending
      |
      +------> Failed
      |
      v
Payment Paid
      |
      v
Payment Recorded
```

Cash and digital payments are supported. Actual digital gateway integration must be implemented and verified separately before accepting real online payments.

## 9.5 Inventory Workflow

```text
Ingredient Stock
       |
       v
Inventory Quantity
       |
       v
Stock In / Stock Out / Adjustment / Waste
       |
       v
Inventory Transaction
       |
       v
Updated Inventory
       |
       v
Low Stock Monitoring
```

Inventory changes should be performed atomically with their corresponding transaction records.

Automatic deduction based on completed orders or recipes must follow an explicitly implemented business rule.

---

# 10. Real-time Communication

Socket.IO is used for real-time operational updates.

Potential event names:

| Event | Purpose |
|---|---|
| `order:new` | Notify kitchen of new order |
| `order:accepted` | Notify relevant clients of acceptance |
| `order:preparing` | Notify preparation started |
| `order:ready` | Notify that food is ready |
| `order:completed` | Notify order completion |
| `order:status_updated` | Notify relevant clients of status changes |

These are proposed event conventions. Implement and document the actual event contracts when the Socket.IO module is completed.

## 10.1 Socket.IO Security

- Authenticate socket connections.
- Verify restaurant membership before joining staff rooms.
- Verify customer ownership before joining customer order rooms.
- Do not allow clients to update order status directly through unrestricted socket events.
- Perform business operations through authorized backend logic.
- Emit notifications only after successful database operations.

---

# 11. Database Development

## 11.1 Migrations

Database migrations define the database structure.

Location:

```text
database/migrations/
```

The initial migration is:

```text
001_initial_restaurant_schema.sql
```

It creates the application's 19 core tables, indexes, foreign keys, and constraints.

Future schema changes should be introduced through new migrations rather than modifying an already-applied migration without a controlled migration process.

## 11.2 Seed Data

Location:

```text
database/seeds/
```

Seed data is used for development and testing.

Example:

- Demo restaurants.
- Demo branches.
- Demo menu items.
- Demo categories.
- Demo modifiers.
- Demo tables.
- Demo inventory.
- Demo orders.

Seed data must follow the actual database schema and must not expose production customer data.

## 11.3 SQL Query Organization

Location:

```text
database/queries/
├── crud/
├── business/
└── reports/
```

CRUD queries handle normal database operations.

Business queries handle multi-step operations such as order processing and inventory management.

Reporting queries handle business analytics.

## 11.4 SQL Security

Always use parameterized queries.

Correct:

```js
const result = await pool.query(
  "SELECT * FROM users WHERE firebase_uid = $1",
  [firebaseUid]
);
```

Incorrect:

```js
const result = await pool.query(
  `SELECT * FROM users WHERE firebase_uid = '${firebaseUid}'`
);
```

Never build SQL by concatenating untrusted user input.

---

# 12. Environment Configuration

The backend uses environment variables for configuration.

The following names describe the expected configuration. Never commit actual credentials or secret values.

| Variable | Purpose |
|---|---|
| `PORT` | Backend server port |
| `DATABASE_URL` | Neon PostgreSQL connection string |
| `FIREBASE_PROJECT_ID` | Firebase project identifier |
| `GOOGLE_APPLICATION_CREDENTIALS` | Path to Firebase service-account credentials |
| `FRONTEND_URL` | Approved frontend origin or comma-separated origins (for example, `http://localhost:5173`) |
| `NODE_ENV` | Runtime environment |

The Firebase service-account JSON file must remain private and must never be committed to Git.

The `.env` file must be included in `.gitignore`.

Use `.env.example` only for placeholder configuration names and descriptions.

---

# 13. Installation and Development

## 13.1 Requirements

Install:

- Node.js
- npm
- PostgreSQL-compatible database access
- Git
- Firebase project

## 13.2 Install Dependencies

From the backend directory:

```bash
npm install
```

## 13.3 Start Development Server

```bash
npm run dev
```

## 13.4 Start Production Server

```bash
npm start
```

## 13.5 Run Tests

```bash
npm test
```

## 13.6 API Health Check

The project should expose a health endpoint that confirms the application is running.

Example:

```http
GET /health
```

The endpoint should not reveal credentials, connection strings, or internal infrastructure details.

---

# 14. Error Handling and Validation

All API endpoints must validate incoming data.

Validation should include:

- Required fields.
- Correct data types.
- String length limits.
- Valid UUID formats.
- Allowed status values.
- Positive quantities.
- Valid currencies.
- Valid relationships.
- Resource ownership and membership.

The centralized error handler should return consistent JSON responses.

Do not expose:

- Database connection strings.
- SQL statements containing sensitive values.
- Firebase service-account details.
- Internal stack traces in production.
- Authentication tokens.

---

# 15. Testing Strategy

The backend should use a layered testing strategy.

## 15.1 Unit Tests

Test individual services and business logic.

Examples:

- Order total calculation.
- Payment validation.
- Inventory quantity validation.
- Order status transition validation.

## 15.2 Integration Tests

Test database interactions and API integration.

Examples:

- User synchronization.
- Restaurant creation.
- Menu retrieval.
- Order creation.
- Payment recording.

## 15.3 Authentication Tests

Test:

- Missing token.
- Invalid token.
- Expired token.
- Valid token.
- User without a synchronized profile.

## 15.4 Authorization Tests

Test:

- Customer accessing their own order.
- Customer attempting to access another customer's order.
- Staff accessing an assigned branch.
- Staff attempting to access an unauthorized branch.
- Inactive membership.
- Invalid role permissions.

## 15.5 Business Workflow Tests

Test:

- Creating an order with valid items.
- Rejecting unavailable menu items.
- Preventing client-controlled prices.
- Recording order status history.
- Preventing negative inventory.
- Handling payment failures.
- Processing refunds correctly.

---

# 16. Git and Team Development

The project has three primary responsibilities:

| Team Member | Responsibility |
|---|---|
| Backend Developer / Team Lead | API, database, authentication, business logic |
| Frontend Developer | Customer website and dashboard interfaces |
| DevOps Developer | Deployment, infrastructure, environment configuration, CI/CD |

Recommended branch structure:

```text
main
│
├── develop
│
├── feature/backend-*
├── feature/frontend-*
│
├── fix/backend-*
├── fix/frontend-*
│
└── chore/devops-*
```

## Git Workflow

1. Create a feature branch from `develop`.
2. Implement one task.
3. Test the changes locally.
4. Commit with a descriptive message.
5. Push the branch.
6. Create a Pull Request.
7. Review the code.
8. Merge into `develop`.
9. Merge tested releases into `main`.

Example:

```bash
git checkout develop
git pull origin develop

git checkout -b feature/backend-orders

git add .
git commit -m "feat(orders): implement order creation"

git push -u origin feature/backend-orders
```

Never commit `.env`, Firebase service-account JSON files, database credentials, or private keys.

---

# 17. Backend Development Roadmap

The implementation should proceed in manageable phases.

| Phase | Module / Task | Goal |
|---|---|---|
| 1 | Backend foundation | Express, configuration, database connection |
| 2 | Authentication | Firebase token verification |
| 3 | Users | Profile synchronization and management |
| 4 | Authorization | Restaurant and branch membership checks |
| 5 | Restaurants | Restaurant management APIs |
| 6 | Branches | Branch management APIs |
| 7 | Categories and Menu | Menu catalog APIs |
| 8 | Modifiers | Food customization |
| 9 | Tables | Dine-in table management |
| 10 | Orders | Customer order processing |
| 11 | Payments | Payment records and status management |
| 12 | Kitchen | Kitchen operations and order updates |
| 13 | Inventory | Stock and ingredient management |
| 14 | Reports | Business reports and analytics |
| 15 | Real-time | Socket.IO operational notifications |
| 16 | Testing and security | Integration testing and hardening |
| 17 | Deployment | Production deployment and monitoring |

---

# 18. Definition of Done

A module is not considered complete simply because its routes exist.

Each module must:

- Follow the Modular Monolith architecture.
- Follow existing database relationships.
- Use parameterized SQL.
- Validate request input.
- Authenticate protected requests.
- Authorize access to the correct restaurant and branch.
- Follow business rules.
- Handle expected errors.
- Return consistent API responses.
- Include relevant tests.
- Pass the available test suite.
- Have documented API endpoints.

---

# 19. Development Principles

The backend team must follow these principles:

1. **Keep the architecture modular.** Each module should have a clear business responsibility.
2. **Keep controllers thin.** Business logic belongs in services.
3. **Keep SQL safe.** Always use parameterized queries.
4. **Protect customer data.** Customers must only access their own private records.
5. **Enforce restaurant boundaries.** Staff must only access resources permitted by their memberships.
6. **Calculate financial values on the backend.** Never trust frontend-submitted totals.
7. **Use transactions.** Multi-step database operations must maintain consistency.
8. **Preserve historical records.** Orders and payments must remain accurate even when menu information changes.
9. **Separate authentication from authorization.** A valid Firebase token does not automatically grant business permissions.
10. **Test before merging.** Every completed module must be tested.

---

# 20. Project Status

This document describes the target backend architecture and development standards. It does not imply that every listed module or feature has already been implemented.

The current implementation includes the backend foundation, database connection, Firebase Admin initialization, authentication middleware, user profile synchronization, and initial category/menu functionality.

The remaining modules and advanced workflows should be marked complete only after implementation and testing.

**The existing README, backend code, and PostgreSQL migration remain the source of truth for project-specific implementation decisions.**
