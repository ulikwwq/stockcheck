# Authentication

Authentication is the process used to verify the identity of a user before allowing access to the application.

The system uses Spring Security for authentication.

The application has three user roles:

- SUPER_ADMIN
- OWNER
- SELLER

Users authenticate using a username and password.

Users do not select a Tenant during login.

The system determines the user's Tenant from the authenticated user's account.

## Login

The authentication flow is:

1. User opens the application.
2. User enters username and password.
3. Frontend sends the credentials to the authentication API.
4. Backend verifies the credentials.
5. Backend verifies the user status.
6. Backend establishes the authenticated security context.
7. The authenticated context contains the User ID, role, and Tenant context when applicable.
8. The backend returns the authentication result.
9. Frontend uses the authentication state to access protected resources.

The authentication endpoint is versioned under the REST API.

The login endpoint is:

POST /api/v1/auth/login

## Password Storage

Passwords must never be stored as plaintext.

The database stores only password hashes.

The password hashing mechanism uses a secure password hashing algorithm.

The project uses Argon2 or BCrypt as specified by the project security implementation.

Password hashes must never be returned through API responses.

Passwords must never be written to application logs.

Passwords must never be stored in frontend storage or transmitted anywhere except the authentication request over HTTPS in production.

## User Identity

After successful authentication, the backend must know:

- User ID
- Username
- Role
- Tenant context

The authenticated User ID is used when recording operations such as sales, stock movements, and audit logs.

The authenticated identity must come from the security mechanism and must not be trusted from arbitrary request data.

## Tenant Context

OWNER and SELLER users belong to a Tenant.

The Tenant associated with the authenticated user becomes the Tenant context for protected business operations.

The frontend does not provide the Tenant as an authorization source.

The backend determines the Tenant from the authenticated user.

SUPER_ADMIN operates outside the normal Tenant structure.

## Authentication State

Protected API endpoints require an authenticated user unless the endpoint is explicitly public.

Unauthenticated requests to protected endpoints must be rejected.

The frontend must maintain the authentication state required to communicate with protected backend endpoints.

The frontend must not be considered the authority for authentication or authorization.

## User Status

Users have a status.

The authentication process must verify that the user is allowed to access the system.

Suspended or inactive users must not be allowed to perform normal authenticated operations.

User status management is controlled according to the user's role and permissions.

## Authentication Security

The authentication system must protect against unauthorized access.

The implementation must ensure that:

- Passwords are securely hashed.
- Password hashes are never exposed.
- Authentication credentials are validated by the backend.
- Protected endpoints require authentication.
- User identity cannot be forged through request parameters.
- Tenant identity cannot be selected by the user during login.
- Role information comes from the authenticated security context.
- Sensitive authentication configuration is stored using environment variables.
- Production communication uses HTTPS.

## Authentication and Authorization

Authentication determines who the user is.

Authorization determines what the authenticated user is allowed to do.

After authentication, every protected operation must also pass authorization checks.

Authorization must consider:

- Authenticated user
- User role
- User Tenant
- Resource ownership

Successful authentication alone does not grant unrestricted access.

## Authentication and Tenant Isolation

Authentication establishes the identity of the user.

The authenticated identity determines the Tenant for OWNER and SELLER users.

The backend uses this Tenant context when accessing Tenant-owned resources.

A user from Tenant A must not be able to authenticate as or access resources belonging to Tenant B.

Changing or providing a Tenant ID in a request must not allow a user to change their Tenant context.

Tenant isolation remains a backend responsibility.

## Authentication Errors

Invalid credentials must result in an appropriate authentication error.

Unauthenticated requests to protected resources must return an appropriate unauthorized response.

Internal authentication errors must not expose sensitive implementation details.

Passwords and other sensitive credentials must never appear in error messages or logs.

## Password Management

Users may change their own passwords according to their permissions.

SUPER_ADMIN can reset Owner passwords according to platform permissions.

Password reset operations must be recorded in the audit system.

The system must never expose the previous password.

The system stores only the resulting password hash.

## Authentication Principle

The backend is the final authority for authentication.

The frontend only provides the user interface for entering credentials and maintaining the client-side authentication state.

Every protected operation must rely on the authenticated backend security context rather than user-supplied identity, role, or Tenant information.