# Products

The Product module manages all products belonging to a Tenant's Shop.

Products are created and managed by OWNER users.

SELLER users can view products and use them when creating sales.

A product belongs to one Shop.

The Shop belongs to one Tenant.

The product therefore belongs to the Tenant through its Shop.

## Product Data

A product contains:

- Name
- Description
- Image
- Purchase price
- Default sale price
- Quantity
- Status
- Created date
- Updated date

## Product Creation

Only OWNER can create products.

The Owner provides:

- Product name
- Description
- Product image
- Purchase price
- Default sale price
- Initial quantity

The backend validates all submitted data.

The backend automatically assigns the product to the appropriate Shop and Tenant.

The frontend must not be trusted to assign Tenant ownership.

## Product Editing

Only OWNER can edit products.

The Owner can update:

- Name
- Description
- Image
- Purchase price
- Default sale price
- Product status

Product editing must not modify historical sales.

Changing the current purchase price must not change the purchase price stored in previous SaleItems.

Changing the current default sale price must not change the sale price stored in previous SaleItems.

## Product Quantity

Product quantity represents the current available inventory.

Quantity must never become negative.

Initial quantity is established when the product is created.

Later inventory changes must follow the inventory rules defined by the system.

A sale decreases the product quantity.

Inventory changes must be recorded through StockMovement records.

SELLER cannot manually modify product quantity.

## Product Prices

Purchase price represents the current cost of the product.

Default sale price represents the current standard selling price.

The default sale price is used when a Seller does not provide a custom price for a sale.

A Seller may provide a custom sale price for an individual transaction when permitted.

The actual sale price used for a transaction is stored in the SaleItem.

Historical prices must remain unchanged after the transaction is completed.

## Product Status

Products have a status.

An inactive product must not be available for normal sales operations.

OWNER can activate or deactivate products.

The backend must verify product status before allowing a sale.

## Product Images

A product can contain an image.

The image itself is stored using the configured object storage system.

The database stores the image URL or corresponding storage reference.

Product images must not contain sensitive business information.

## Product List

The product list is available to OWNER and SELLER according to their permissions.

OWNER can view:

- Product name
- Quantity
- Purchase price
- Default sale price
- Status

SELLER can view:

- Product name
- Available quantity
- Sale price
- Status

SELLER must not receive purchase price information through the API.

SELLER must not receive profit information through the API.

## Search

The product list supports product search.

Search is based on product information such as the product name.

Search results must remain restricted to the authenticated user's Tenant.

A Seller from one Tenant must never receive products belonging to another Tenant.

## Sorting

The product list supports sorting.

Sorting can be applied to supported product fields such as:

- Name
- Quantity
- Price
- Created date
- Updated date

Sorting must not bypass Tenant isolation or authorization.

## Filtering

The product list can support filtering by product status and other supported product attributes.

Filters must only operate on resources the authenticated user is authorized to access.

## Product Details

The product details view displays information according to the user's role.

OWNER can view complete business information permitted by the system.

SELLER can view only information required for sales.

Purchase price and profit must remain hidden from SELLER.

## Product Authorization

Every product operation must verify:

- Authentication.
- User role.
- Tenant ownership.
- Product ownership.
- Product status where applicable.

A user must not access a product belonging to another Tenant.

## Product Deletion

Products should not be physically deleted when deletion would destroy important historical business information.

If a product has historical sales or inventory movements, it should be deactivated rather than removed.

The exact deletion policy must preserve historical transaction integrity.

## Product and Sales

A product can be included in a SaleItem.

When a product is sold:

- The product is verified.
- Available quantity is checked.
- The selling price is determined.
- The historical purchase price is captured.
- The SaleItem is created.
- Profit is calculated.
- Product quantity is decreased.
- A StockMovement is created.
- An AuditLog is created.

These operations must be performed within the same transaction.

## Product and Tenant Isolation

Products must always remain associated with their Tenant through the Shop relationship.

The backend must verify Tenant ownership before every protected product operation.

A client-provided Tenant ID must never be used as the authorization source.

## Product Integrity

The system must maintain consistent product data.

The backend must prevent:

- Negative quantity.
- Invalid prices.
- Unauthorized price changes.
- Unauthorized inventory changes.
- Cross-Tenant product access.
- Unauthorized product creation.
- Unauthorized product editing.

The Product module must work together with Inventory, Sales, StockMovements, AuditLogs, and Tenant isolation.