# Frontend

The frontend is a single-page web application.

The frontend uses:

- React
- TypeScript
- Vite
- Tailwind CSS
- React Router

The frontend communicates with the backend through the REST API.

The frontend is responsible for displaying the user interface, handling user interactions, managing client-side application state, sending API requests, displaying API responses, and presenting errors to users.

The frontend is not responsible for enforcing security.

All authentication and authorization decisions must be enforced by the backend.

## Application Structure

The frontend is organized by features.

The main structure contains:

- app
- features
- shared
- components
- services
- types

The feature areas include:

- auth
- products
- sellers
- sales
- profit
- settings
- admin

## Authentication

The frontend provides the login interface.

Users enter:

- Username
- Password

The frontend sends the credentials to the authentication API.

After successful authentication, the frontend maintains the required authentication state and uses it when communicating with protected API endpoints.

The frontend must not determine the user's Tenant independently.

The authenticated backend context is the source of truth for user identity, role, and Tenant.

## Role-Based Interface

The frontend adapts the interface according to the authenticated user's role.

The three roles are:

- SUPER_ADMIN
- OWNER
- SELLER

Different roles have different navigation items and available interface actions.

## SUPER_ADMIN Interface

The Super Admin interface contains:

- Dashboard
- Tenants
- Owners
- System Logs
- Settings
- Logout

The Super Admin interface is focused on platform-level management.

## OWNER Interface

The Owner interface contains:

- Products
- Add Product
- Sellers
- Sales
- Profit
- Settings
- Logout

The Owner interface is focused on business management.

## SELLER Interface

The Seller interface contains:

- Products
- Sales
- Settings
- Logout

The Seller interface is focused on viewing products and performing sales.

## Products Interface

Products are displayed as a list or table rather than large product cards.

The product list should provide useful information according to the user's role.

OWNER can see:

- Product name
- Quantity
- Purchase price
- Sale price

SELLER can see:

- Product name
- Available quantity
- Sale price

SELLER must not see:

- Purchase price
- Profit

The product list should support:

- Search
- Sorting
- Filtering
- Pagination or Show More
- Editing where permitted

## Product Creation

OWNER can access the product creation interface.

The product form contains:

- Photo
- Name
- Description
- Purchase price
- Sale price
- Quantity

Required fields are:

- Name
- Purchase price
- Sale price
- Quantity

Optional fields are:

- Photo
- Description

The frontend validates form input for usability, but the backend performs the final validation.

## Seller Interface

OWNER can access Seller management.

The Owner can create Seller accounts and manage them.

SELLER does not have access to Seller management.

The frontend must not display Seller management controls to SELLER users.

The backend must still enforce the restriction.

## Sales Interface

SELLER can initiate a sale from the product interface.

The primary sales action is the Sold operation.

When the Seller selects a product for sale, the frontend allows the Seller to:

- Use the default selling price.
- Enter a custom selling price.
- Confirm the sale.

The frontend sends the sale request to the backend.

The backend performs all final validation and transaction processing.

## Profit Interface

Profit information is available to OWNER.

SELLER must not have access to the profit interface.

The frontend must not display profit information to SELLER.

The backend must also reject unauthorized profit requests.

## Settings

Settings are displayed according to the authenticated role.

OWNER settings can contain:

- Business information
- Profile information
- Password change
- Basic business preferences

SELLER settings can initially contain:

- Profile
- Password change

SUPER_ADMIN settings contain platform-level settings.

The exact settings can evolve during development.

## Routing

React Router is used for frontend routing.

Routes must be organized according to application areas and user roles.

Protected frontend routes require an authenticated user.

Role-specific routes should only be displayed to users with the appropriate role.

Frontend route protection is a user interface mechanism and does not replace backend authorization.

## API Communication

The frontend communicates with the backend through the REST API.

API communication must use the versioned API path:

/api/v1

The frontend must handle:

- Successful responses
- Validation errors
- Authentication errors
- Authorization errors
- Not found errors
- Conflict errors
- Server errors

## Error Display

API errors should be displayed in an understandable form.

Business errors should provide useful information to the user.

The frontend must not display internal stack traces or sensitive backend information.

## Data Handling

The frontend must use API responses as the source of business data.

The frontend must not calculate or modify authoritative business values such as:

- Inventory
- Profit
- Historical transaction prices

These values are determined by the backend.

## Security Principle

The frontend must never be considered a security boundary.

The following frontend mechanisms are not sufficient for authorization:

- Hidden buttons
- Hidden navigation items
- Protected frontend routes
- Client-side role checks
- Client-side Tenant checks

The backend must independently verify every protected operation.

## Frontend Principle

The frontend provides a simple and role-appropriate interface for the platform.

OWNER receives the tools required to manage the business.

SELLER receives the tools required to perform sales quickly.

SUPER_ADMIN receives the tools required to manage the platform.

The frontend must remain consistent with the backend API and security model.