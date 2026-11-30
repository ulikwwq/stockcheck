# Project Structure

The project is divided into two main applications:

- Backend
- Frontend

The backend and frontend are separate applications.

The backend is responsible for business logic, security, database access, and the REST API.

The frontend is responsible for the user interface and communication with the REST API.

## Backend Structure

The backend follows a feature-oriented structure.

The main structure is:

backend/

- src/
  - main/
    - java/
      - application/
        - Application.java
        - config/
        - common/
        - auth/
        - tenant/
        - user/
        - product/
        - sale/
        - inventory/
        - audit/
    - resources/
      - application.yml
      - db/
        - migration/

- build.gradle
- settings.gradle

The exact Java package name is defined by the project implementation and must remain consistent throughout the backend.

## Backend Feature Structure

Each major feature should contain the components required for that feature.

A feature can contain:

- Controller
- Service
- Repository
- Entity
- DTO
- Mapper
- Validation
- Exception handling

The structure should keep related business functionality together.

## Common Backend Components

The common package contains functionality shared by multiple features.

Examples include:

- Common exceptions.
- API error models.
- Shared utilities.
- Shared validation.
- Security-related helpers.
- Common response structures.

Common functionality must not contain business logic belonging specifically to another feature.

## Configuration

The config package contains application configuration.

Examples include:

- Spring Security configuration.
- Database configuration.
- CORS configuration.
- Application configuration.
- Storage configuration.

Sensitive configuration values must come from environment variables.

## Authentication

The auth package contains authentication functionality.

It includes:

- Login.
- Password verification.
- Security configuration.
- Authenticated user context.
- Authentication-related DTOs.
- Authentication-related services.

## Tenant

The tenant package contains Tenant management functionality.

It includes:

- Tenant creation.
- Tenant status management.
- Tenant-related DTOs.
- Tenant-related services.
- Tenant-related repositories.

## User

The user package contains user management functionality.

It includes:

- User management.
- Role management.
- User status management.
- Seller management where appropriate.
- Password management.

User authorization must remain consistent with the role and Tenant model.

## Product

The product package contains Product functionality.

It includes:

- Product creation.
- Product editing.
- Product status management.
- Product retrieval.
- Product search.
- Product filtering.
- Product-related DTOs.

Product inventory changes must be handled according to the Inventory rules.

## Sale

The sale package contains Sale functionality.

It includes:

- Sale creation.
- Sale retrieval.
- SaleItem management.
- Selling price handling.
- Profit calculation.
- Sale validation.

The Sale service coordinates the complete Sale transaction.

## Inventory

The inventory package contains inventory functionality.

It includes:

- Inventory increases.
- Inventory adjustments.
- Inventory validation.
- StockMovement creation.
- Inventory-related business rules.

Inventory operations must remain transactional and must prevent negative inventory.

## Audit

The audit package contains AuditLog functionality.

It includes:

- AuditLog creation.
- Audit history retrieval.
- Audit-related DTOs.
- Audit-related authorization.

Audit records must remain protected by Tenant isolation and role authorization.

## Database Migrations

Database migrations are stored under:

src/main/resources/db/migration/

Flyway manages database schema changes.

Each schema change must be represented by a migration.

Migration files must use the Flyway naming convention.

Existing migrations must not be modified after they have been applied to a shared or production database.

New schema changes must use new migration files.

## Frontend Structure

The frontend follows a feature-oriented React structure.

The main structure is:

frontend/

- src/
  - app/
  - components/
  - features/
    - auth/
    - products/
    - sellers/
    - sales/
    - profit/
    - settings/
    - admin/
  - services/
  - types/
  - assets/
  - main.tsx

- public/
- index.html
- package.json
- vite.config.ts
- tsconfig.json

## App

The app directory contains application-level configuration.

Examples include:

- Router configuration.
- Authentication state.
- Global providers.
- Application layout.
- Protected route handling.

## Components

The components directory contains reusable UI components.

Reusable components should be independent from specific business features whenever possible.

Examples include:

- Buttons.
- Inputs.
- Modals.
- Tables.
- Dialogs.
- Loading indicators.
- Error messages.
- Navigation components.

## Features

The features directory contains business-specific frontend functionality.

Each feature contains its own:

- Components.
- API functions.
- Hooks.
- Types.
- Local state.
- Pages.

Business-specific UI logic should remain inside its corresponding feature.

## Services

The services directory contains shared communication logic.

The main responsibility is API communication.

Examples include:

- HTTP client.
- Authentication requests.
- Common API handling.
- Error handling.

Feature-specific API functions may remain inside their respective feature directories.

## Types

The types directory contains shared TypeScript types.

Types should describe API contracts and shared frontend models.

Sensitive backend fields must not be added to frontend types unless the corresponding API is explicitly authorized to return them.

## Routing

React Router is used for frontend routing.

Routes must be organized according to the application areas and user roles.

Protected routes require authentication.

Role-specific routes must be restricted according to the authenticated user's role.

Frontend route protection is not a replacement for backend authorization.

## Separation of Responsibilities

The backend owns:

- Authentication.
- Authorization.
- Tenant isolation.
- Business rules.
- Inventory.
- Profit.
- Database operations.
- Transactions.
- Audit history.

The frontend owns:

- User interface.
- Navigation.
- Forms.
- Client-side validation.
- API communication.
- User feedback.
- Presentation of backend data.

## Project Structure Principle

The project structure must remain predictable and maintainable.

Related functionality should remain grouped together.

Security-sensitive logic must remain in the backend.

Business rules must not be duplicated between frontend and backend in a way that creates conflicting sources of truth.

The backend remains the authoritative source for business data and rules.