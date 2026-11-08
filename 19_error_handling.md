# Error Handling

The system must use a consistent error-handling strategy across the backend API.

Errors must be predictable, understandable, secure, and consistent.

The backend is responsible for detecting errors and returning appropriate HTTP responses.

The frontend is responsible for displaying appropriate messages to the user.

## Error Categories

The main error categories are:

- Validation errors.
- Authentication errors.
- Authorization errors.
- Resource not found errors.
- Business rule errors.
- Conflict errors.
- Internal server errors.

## HTTP Status Codes

The API uses the following HTTP status codes.

### 400 Bad Request

Used when the request structure or submitted data is invalid.

Examples:

- Missing required field.
- Invalid data format.
- Invalid quantity.
- Invalid price format.

### 401 Unauthorized

Used when authentication is required but the request does not contain valid authentication.

Examples:

- Missing authentication.
- Invalid authentication.
- Expired authentication.

### 403 Forbidden

Used when the user is authenticated but does not have permission to perform the requested operation.

Examples:

- SELLER attempts to create a Product.
- SELLER attempts to access profit.
- OWNER attempts to access another Tenant's Product.

### 404 Not Found

Used when the requested resource does not exist or cannot be returned according to the API's resource-access rules.

Examples:

- Product does not exist.
- Sale does not exist.
- Seller does not exist.

The response must not reveal sensitive information about resources belonging to another Tenant.

### 409 Conflict

Used when the requested operation conflicts with the current state of the system.

Examples:

- Concurrent inventory conflict.
- Duplicate operation.
- Resource state conflict.

### 422 Validation Error

Used when the request is structurally valid but cannot be processed because business validation fails.

Examples:

- Insufficient inventory.
- Invalid business state.
- Operation violates a business rule.

### 500 Internal Server Error

Used for unexpected server-side failures.

Internal errors must not expose implementation details to the client.

## Error Response

API errors must use a consistent response structure.

The response should provide:

- HTTP status.
- Error code.
- Human-readable message.
- Timestamp.
- Request or correlation identifier when available.

The response must not expose:

- Stack traces.
- Database errors.
- SQL queries.
- Passwords.
- Security secrets.
- Internal credentials.
- Sensitive implementation details.

## Validation Errors

Request validation must occur before executing the business operation.

Validation errors must identify the fields that require correction when appropriate.

Examples include:

- Product name is required.
- Quantity must be greater than zero.
- Purchase price must be valid.
- Sale price must be valid.

The frontend can perform client-side validation for better user experience, but backend validation remains mandatory.

## Authentication Errors

Authentication failures must return an appropriate unauthorized response.

Authentication errors must not reveal whether a particular username exists when such information could create a security risk.

Passwords must never appear in error messages.

## Authorization Errors

An authenticated user who does not have permission must receive a forbidden response.

Authorization failures must not reveal internal permission implementation details.

The backend must enforce authorization even when the frontend hides the corresponding action.

## Tenant Isolation Errors

Tenant isolation is part of authorization.

A user must not be able to determine information about another Tenant by modifying resource identifiers or Tenant identifiers.

Requests targeting resources outside the authenticated user's Tenant must be rejected according to the API's security rules.

The response must not disclose unnecessary information about the existence of another Tenant's resources.

## Inventory Errors

If a Seller attempts to sell more units than are available, the operation must fail.

The Product quantity must remain unchanged.

No successful Sale must be created.

No successful SaleItem must be created.

No successful inventory decrease must remain.

No successful StockMovement for the rejected Sale must remain.

The frontend must receive an appropriate business error.

## Transaction Errors

If a transactional operation fails, all related database changes must be rolled back.

The API must not return a successful response for an operation that was not committed.

## Duplicate Operations

Critical operations must handle duplicate requests safely.

A repeated request must not unintentionally create duplicate business records.

When the system detects a conflict, it must return an appropriate conflict response.

## Global Exception Handling

The backend should use a centralized exception-handling mechanism.

Unexpected exceptions must be converted into consistent API error responses.

Controllers must not contain repetitive exception-handling logic.

Business exceptions should be represented by appropriate application exceptions.

## Logging

Errors may be logged on the backend for troubleshooting and monitoring.

Logs must not contain:

- Passwords.
- Password hashes.
- Authentication secrets.
- Database credentials.
- Access tokens.
- Other sensitive security information.

Business errors should be logged at an appropriate level.

Unexpected server errors should contain enough technical information for developers to investigate the problem without exposing that information to the client.

## Frontend Error Handling

The frontend must handle API errors consistently.

The frontend should display useful messages for:

- Invalid input.
- Unauthorized access.
- Forbidden operations.
- Missing resources.
- Inventory conflicts.
- Server errors.

The frontend must not display raw stack traces or internal server errors.

## Error Consistency

All API endpoints must follow the same error-handling principles.

The same type of error should use the same HTTP status and error structure throughout the application.

This allows the frontend to handle errors predictably.

## Error Principle

Errors must fail safely.

A failed operation must not leave partial database changes.

Security errors must not reveal sensitive information.

Business errors must be understandable.

Unexpected errors must be handled centrally and safely.

The backend remains responsible for validating, authorizing, and safely rejecting invalid operations.