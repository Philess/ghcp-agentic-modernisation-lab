# Order Service Backend

A small Spring Boot REST API for managing customer orders. It is used as a demo application for **application code modernization** (Java upgrade, CVE remediation, and Azure migration scenarios). This intentionally outdated workshop baseline is not for production use.

## Tech Stack

| Layer      | Technology                                  |
| ---------- | ------------------------------------------- |
| Language   | Java 8                                       |
| Framework  | Spring Boot 2.7.18 (Web, Data JPA, Validation) |
| Database   | H2 (in-memory)                               |
| Build      | Maven                                         |

## Project Structure

```
pom.xml                     # Maven build for the backend
src/main/java/...           # Spring Boot application code
  OrderServiceApplication   # Application entry point
  model/Order               # JPA entity + simple status enum
  repository/OrderRepository# Spring Data JPA repository
  service/OrderService      # Business logic
  web/OrderController        # REST endpoints
  config/                   # Web config + data seeding
src/main/resources/         # application.properties
src/test/java/...           # Unit and web tests
```

## Prerequisites

- JDK 17+ and Maven 3.6+ (the build currently targets Java 8 for the initial modernization baseline)

Run the commands below from the directory containing `pom.xml`.

## Running the Backend

```pwsh
mvn spring-boot:run
```

The API starts on **http://localhost:8080**. An in-memory H2 database is seeded with sample orders on startup, and the H2 console is available at http://localhost:8080/h2-console (JDBC URL `jdbc:h2:mem:orders`, user `sa`, no password).

To build a runnable JAR:

```pwsh
mvn clean package
java -jar target/order-service-1.0.0.jar
```

## API Reference

Base path: `/api/orders`

| Method | Endpoint                              | Description                              |
| ------ | ------------------------------------- | ---------------------------------------- |
| GET    | `/api/orders`                         | List all orders                          |
| GET    | `/api/orders/{id}`                    | Get a single order by ID (404 if absent) |
| GET    | `/api/orders/customer/{customer}/total` | Sum of order amounts for a customer    |
| POST   | `/api/orders`                         | Create a new order                       |
| PATCH  | `/api/orders/{id}/status?status={value}` | Update an order status                |

### Order model

```json
{
  "id": 1,
  "customer": "alice",
  "amount": 120.50,
  "createdAt": "2026-06-09T12:00:00.000+00:00",
  "status": "PENDING"
}
```

`customer` must not be blank and `amount` must be at least `0.01`. New orders always start as `PENDING`. Supported statuses are `PENDING`, `PROCESSING`, and `COMPLETED`; this demo deliberately uses direct status updates rather than a workflow engine or transition history.

### Example requests

```pwsh
# List orders
curl http://localhost:8080/api/orders

# Create an order
curl -X POST http://localhost:8080/api/orders `
  -H "Content-Type: application/json" `
  -d '{ "customer": "carol", "amount": 99.99 }'

# Total spend for a customer
curl http://localhost:8080/api/orders/customer/alice/total

# Update an order status
curl -X PATCH "http://localhost:8080/api/orders/1/status?status=PROCESSING"
```

## Testing

```pwsh
mvn test
```

Tests cover the repository, service, validation, and web controller layers.

## Intentional Scope

The application stays compact so its Java modernization path remains easy to inspect. Authentication, durable production storage, customer/product/line-item models, status history, server-side querying and pagination, analytics endpoints, charts, bulk actions, exports, and notifications remain out of scope. Java, Spring Boot, and vulnerable dependency upgrades are separate workshop exercises.