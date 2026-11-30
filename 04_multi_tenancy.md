# Multi-Tenancy

The platform is a multi-tenant application.

A Tenant represents one independent business using the platform.

Multiple Tenants use the same application, frontend, backend, database, and application URL.

Each Tenant has its own isolated business data.

The main Tenant-owned data includes:

- Users.
- Shops.
- Products.
- Sales.
- SaleItems.
- StockMovements.
- AuditLogs.

## Tenant Structure

Each business has one Tenant.

Users belonging to a business are assigned to that Tenant.

The Owner belongs to one Tenant.

Sellers created by the Owner are automatically assigned to the same Tenant.

A Shop belongs to one Tenant.

Products belong to a Shop.

Sales belong to a Shop and are associated with a Seller.

Audit logs belong to a Tenant.

## Tenant Identification

Users do not select their Tenant during login.

The user provides authentication credentials.

After successful authentication, the system determines:

- User ID.
- User role.
- User Tenant.

The Tenant is obtained from the authenticated user's security context.

The frontend must never be trusted to determine the Tenant.

The backend must not use a Tenant ID supplied by the frontend as the source of authorization.

Tenant ownership must be determined from the authenticated user's security context and the relationships between entities.

## Tenant Isolation

Tenant isolation is a mandatory security requirement.

A user belonging to Tenant A must only be able to access resources belonging to Tenant A.

A user belonging to Tenant A must not be able to:

- View Tenant B products.
- Modify Tenant B products.
- View Tenant B Sellers.
- Modify Tenant B Sellers.
- View Tenant B sales.
- View Tenant B inventory.
- View Tenant B profit.
- View Tenant B stock movements.
- View Tenant B audit logs.

The same rules apply to every Tenant.

## Backend Enforcement

Every protected backend operation must verify Tenant ownership.

The backend must determine the authenticated user.

The backend must determine the user's Tenant.

The backend must verify that the requested resource belongs to that Tenant.

Only after successful verification may the operation continue.

Tenant isolation must be enforced at the backend and service level.

Frontend restrictions are not considered Tenant isolation.

## Resource Ownership

Tenant ownership must be maintained through entity relationships.

Users belong to a Tenant.

Shops belong to a Tenant.

Products belong to a Shop.

Sales belong to a Shop.

Sellers belong to a Tenant.

Audit logs belong to a Tenant.

The backend must use these relationships to verify access to resources.

## Tenant Creation

Only SUPER_ADMIN can create a Tenant.

When a Tenant is created, an Owner account is created for that Tenant.

A default Shop is also created for the Tenant.

The Owner cannot manually select or change the Tenant assignment.

The Owner cannot create another Tenant.

The Owner cannot move themselves or another user to a different Tenant.

## Tenant Status

A Tenant has a status.

The platform must support activating and suspending Tenants.

SUPER_ADMIN can manage Tenant status.

A suspended Tenant must not be able to operate normally according to the platform's authorization rules.

## Shared Database

All Tenants use the same PostgreSQL database.

The database contains data for multiple Tenants.

Logical isolation is maintained through Tenant relationships and backend authorization.

The initial architecture does not require a separate database for every Tenant.

## Security Principle

Tenant isolation must never depend on user input.

The authenticated user's Tenant is the source of truth.

The backend is responsible for enforcing Tenant isolation on every protected resource.

Tenant A and Tenant B must behave as completely independent businesses even though they use the same application infrastructure.