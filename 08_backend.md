# Backend

The backend is responsible for the application's business logic, authentication, authorization, data management, inventory consistency, transaction processing, and security.

The backend is implemented using:

- Java
- Spring Boot
- Spring Security
- Spring Data JPA
- Hibernate
- Gradle
- Flyway
- PostgreSQL

The backend exposes a versioned REST API.

The API uses the following base path:

/api/v1

## Backend Responsibilities

The backend is responsible for:

- Authentication.
- Authorization.
- Tenant identification.
- Tenant isolation.
- User management.
- Product management.
- Seller management.
- Sales.
- Inventory management.
- Profit calculation.
- Stock movements.
- Audit logs.
- Business validation.
- Database transactions.
- Concurrency protection.
- Error handling.

The backend is the final authority for all security and business rules.

## Architecture

The backend uses a domain and feature-oriented architecture.

The main application areas are:

- auth
- tenant
- user
- product
- sale
- inventory
- audit
- common
- config

Each feature contains the components required to implement its functionality.

The main application layers are:

- Controller
- Service
- Repository
- DTO
- Entity
- Mapper
- Validation

## Controller

Controllers expose REST API endpoints.

Controllers are responsible for:

- Receiving HTTP requests.
- Validating request structure.
- Calling the appropriate service.
- Returning HTTP responses.

Controllers must not contain complex business logic.

Business rules must be implemented in services or appropriate domain logic.

## Service

Services contain application and business logic.

Services are responsible for:

- Applying business rules.
- Performing authorization-related business checks.
- Managing Tenant ownership.
- Coordinating repositories.
- Executing transactions.
- Calculating business values.
- Coordinating related operations.

Services must ensure that related operations remain consistent.

## Repository

Repositories provide database access.

Repositories use Spring Data JPA.

Repositories are responsible for retrieving and persisting entities.

Database queries must respect Tenant ownership and authorization requirements.

Repository access must not allow users to retrieve resources belonging to another Tenant.

## Entity

Entities represent database records.

Entities are managed through JPA and Hibernate.

Core entities are:

- Tenant
- User
- Shop
- Product
- Sale
- SaleItem
- StockMovement
- AuditLog

Entity relationships must reflect the database design.

## DTO

DTOs are used for communication between the API and clients.

API requests and responses should use DTOs instead of exposing database entities directly.

DTOs must contain only the information required for the specific operation.

Sensitive fields such as password hashes must never be exposed through API responses.

Seller responses must not expose purchase prices or profit.

## Mapper

Mappers convert between entities and DTOs.

Mapping logic must ensure that sensitive or unauthorized fields are not exposed.

The response structure must depend on the operation and the permissions of the authenticated user.

## Validation

Backend validation must verify incoming data before business operations are executed.

Validation must cover:

- Required fields.
- Valid prices.
- Valid quantities.
- Valid usernames.
- Valid user data.
- Valid product data.
- Valid sale data.

Business validation must also verify conditions such as:

- User authorization.
- Tenant ownership.
- Product availability.
- Sufficient inventory.
- Valid sale price.
- Valid user status.

## Security

Spring Security is responsible for authentication and authorization.

The authenticated security context must provide the identity of the current user.

The security context must be used to determine:

- User ID.
- Role.
- Tenant context.

The backend must not trust user identity, role, or Tenant information supplied by the frontend.

## Tenant Context

The backend must establish the Tenant context from the authenticated user.

OWNER and SELLER operations must be restricted to their own Tenant.

Tenant context must be applied to all Tenant-owned resources.

SUPER_ADMIN operates outside the normal Tenant structure.

## Transactions

Important business operations must use database transactions.

The sale operation must be atomic.

A sale transaction includes:

- Authentication.
- Authorization.
- Tenant verification.
- Product validation.
- Stock validation.
- Selling price determination.
- Sale creation.
- SaleItem creation.
- Profit calculation.
- Inventory update.
- StockMovement creation.
- AuditLog creation.

If any part of the operation fails, the complete transaction must be rolled back.

## Inventory Consistency

The backend must prevent negative inventory.

Before completing a sale, the backend must verify that sufficient stock exists.

Inventory updates must be performed atomically with the sale operation.

Concurrent sales must be protected using appropriate database transaction and locking or atomic update strategies.

## Error Handling

The backend must return consistent HTTP status codes.

The system uses appropriate responses such as:

- 400 Bad Request
- 401 Unauthorized
- 403 Forbidden
- 404 Not Found
- 409 Conflict
- 422 Validation Error
- 500 Internal Server Error

Business errors must be understandable.

Internal exceptions and stack traces must not be exposed to users.

## Configuration

Backend configuration must use environment variables for sensitive values.

Sensitive configuration includes:

- Database credentials.
- JWT secret.
- Storage credentials.
- CORS configuration.
- Other required secrets.

Credentials and secrets must not be hardcoded in source code.

## Database

The backend connects to PostgreSQL.

Spring Data JPA and Hibernate are used for persistence.

Flyway manages database migrations.

Database schema changes must be performed through Flyway migrations.

## API Versioning

All application API endpoints use the versioned API path:

/api/v1

The API must maintain a consistent structure and naming convention.

## Backend Principle

The backend must be responsible for enforcing the complete application model.

The frontend is a client of the backend.

The backend must never rely on frontend restrictions for:

- Authentication.
- Authorization.
- Tenant isolation.
- Inventory protection.
- Business validation.
- Data integrity.
- Financial calculations.
- Historical data protection.