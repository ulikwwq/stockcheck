# Authorization

Authorization determines what an authenticated user is allowed to access and modify.

The system uses Spring Security to enforce authorization.

Authentication identifies the user.

Authorization determines whether the authenticated user has permission to perform a specific operation.

Authorization must be enforced by the backend.

Frontend restrictions are not considered authorization.

## Authorization Context

Every protected operation must be evaluated using:

- Authenticated User
- User Role
- User Tenant
- Resource Ownership

All four elements must be considered where applicable.

## Role-Based Authorization

The system has three roles:

- SUPER_ADMIN
- OWNER
- SELLER

Each role has a defined set of permissions.

SUPER_ADMIN has platform-level permissions.

OWNER has business-level permissions within their Tenant.

SELLER has limited operational permissions within their Tenant.

## SUPER_ADMIN Authorization

SUPER_ADMIN can perform platform-level operations such as:

- Create Tenant.
- Create Owner.
- Activate Tenant.
- Suspend Tenant.
- Manage Owner accounts.
- Reset Owner passwords.
- View Tenants.
- Manage platform settings.
- View platform-level logs.

SUPER_ADMIN does not automatically have unrestricted operational access to every Tenant.

Tenant operational access must only be provided when explicitly required by the system design.

## OWNER Authorization

OWNER can perform business operations within their own Tenant.

Allowed operations include:

- View products.
- Create products.
- Edit products.
- Manage inventory.
- Set purchase prices.
- Set default sale prices.
- Create Sellers.
- Manage Sellers.
- View sales.
- View profit.
- View inventory.
- View relevant audit history.
- Manage business settings.

OWNER cannot:

- Create another Owner.
- Create SUPER_ADMIN.
- Access another Tenant.
- Change their Tenant.
- Access resources belonging to another Tenant.

## SELLER Authorization

SELLER can perform limited sales operations within their own Tenant.

Allowed operations include:

- View products.
- View available stock.
- View selling prices.
- Create sales.
- Specify a custom selling price for a sale.
- View permitted sales information.

SELLER cannot:

- View purchase prices.
- View profit.
- Create products.
- Edit products.
- Manually modify inventory.
- Create Sellers.
- Create Owners.
- Manage business settings.
- Access another Tenant.

## Tenant Authorization

Every Tenant-owned resource must be checked against the authenticated user's Tenant.

A request is allowed only when the resource belongs to the user's Tenant and the user's role permits the requested operation.

A Tenant ID supplied by the frontend must never override the Tenant associated with the authenticated user.

The backend must determine the Tenant from the authenticated security context.

## Resource Ownership

Authorization must verify the ownership relationship of the requested resource.

Examples include:

- User belongs to Tenant.
- Shop belongs to Tenant.
- Product belongs to Shop.
- Sale belongs to Shop.
- Seller belongs to Tenant.
- AuditLog belongs to Tenant.

The backend must follow these relationships when determining whether access is allowed.

## Protected Endpoints

Every protected API endpoint must enforce authorization.

Authorization must be applied before executing the business operation.

A user must not be able to bypass authorization by directly calling an API endpoint.

Changing frontend routes, hiding buttons, modifying request parameters, or manually sending HTTP requests must not bypass backend authorization.

## Forbidden Operations

When an authenticated user does not have permission to perform an operation, the backend must reject the request.

The appropriate HTTP response is:

403 Forbidden

The response must not expose internal security information.

## Unauthorized Requests

When a request does not contain valid authentication, the backend must reject the request as unauthenticated.

The appropriate HTTP response is:

401 Unauthorized

Authentication and authorization errors must remain separate.

## Tenant Isolation

Tenant isolation is part of authorization.

A user belonging to Tenant A must not access Tenant B resources.

Examples:

- Tenant A Owner → Tenant A Product: allowed.
- Tenant A Owner → Tenant B Product: forbidden.
- Tenant A Seller → Tenant A Product: allowed.
- Tenant A Seller → Tenant B Product: forbidden.

The same rule applies to sales, inventory, Sellers, StockMovements, profit, and AuditLogs.

## Backend Authority

The backend is the final authority for authorization.

The frontend may adapt the interface according to the user's role, but this is only a user interface feature.

Every sensitive operation must be independently authorized by the backend.

Authorization must not depend on:

- Hidden frontend buttons.
- Frontend routes.
- Client-side role checks.
- Client-provided Tenant IDs.
- Client-provided user IDs.
- Client-provided permissions.

## Authorization Principle

A user may perform an operation only when:

- The user is authenticated.
- The user's role allows the operation.
- The resource belongs to the user's Tenant when Tenant ownership applies.
- The user has the required resource-level access.

If any required authorization condition fails, the backend must reject the operation.