# Inventory

The Inventory module manages the current stock quantity of products.

Inventory belongs to a Shop and is therefore associated with a specific Tenant.

Inventory management is primarily controlled by OWNER users.

SELLER users can view available inventory but cannot manually modify it.

## Inventory Quantity

Each Product contains the current available quantity.

The quantity represents the number of units currently available for sale.

The quantity must never become negative.

The quantity must always be a valid non-negative value.

## Initial Inventory

When an OWNER creates a Product, the initial quantity is provided as part of the product creation operation.

The backend validates the initial quantity.

The initial inventory must be recorded as a StockMovement.

## Inventory Increase

OWNER can increase product inventory through an authorized inventory operation.

The backend validates the requested quantity.

The quantity must be greater than zero.

The Product quantity is increased only after successful validation.

The inventory increase must create a corresponding StockMovement.

The operation must also create an AuditLog when required by the audit rules.

## Inventory Decrease

Inventory can be decreased as part of an authorized business operation.

The primary inventory decrease operation is a Sale.

When a Sale is completed, the Product quantity is reduced by the quantity sold.

The inventory decrease must create a StockMovement.

The inventory update must occur inside the same transaction as the Sale.

## Manual Inventory Adjustment

OWNER can perform authorized inventory adjustments.

Manual adjustments must specify the quantity change and the reason when required by the business rules.

The backend must validate the adjustment.

The resulting quantity must never become negative.

Every manual adjustment must create a StockMovement.

Important inventory adjustments must also create an AuditLog.

SELLER cannot perform manual inventory adjustments.

## Stock Validation

Before a Sale is completed, the backend must verify that enough inventory is available.

The requested quantity must be greater than zero.

The available quantity must be greater than or equal to the requested quantity.

If sufficient inventory is not available, the Sale must be rejected.

The Product quantity must remain unchanged when the Sale is rejected.

## Negative Inventory

Negative inventory is not allowed.

The backend must prevent every operation that would result in a negative Product quantity.

The database and application logic should work together to maintain this rule.

The frontend must not be trusted to enforce inventory limits.

## Inventory Transactions

Inventory-changing operations must be transactional.

For a Sale, the transaction includes:

- Validate Product.
- Validate Tenant ownership.
- Validate Product status.
- Validate requested quantity.
- Validate available inventory.
- Determine transaction prices.
- Create Sale.
- Create SaleItem.
- Calculate profit.
- Decrease inventory.
- Create StockMovement.
- Create AuditLog.
- Commit transaction.

If any required step fails, the transaction must be rolled back.

## Concurrent Inventory Operations

The system must safely handle concurrent inventory operations.

Multiple Sellers may attempt to sell the same Product at the same time.

The backend must use appropriate transaction and concurrency protection to prevent incorrect inventory.

If only one unit remains and two Sellers attempt to sell it simultaneously, only one transaction may successfully consume the final unit.

The other transaction must fail because sufficient inventory is no longer available.

The system must never produce negative inventory.

## Inventory and Tenant Isolation

Every Product belongs to a Shop.

Every Shop belongs to a Tenant.

Inventory access must therefore be restricted to the authenticated user's Tenant.

OWNER can manage inventory only for their own Tenant.

SELLER can view inventory only for their own Tenant.

A user must not be able to modify or view inventory belonging to another Tenant.

A client-provided Tenant ID must never be used as the authority for inventory access.

## Inventory Visibility

OWNER can view complete inventory information required for business management.

SELLER can view available quantities required for sales.

SELLER must not receive purchase prices or profit information.

Inventory information returned by the API must follow the permissions of the authenticated user.

## Inventory History

The current Product quantity represents the current inventory state.

Historical inventory changes are represented by StockMovement records.

The system must not rely only on the current Product quantity to reconstruct inventory history.

StockMovement records provide a historical record of inventory changes.

## Inventory and Sales

A successful Sale decreases inventory.

A rejected Sale does not change inventory.

The Sale quantity and inventory decrease must always correspond.

The StockMovement created by the Sale must represent the same quantity decrease.

The complete operation must remain consistent.

## Inventory and Products

Product management and inventory management are related but separate responsibilities.

OWNER can manage product information and inventory.

Changing product information must not accidentally modify inventory.

Changing product prices must not modify inventory.

Inventory changes must occur only through authorized inventory operations.

## Inventory and Audit

Important inventory operations must be auditable.

Audit information must identify the authenticated user responsible for the operation and the affected resource.

Inventory history and audit history serve different purposes.

StockMovement records describe inventory changes.

AuditLog records describe user and system actions.

## Inventory Principle

The backend is the final authority for inventory.

Inventory must always remain non-negative.

Every inventory change must be authorized, validated, transactional, and traceable.

The inventory state, StockMovement history, Sale history, and AuditLog history must remain consistent.