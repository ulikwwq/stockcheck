# API

The backend exposes a versioned REST API.

The base API path is:

/api/v1

The API is responsible for communication between the frontend and backend.

All protected endpoints must require authentication and authorization.

The backend must determine the authenticated user, role, and Tenant context before executing protected operations.

## Authentication API

POST /api/v1/auth/login

Authenticates a user using username and password.

The backend verifies the credentials and establishes the authenticated security context.

## Product API

GET /api/v1/products

Returns products available to the authenticated user according to their role and Tenant.

POST /api/v1/products

Creates a new product.

This operation is available to OWNER.

GET /api/v1/products/{id}

Returns a specific product when the authenticated user has permission to access it.

PUT /api/v1/products/{id}

Updates a product.

This operation is available to OWNER.

Product responses for SELLER must not expose purchase price or profit.

## Seller API

GET /api/v1/sellers

Returns Sellers belonging to the authenticated Owner's Tenant.

This operation is available to OWNER.

POST /api/v1/sellers

Creates a Seller account.

The backend automatically assigns the Seller to the authenticated Owner's Tenant.

The Tenant must not be selected by the frontend.

This operation is available to OWNER.

## Sales API

GET /api/v1/sales

Returns sales that the authenticated user is permitted to view.

OWNER can view sales belonging to their Tenant.

SELLER can view only the sales information permitted by the system.

POST /api/v1/sales

Creates a new sale.

The backend must:

- Authenticate the user.
- Verify the user's role.
- Verify the Tenant.
- Validate the product.
- Validate available stock.
- Determine the selling price.
- Create the Sale.
- Create the SaleItem.
- Calculate profit.
- Update inventory.
- Create the StockMovement.
- Create the AuditLog.
- Commit the complete transaction.

If any operation fails, the complete transaction must be rolled back.

## Profit API

GET /api/v1/profit

Returns profit information available to the authenticated Owner.

SELLER must not be allowed to access profit information.

Profit must be calculated using the historical purchase and selling prices stored in SaleItems.

## Audit API

GET /api/v1/audit-logs

Returns audit records available to the authenticated Owner.

Audit records must be restricted to the authenticated Owner's Tenant.

SELLER must not access Owner-level audit history unless explicitly permitted by the system requirements.

## Tenant API

Tenant management is a platform-level operation.

SUPER_ADMIN can create and manage Tenants.

Tenant creation must create:

- Tenant.
- Owner account.
- Default Shop.

The Owner's Tenant must be assigned by the backend.

OWNER and SELLER must not be allowed to create or change Tenants.

## User API

User management must follow role permissions.

SUPER_ADMIN can manage Owner accounts according to platform permissions.

OWNER can create and manage Seller accounts within their own Tenant.

SELLER cannot create or manage other users.

## Authorization

Every protected endpoint must enforce backend authorization.

Authorization must consider:

- Authenticated user.
- Role.
- Tenant.
- Resource ownership.

The frontend must not be trusted to enforce permissions.

## Tenant Isolation

The API must never use a client-provided Tenant ID as the authority for access control.

The backend determines the Tenant from the authenticated security context.

A request for a resource belonging to another Tenant must be rejected.

Tenant isolation applies to:

- Products.
- Sellers.
- Sales.
- Inventory.
- Stock movements.
- Profit.
- Audit logs.

## HTTP Status Codes

The API uses consistent HTTP status codes.

400 Bad Request is used for invalid request data.

401 Unauthorized is used when authentication is missing or invalid.

403 Forbidden is used when the authenticated user does not have permission.

404 Not Found is used when the requested resource does not exist or is not accessible according to the API's resource handling rules.

409 Conflict is used for conflicts such as concurrent inventory operations or other business conflicts.

422 Validation Error is used for validation failures when this response is appropriate.

500 Internal Server Error is used for unexpected server errors.

## Error Responses

API errors must be understandable to the client.

Business errors should provide useful information.

For insufficient inventory, the response should identify that the requested quantity cannot be sold because the available quantity is insufficient.

Internal exceptions and stack traces must not be returned to users.

Sensitive information must not be exposed through API responses.

## Request Validation

The backend must validate all incoming requests.

The frontend must not be trusted to provide valid data.

Validation must include:

- Required fields.
- Valid prices.
- Valid quantities.
- Valid usernames.
- Valid product information.
- Valid sale information.

Business validation must be performed separately when required.

## Response Data

API responses must contain only information the authenticated user is authorized to receive.

Sensitive fields must not be exposed.

SELLER responses must not expose:

- Purchase price.
- Profit.

Authentication data and password hashes must never be returned.

## API Principle

The REST API is the controlled boundary between the frontend and backend.

All important business operations must be validated and authorized by the backend.

The API must preserve Tenant isolation, data integrity, security, historical transaction information, and inventory consistency.