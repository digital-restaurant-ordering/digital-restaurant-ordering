# 🍽️ Digital Restaurant Ordering System

**A Web-Based Restaurant Ordering and Management Platform**

![Project Status](https://img.shields.io/badge/Status-In%20Development-orange)
![Frontend](https://img.shields.io/badge/Frontend-HTML%2FCSS%2FJavaScript-blue)
![Backend](https://img.shields.io/badge/Backend-Node.js-green)
![Database](https://img.shields.io/badge/Database-Neon%20PostgreSQL-purple)
![Authentication](https://img.shields.io/badge/Auth-Firebase-yellow)

---

## 1. Project Overview

The **Digital Restaurant Ordering System** is a web-based platform designed to digitalize restaurant ordering and management operations.

The system allows customers to browse restaurant menus, select food, place orders, and track their order status. Restaurant staff can manage orders, menus, tables, payments, and kitchen operations through dedicated management interfaces.

The platform aims to improve restaurant operational efficiency, reduce manual ordering errors, and provide a convenient digital ordering experience.

### Main Objectives

- Digitalize restaurant ordering processes.
- Provide customers with an easy-to-use online ordering experience.
- Centralize restaurant order and menu management.
- Improve communication between cashiers and kitchen staff.
- Manage payments and order transactions.
- Provide restaurant administrators with operational information and sales reports.
- Build a scalable architecture that can support future restaurant operations.

---

## 2. Project Scope

The system consists of three major interfaces.

### 2.1 Customer Interface

Customers can:

- Browse food categories and menus.
- View food descriptions, images, and prices.
- Select food modifiers and additional ingredients.
- Add and remove food from their shopping cart.
- Choose an ordering method.
- Place restaurant orders.
- View order confirmations.
- Track order progress.
- View their order history.

### 2.2 Restaurant Management Dashboard

Restaurant administrators and staff can:

- View restaurant dashboard information.
- Manage food categories.
- Create, update, and remove menu items.
- Manage food availability.
- Manage restaurant tables.
- View and manage customer orders.
- Record customer payments.
- Monitor inventory.
- View sales reports.
- Manage staff accounts and permissions.

### 2.3 Kitchen Display System (KDS)

Kitchen staff can:

- View incoming orders.
- Accept new orders.
- View food preparation details.
- Update preparation status.
- Mark orders as ready.
- Monitor order preparation progress.

---

## 3. Ordering Methods

The platform supports three main ordering methods.

| Ordering Method | Description |
|---|---|
| Dine-in | Customers order food for consumption inside the restaurant. |
| Takeout / Pickup | Customers order online and collect their food at the restaurant. |
| Delivery | Customers order food and receive it at their delivery address. |

### General Ordering Workflow

1. Customer browses the restaurant menu.
2. Customer selects food and modifiers.
3. Customer adds items to the cart.
4. Customer selects an ordering method.
5. Customer submits the order.
6. Backend validates the order and calculates the total.
7. Order information is stored in the database.
8. Restaurant staff receive the order.
9. Kitchen staff prepare the food.
10. Kitchen updates the order status.
11. Customer receives order updates.
12. Order is completed and payment records are maintained.

---

## 4. Technology Stack

The project uses the following technologies.

| Technology | Purpose |
|---|---|
| HTML5 | Website structure |
| CSS3 | Website styling and responsive layouts |
| JavaScript | Frontend functionality and interactions |
| Node.js | Backend runtime |
| Express.js | REST API framework |
| Firebase Authentication | User authentication |
| Firebase Admin SDK | Backend authentication verification |
| Neon PostgreSQL | Relational database |
| Git | Version control |
| GitHub | Repository and team collaboration |

### Technology Architecture

```text
                    CUSTOMERS / STAFF
                           |
                           v
                HTML + CSS + JAVASCRIPT
                     FRONTEND
                           |
                           |
                    REST API / JSON
                           |
                           v
                    NODE.JS + EXPRESS
                       BACKEND
                           |
             +-------------+-------------+
             |                           |
             v                           v
       FIREBASE AUTH                 NEON DB
       Authentication              PostgreSQL
             |                           |
             +-------------+-------------+
                           |
                           v
                  RESTAURANT OPERATIONS
             Orders / Menu / Payments / Kitchen
```

### Authentication Architecture

Firebase handles user authentication, while the Node.js backend verifies Firebase ID tokens through Firebase Admin SDK.

The backend also checks user roles and permissions before allowing access to protected resources.

Neon PostgreSQL stores application profiles, restaurant information, orders, and other business data.

---

## 5. System Architecture

The project follows a **Modular Monolith Architecture**.

Instead of separating every business function into independent microservices, the backend is organized into independent modules inside one Node.js application.

### Backend Modules

| Module | Responsibility |
|---|---|
| Authentication | Verify user identity |
| Users | Manage customer and staff profiles |
| Menu | Manage food categories and menu items |
| Modifiers | Manage food sizes and additional ingredients |
| Orders | Manage restaurant orders |
| Payments | Manage payment records and transactions |
| Tables | Manage restaurant tables and QR ordering |
| Kitchen | Manage food preparation and order status |
| Inventory | Manage ingredients and stock |
| Reports | Generate restaurant sales reports |

---

## 6. Database Design

The project uses **Neon PostgreSQL** as its primary relational database.

### Proposed Core Database Tables

| Table | Description |
|---|---|
| users | Stores user profiles and roles |
| restaurants | Stores restaurant information |
| branches | Stores restaurant branch information |
| categories | Stores food categories |
| menu_items | Stores food information and prices |
| modifiers | Stores additional food options |
| orders | Stores main order information |
| order_items | Stores individual items belonging to orders |
| payments | Stores payment records |
| tables | Stores restaurant table information |
| inventory | Stores ingredient and stock information |
| kitchen_stations | Stores kitchen preparation stations |
| order_history | Stores order status changes and audit records |

### Important Database Relationships

- One restaurant can have multiple branches.
- One category can contain multiple menu items.
- One order can contain multiple order items.
- One customer can create multiple orders.
- One order can have associated payment records.
- One restaurant branch can contain multiple tables.
- One kitchen station can process multiple order items.

The final database structure and foreign-key relationships will be documented in `docs/DATABASE_DESIGN.md`.

---

## 7. Order Status Management

The system uses standardized order statuses.

| Status | Description |
|---|---|
| `placed` | Customer has submitted an order. |
| `accepted` | Restaurant has accepted the order. |
| `preparing` | Kitchen is preparing the food. |
| `ready` | Food is ready for pickup or serving. |
| `completed` | Order has been completed. |
| `canceled` | Order has been canceled. |
| `refunded` | Payment has been refunded. |

Order status changes must be validated by the backend.

The frontend should display the status returned by the backend rather than independently deciding the order state.

---

## 8. Business Logic

The system must enforce the following business rules.

### 8.1 Menu Management

- Each food item belongs to a category.
- Food items have names, descriptions, prices, and availability status.
- Food items can have additional options and modifiers.
- Unavailable food must not be accepted in new orders.

### 8.2 Order Management

- An order must contain at least one valid item.
- The backend validates food prices and availability.
- The backend calculates the final order amount.
- Order items retain the agreed price at the time of ordering.
- Invalid or unavailable items must be rejected.
- Order status changes must be recorded.

### 8.3 Payment Management

- Store payment method and payment status.
- Support payment records for cash and future digital payment integrations.
- Never store raw card numbers or CVV.
- Refund operations must be authorized and recorded.

### 8.4 Inventory Management

- Monitor ingredient quantities.
- Track stock availability.
- Identify low-stock ingredients.
- Update menu availability when necessary.

### 8.5 Staff Permissions

The proposed staff roles include:

| Role | Responsibility |
|---|---|
| Admin | Manage restaurant operations |
| Manager | Manage daily restaurant activities |
| Cashier | Handle orders and payments |
| Server | Handle dine-in service |
| Cook | Prepare food and update kitchen status |
| Driver | Handle delivery operations |
| Customer | Browse menu and place orders |

The backend must enforce permissions independently of the frontend interface.

### 8.6 Pricing and Currency

The research specification includes:

- Cambodian Riel (KHR).
- US Dollar (USD).
- VAT assumption of 10%.
- Configurable service charge, with a proposed range of 5–10% for dine-in.
- Discounts and promotional pricing.

Tax and pricing rules must be configurable and confirmed against the restaurant's actual requirements before production.

---

## 9. Project Folder Structure

The proposed repository structure is:

```text
digital-restaurant-ordering/
│
├── frontend/
│   ├── public/
│   │   ├── images/
│   │   └── icons/
│   │
│   ├── src/
│   │   ├── css/
│   │   ├── js/
│   │   │   ├── config/
│   │   │   │   └── firebase-config.js
│   │   │   ├── auth/
│   │   │   ├── api/
│   │   │   ├── customer/
│   │   │   ├── admin/
│   │   │   ├── pos/
│   │   │   ├── kitchen/
│   │   │   └── components/
│   │   │
│   │   └── pages/
│   │
│   ├── index.html
│   └── package.json
│
├── backend/
│   ├── src/
│   │   ├── config/
│   │   │   ├── database.js
│   │   │   └── firebase-admin.js
│   │   │
│   │   ├── middleware/
│   │   │   ├── authenticate.js
│   │   │   ├── authorize.js
│   │   │   └── errorHandler.js
│   │   │
│   │   ├── modules/
│   │   │   ├── users/
│   │   │   ├── menu/
│   │   │   ├── orders/
│   │   │   ├── payments/
│   │   │   ├── tables/
│   │   │   ├── inventory/
│   │   │   └── reports/
│   │   │
│   │   ├── routes/
│   │   ├── utils/
│   │   ├── app.js
│   │   └── server.js
│   │
│   ├── database/
│   │   ├── migrations/
│   │   └── seeds/
│   │
│   ├── tests/
│   ├── .env.example
│   └── package.json
│
├── devops/
│   ├── github/
│   │   └── workflows/
│   ├── deployment/
│   ├── scripts/
│   └── README.md
│
├── docs/
│   ├── DATABASE_DESIGN.md
│   ├── API_DOCUMENTATION.md
│   └── DEVELOPMENT_GUIDELINES.md
│
├── .gitignore
└── README.md
```

---

## 10. Team Structure and Responsibilities

The project is developed by a three-member team.

### Member 1 – Backend Developer & Team Lead

**Branch:** `backend`

Responsibilities:

- Design database architecture.
- Configure Neon PostgreSQL.
- Configure Firebase Admin SDK.
- Develop REST APIs.
- Implement authentication and authorization.
- Implement restaurant business logic.
- Develop order and payment management.
- Write API documentation.
- Review team pull requests.
- Coordinate development and integration.

### Member 2 – Frontend Developer

**Branch:** `frontend`

Responsibilities:

- Build customer website.
- Build restaurant menu interface.
- Develop shopping cart and checkout.
- Implement Firebase Client SDK.
- Develop login and registration.
- Build admin dashboard.
- Build POS interface.
- Build kitchen dashboard.
- Integrate backend APIs.
- Implement responsive design.

### Member 3 – DevOps Engineer

**Branch:** `devops`

Responsibilities:

- Manage GitHub repository configuration.
- Configure branch protection.
- Configure development environments.
- Coordinate Firebase and Neon environments.
- Deploy frontend and backend.
- Configure environment variables.
- Configure GitHub Actions.
- Implement CI/CD.
- Monitor application availability.
- Document deployment procedures.
- Establish database backup strategy.

---

## 11. Git Branching Strategy

The project uses a team-based Git branching strategy.

### Main Branches

| Branch | Purpose | Owner |
|---|---|---|
| `main` | Stable production code | Team Lead |
| `backend` | Backend development | Member 1 |
| `frontend` | Frontend development | Member 2 |
| `devops` | Infrastructure development | Member 3 |

### Feature Branches

Developers must create feature branches from their assigned development branch.

Examples:

```text
backend
├── feature/auth-api
├── feature/menu-api
├── feature/order-api
└── feature/payment-api

frontend
├── feature/customer-menu
├── feature/ordering-cart
├── feature/admin-dashboard
└── feature/kitchen-dashboard

devops
├── feature/ci-cd
├── feature/deployment
├── feature/environment-setup
└── feature/monitoring
```

### Git Workflow

1. Switch to your assigned development branch.
2. Pull the latest changes.
3. Create a feature branch.
4. Develop and test your changes.
5. Commit your code.
6. Push the feature branch.
7. Open a Pull Request.
8. Review and approve the changes.
9. Merge into the corresponding development branch.
10. Team Lead integrates stable development branches into `main`.

### Commit Message Convention

Use conventional commit messages.

```text
feat: add menu API
fix: correct order total calculation
docs: update API documentation
style: improve customer menu UI
refactor: organize order service
test: add order API tests
chore: configure deployment
```

### Important Git Rules

- Never develop directly on `main`.
- Never push another developer's work without permission.
- Always pull before creating new feature branches.
- Never commit `.env` files.
- Use Pull Requests for code integration.
- Test code before requesting approval.
- Resolve merge conflicts carefully.

---

## 12. API Design

The backend provides REST APIs for frontend communication.

### Proposed API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/menu` | Retrieve food menu |
| GET | `/api/menu/:id` | Retrieve food details |
| POST | `/api/orders` | Create a new order |
| GET | `/api/orders/:id` | Retrieve order details |
| PATCH | `/api/orders/:id/status` | Update order status |
| POST | `/api/payments` | Create payment record |
| GET | `/api/tables` | Retrieve restaurant tables |
| GET | `/api/inventory` | Retrieve inventory |
| GET | `/api/reports/sales` | Retrieve sales reports |

All protected endpoints require a valid Firebase ID token.

The frontend sends the token through the HTTP Authorization header:

```http
Authorization: Bearer FIREBASE_ID_TOKEN
```

API documentation will be maintained in:

`docs/API_DOCUMENTATION.md`

---

## 13. Environment Configuration

Each application must maintain its own environment configuration.

### Backend Environment

Create `backend/.env`:

```env
PORT=5000
NODE_ENV=development

DATABASE_URL=YOUR_NEON_DATABASE_URL

FIREBASE_PROJECT_ID=YOUR_FIREBASE_PROJECT_ID

# Configure Firebase Admin credentials
# using a secure local credential method
# or your production hosting identity.
```

### Frontend Environment

Configure Firebase Client SDK using the Firebase project web configuration.

If using a frontend build tool, expose only the intended public configuration values.

Example:

```javascript
const firebaseConfig = {
    apiKey: "YOUR_FIREBASE_API_KEY",
    authDomain: "YOUR_FIREBASE_AUTH_DOMAIN",
    projectId: "YOUR_FIREBASE_PROJECT_ID",
    appId: "YOUR_FIREBASE_APP_ID"
};
```

### Security Rules

- Never upload `.env` files.
- Never expose database credentials.
- Never expose Firebase Admin private keys.
- Never put privileged credentials in browser JavaScript.
- Validate all incoming requests on the backend.
- Verify Firebase ID tokens before accessing protected APIs.

---

## 14. Installation and Setup

### Prerequisites

Install the following:

- Node.js
- npm
- Git
- GitHub account
- Firebase project
- Neon PostgreSQL project

### Step 1 – Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL

cd digital-restaurant-ordering
```

### Step 2 – Install Backend Dependencies

```bash
cd backend

npm install
```

### Step 3 – Configure Backend Environment

Create `.env` using `.env.example` as a reference.

Configure:

- Neon database connection.
- Server port.
- Firebase Admin credentials.

### Step 4 – Start Backend Server

```bash
npm run dev
```

### Step 5 – Install Frontend Dependencies

Open another terminal:

```bash
cd frontend

npm install
```

Configure Firebase Client SDK before starting the application.

### Step 6 – Start Frontend

```bash
npm run dev
```

The actual frontend and backend start commands will follow the scripts defined in their respective `package.json` files.

---

## 15. Development Roadmap

The project is divided into six development weeks.

| Week | Development Stage | Main Deliverables |
|---|---|---|
| 1 | Project Foundation | Repository, database, authentication setup |
| 2 | Authentication & Menu | Login, registration, menu APIs |
| 3 | Ordering System | Cart, checkout, order management |
| 4 | Restaurant Management | POS, kitchen, payment records |
| 5 | Inventory & Integration | Inventory, reporting, API integration |
| 6 | Testing & Deployment | Bug fixing, production deployment, documentation |

### Future Enhancements

Features planned for later development include:

- QR-based dine-in ordering.
- Delivery management.
- Digital wallet integration.
- Loyalty points.
- Promotions and discount codes.
- Split bills.
- Multiple restaurant branches.
- Advanced analytics.
- Offline mode and data synchronization.

---

## 16. Testing Strategy

Testing is required before integrating features into the production branch.

### Backend Testing

- Database connection.
- Authentication verification.
- Role-based access control.
- Menu API functionality.
- Order creation and validation.
- Price calculation.
- Payment record validation.
- Order status transitions.

### Frontend Testing

- Login and registration.
- Menu browsing.
- Shopping cart.
- Checkout process.
- Order tracking.
- Dashboard navigation.
- Responsive layouts.

### Integration Testing

- Firebase authentication with backend.
- Backend APIs with Neon PostgreSQL.
- Frontend with backend APIs.
- Customer order submission.
- Kitchen order status updates.
- Production environment connectivity.

---

## 17. Project Management

The team uses GitHub Projects to manage tasks and monitor progress.

### Task Status

| Status | Meaning |
|---|---|
| Backlog | Not started |
| In Progress | Currently developing |
| Review | Waiting for review |
| Done | Completed and accepted |

### Team Communication

Every team member should provide a short daily update:

1. What did I complete?
2. What am I working on?
3. What problems or blockers do I have?

Pull Requests must include a clear description of the changes and testing performed.

---

## 18. Project Goals and Expected Results

At the end of the initial development phase, the system should provide:

- A working customer ordering website.
- Secure user authentication.
- Restaurant menu management.
- Order creation and tracking.
- Restaurant staff management.
- Basic POS operations.
- Kitchen order management.
- Payment record management.
- PostgreSQL database integration.
- A deployed frontend and backend application.

The system will provide a foundation for future restaurant automation and management capabilities.

---

## 19. Development Team

| Position | Responsibility |
|---|---|
| Backend Developer & Team Lead | Backend architecture, APIs, database |
| Frontend Developer | Customer website and dashboards |
| DevOps Engineer | Infrastructure, CI/CD and deployment |

**Project:** Digital Restaurant Ordering System

**Development Approach:** Modular Monolith

**Version:** 1.0.0

**Status:** In Development

---

## 20. License

This project is developed for educational and software engineering purposes.

License and distribution terms will be determined by the project owners.

---

**Built with teamwork, clean code, and good engineering practices.** 🍽️

