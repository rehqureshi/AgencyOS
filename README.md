# AgencyOS

A multi-tenant SaaS for marketing agencies to manage clients, budgets and payment status, with a live analytics dashboard. **Go (Gin) REST API + PostgreSQL** backend, **Flutter** frontend.

**[Live demo](https://agency-os-html.vercel.app/)**

![Go](https://img.shields.io/badge/Go-00ADD8?logo=go&logoColor=white)
![Gin](https://img.shields.io/badge/Gin-008ECF?logo=gin&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)

---

## Architecture

```mermaid
flowchart LR
    A[Flutter app<br/>Provider state, fl_chart] -- HTTPS + Bearer JWT --> B[Go / Gin API<br/>Render]
    B -- JWT middleware --> C{Protected routes}
    C --> D[(PostgreSQL<br/>Neon)]
```

## Features

- **Auth**: sign-up and login with **bcrypt**-hashed passwords; stateless **JWT (HS256)** sessions validated by middleware on every protected route.
- **Tenant isolation**: every client query is scoped by `user_id` from the verified token (`WHERE id = $1 AND user_id = $2`), so one agency can never read or modify another's data.
- **Client CRUD**: create, list, update and delete clients with monthly budget, status and payment status.
- **Analytics dashboard**: totals, payment-status and client-status breakdowns and budget distribution, aggregated in SQL (`GROUP BY`) and charted in Flutter.
- **Safe SQL**: parameterised queries throughout; `ON DELETE CASCADE` foreign key from clients to users.

## API

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/register` | – | Create account |
| `POST` | `/login` | – | Returns a JWT |
| `GET` | `/clients` | JWT | List the caller's clients |
| `POST` | `/clients` | JWT | Create a client |
| `PUT` | `/clients/:id` | JWT | Update a client |
| `DELETE` | `/clients/:id` | JWT | Delete a client |
| `GET` | `/dashboard/summary` | JWT | Client count and total monthly budget |
| `GET` | `/dashboard/payment-status` | JWT | Clients grouped by payment status |
| `GET` | `/dashboard/client-status` | JWT | Clients grouped by status |
| `GET` | `/dashboard/budget-distribution` | JWT | Budget distribution |

## Data model

```mermaid
erDiagram
    USERS ||--o{ CLIENTS : owns
    USERS { int id PK
            text email
            text password "bcrypt hash" }
    CLIENTS { int id PK
              int user_id FK
              text business_name
              int monthly_budget
              text status
              text payment_status
              timestamp created_at }
```

## Run locally

**Backend**

```bash
cd backend
cp .env.example .env          # set DATABASE_URL and JWT_SECRET
psql "$DATABASE_URL" -f schema.sql
go run main.go                # serves on $PORT (default 8080)
```

**Frontend**

```bash
cd frontend
flutter pub get
flutter run -d chrome         # point baseUrl in lib/services/api_service.dart at your backend
```

## Project structure

```
backend/
  main.go        # Gin router, JWT middleware, handlers
  schema.sql     # PostgreSQL schema
frontend/lib/
  screens/       # login, signup, dashboard, client list, add client
  providers/     # dashboard state (Provider)
  services/      # API client
  models/        # Client, User
```
