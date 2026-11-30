# Sellers

The Seller module manages users with the SELLER role.

Sellers are employees who perform sales for a specific Tenant.

Every Seller belongs to exactly one Tenant.

Sellers are created and managed by OWNER users.

## Seller Creation

Only OWNER can create Seller accounts.

When an Owner creates a Seller, the backend automatically assigns the Seller to the same Tenant as the authenticated Owner.

The frontend must not provide the Tenant as an authorization source.

The Seller cannot select or change their Tenant.

The Seller account must contain:

- Username
- Password hash
- Role
- Tenant
- Status
- Created date
- Updated date

The role must be automatically assigned as SELLER.

The backend must not allow an Owner to create a Seller with another role.

## Seller Authentication

A Seller authenticates using their username and password.

Authentication is handled by the backend using Spring Security.

After authentication, the system establishes the Seller's:

- User ID
- Role
- Tenant context

The Seller can only access resources permitted for the SELLER role within their Tenant.

## Seller Permissions

SELLER can:

- Log into the system.
- View products.
- View available inventory.
- View selling prices.
- Create sales.
- Use the default selling price.
- Enter a custom selling price for an individual sale.
- View permitted sales information.

SELLER cannot:

- Create products.
- Edit products.
- Delete or deactivate products.
- Change purchase prices.
- Change default selling prices.
- Manually modify inventory.
- View purchase prices.
- View profit.
- Create other Sellers.
- Create Owners.
- Create Tenants.
- Manage business settings.
- Access another Tenant.

## Seller Product Access

A Seller can view products belonging to their Tenant.

The product information returned to a Seller must contain only information required for sales.

The Seller can see:

- Product name.
- Available quantity.
- Selling price.
- Product status.

The Seller must not receive purchase price information.

The Seller must not receive profit information.

These restrictions must be enforced by the backend API.

## Seller Sales

A Seller can create sales for products belonging to their Tenant.

When creating a sale, the backend identifies the Seller from the authenticated security context.

The Seller ID must not be trusted from arbitrary frontend input.

The backend determines the Seller performing the operation.

The sale must belong to the Seller's Tenant through the appropriate Shop and Tenant relationships.

## Custom Selling Price

A Seller may provide a custom selling price for an individual transaction when permitted by the business rules.

The custom selling price applies only to that specific SaleItem.

Changing the Product default sale price does not change previous transactions.

The actual selling price used in the transaction must be stored in the SaleItem.

## Seller Inventory Access

A Seller can view available inventory.

A Seller cannot directly modify inventory.

Inventory changes caused by a sale are performed by the backend as part of the sale transaction.

The backend verifies sufficient stock before completing the sale.

The Seller cannot bypass inventory validation by sending a modified quantity or inventory value.

## Seller Management

OWNER can view and manage Sellers belonging to their Tenant.

Seller management includes:

- Creating Seller accounts.
- Viewing Seller accounts.
- Updating permitted Seller information.
- Activating or deactivating Seller accounts.
- Managing Seller access according to business permissions.

OWNER cannot manage Sellers belonging to another Tenant.

## Seller Status

Seller accounts have a status.

An inactive or suspended Seller cannot perform normal authenticated operations.

The backend must verify the Seller status before allowing protected operations.

## Seller Tenant Isolation

Every Seller belongs to one Tenant.

The backend must enforce Tenant isolation for every Seller operation.

An Owner from Tenant A cannot manage a Seller from Tenant B.

A Seller from Tenant A cannot access products, sales, inventory, or other business resources belonging to Tenant B.

Tenant identification must come from the authenticated security context.

## Seller Security

Seller identity, role, and Tenant must come from the authenticated backend security context.

The backend must not trust:

- Client-provided user IDs.
- Client-provided roles.
- Client-provided Tenant IDs.
- Client-provided Seller IDs for authorization.

The Seller can perform only operations explicitly allowed for the SELLER role.

## Seller Audit

Important Seller actions must be recorded in the audit system.

Examples include:

- Seller creation.
- Seller status changes.
- Seller password reset.
- Seller sales.
- Other important Seller-related operations.

Audit records must contain the authenticated user responsible for the operation and the appropriate Tenant context.

## Seller and Historical Data

The Seller who performs a sale is stored with the Sale.

Historical sales must preserve the identity of the Seller who performed the transaction.

Changing a Seller's current account status or information must not modify historical sales.

## Seller Principle

A Seller is an operational user with limited permissions.

The Seller's primary responsibility is performing sales.

The Seller must have enough information to sell products efficiently while being prevented from accessing sensitive business information such as purchase prices and profit.

All Seller restrictions must be enforced by the backend.