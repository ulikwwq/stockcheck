# Database Migrations

Database schema changes are managed exclusively through Flyway.

The PostgreSQL database is the source of persistent application data.

Every database structure change must be represented by a Flyway migration.

## Migration Location

Migration files are stored in:

src/main/resources/db/migration/

The backend uses Flyway to discover and execute migration files.

## Migration Naming

Migration files must follow the Flyway naming convention.

Example:

V1__create_initial_schema.sql

V2__add_product_status.sql

V3__add_audit_logs.sql

Version numbers must be unique.

Migration names must clearly describe the change introduced by the migration.

## Initial Schema

The initial migration creates the database structure required by the application.

The initial schema includes the core entities:

- Tenant
- User
- Shop
- Product
- Sale
- SaleItem
- StockMovement
- AuditLog

The initial migration must create the required:

- Tables.
- Primary keys.
- Foreign keys.
- Constraints.
- Indexes.
- Unique constraints.

## Foreign Keys

Database relationships must be represented using foreign keys.

Important relationships include:

Tenant → User

Tenant → Shop

Shop → Product

Shop → Sale

Sale → SaleItem

Product → StockMovement

User → Sale

User → StockMovement

Tenant → AuditLog

Foreign keys must preserve referential integrity.

## Constraints

The database must enforce important data integrity rules where appropriate.

Examples include:

- Required fields.
- Unique usernames where required.
- Valid relationships.
- Non-negative inventory quantities.
- Valid status values.
- Valid role values.

Application-level validation remains required.

Database constraints provide an additional layer of protection.

## Indexes

Indexes must be created for fields frequently used for:

- Authentication.
- Tenant filtering.
- Product lookup.
- Seller lookup.
- Sale lookup.
- Inventory operations.
- Audit log retrieval.

Indexes must support expected query patterns without creating unnecessary database overhead.

## Tenant Indexing

Tenant-related fields must be indexed where appropriate.

Examples include:

- User.tenant_id
- Shop.tenant_id
- AuditLog.tenant_id

Resources accessed through Tenant relationships must also have appropriate indexes.

The database design must support efficient Tenant-specific queries.

## Migration Immutability

A migration that has already been applied must not be modified.

Once a migration has been applied to a shared or production database, the migration becomes part of the database history.

If a change is required, a new migration must be created.

Example:

V4__change_product_fields.sql

must be created instead of modifying:

V3__create_products.sql

## Migration Order

Migrations are executed in version order.

A migration must not depend on database structures that have not yet been created.

Dependencies between migrations must remain explicit through their version order.

## Development Database

During development, Flyway applies migrations automatically according to the backend configuration.

Developers must not manually modify the schema in a way that is not represented by a migration.

If the schema changes, the corresponding migration must be created.

## Production Database

Production database changes must be applied through Flyway migrations.

Manual production schema changes are not part of the normal development process.

Every production schema change must have a corresponding versioned migration.

## Data Migration

When a schema change affects existing data, the migration must preserve existing business information.

Historical sales must not be damaged.

Historical SaleItem prices and profit must remain intact.

StockMovement history must remain intact.

AuditLog history must remain intact.

Tenant relationships must remain intact.

## Destructive Changes

Destructive database changes must be treated carefully.

Columns or tables containing historical business information must not be removed without a defined migration strategy.

Historical transaction data must be preserved.

A schema change must not silently destroy:

- Sales.
- SaleItems.
- Inventory history.
- StockMovements.
- AuditLogs.
- Tenant relationships.

## Rollback

Flyway migrations should be designed so that the application can be safely deployed in a controlled sequence.

The project does not rely on automatic migration rollback.

If an applied migration must be reversed, a new migration or controlled database procedure must be used.

Migration history must remain consistent with the actual database state.

## Schema Version

Flyway maintains the database schema version.

The application must not assume a schema version that has not been applied.

Backend deployment and database migration execution must be coordinated.

## Migration Testing

New migrations must be tested before being applied to production.

Testing must verify:

- Migration executes successfully.
- Required tables exist.
- Foreign keys are valid.
- Constraints work correctly.
- Existing data remains valid.
- Backend entities remain compatible with the schema.

## Migration Principle

Flyway is the single mechanism used by the project for controlled database schema evolution.

Every schema change must be versioned, reproducible, reviewable, and applied consistently across environments.

Database migrations must preserve data integrity, Tenant isolation, historical business records, and compatibility with the backend.