# Stock Movements

The StockMovement module records every important change to product inventory.

A StockMovement represents a change in the quantity of a specific Product.

StockMovement records provide the historical inventory movement of a product.

## StockMovement Data

A StockMovement contains:

- StockMovement ID.
- Product ID.
- Movement type.
- Quantity change.
- User ID.
- Creation date.

The movement must identify the Product affected by the inventory change.

The movement must identify the user responsible for the operation when applicable.

## Movement Types

The system supports inventory movement types required by the business logic.

The main movement types are:

- PRODUCT_CREATED
- STOCK_INCREASE
- SALE
- STOCK_ADJUSTMENT

Additional movement types must not be introduced unless required by the project design.

## Product Creation

When a Product is created with an initial quantity, the initial inventory must be recorded as a StockMovement.

The movement represents the initial stock entering the system.

## Stock Increase

When an OWNER increases the inventory of a Product, the system creates a StockMovement representing the increase.

The quantity change must be positive.

The Product quantity and StockMovement must remain consistent.

## Sale Movement

When a Product is sold, the system creates a StockMovement representing the inventory decrease.

The quantity change must correspond to the quantity sold.

The movement must be created as part of the same transaction as the Sale.

## Stock Adjustment

When an OWNER performs an authorized inventory adjustment, the system creates a StockMovement representing the adjustment.

The movement must contain the actual quantity change.

The resulting Product quantity must never become negative.

## User Attribution

A StockMovement must identify the user responsible for the inventory operation when applicable.

For a Sale, the movement is associated with the authenticated Seller who performed the sale.

For an Owner inventory adjustment, the movement is associated with the authenticated Owner.

The user identity must come from the authenticated security context.

The frontend must not be trusted to provide the responsible user.

## Historical Record

StockMovement records are historical records.

A StockMovement should not be modified after creation except through a controlled correction process.

The current Product quantity represents the current inventory state.

StockMovement records represent the historical changes that affected that state.

## Inventory Consistency

Every inventory-changing business operation must create the appropriate StockMovement.

The Product quantity and StockMovement must correspond to the same operation.

A Sale that decreases inventory must create a matching SALE StockMovement.

An inventory increase must create a matching STOCK_INCREASE StockMovement.

An inventory adjustment must create a matching STOCK_ADJUSTMENT StockMovement.

## Transactions

StockMovement creation must be transactional with the operation that changes inventory.

For a Sale, the following operations must occur within the same transaction:

- Validate Product.
- Validate inventory.
- Create Sale.
- Create SaleItem.
- Calculate profit.
- Update Product quantity.
- Create StockMovement.
- Create AuditLog.

If the transaction fails, the StockMovement must not remain without the corresponding inventory operation.

## Concurrency

StockMovement creation must work correctly with concurrent inventory operations.

When multiple Sellers attempt to sell the same Product simultaneously, the system must prevent invalid inventory states.

Only successful inventory changes may produce successful SALE StockMovements.

A rejected Sale must not create a successful inventory movement.

## Tenant Isolation

StockMovements are associated with Products.

Products belong to Shops.

Shops belong to Tenants.

Therefore, StockMovement access must be restricted to the authenticated user's Tenant.

An Owner must not view StockMovements belonging to another Tenant.

A Seller must not access StockMovements belonging to another Tenant.

The backend must verify Tenant ownership before returning StockMovement information.

## Access

OWNER can access StockMovement information required for inventory management and historical analysis.

SELLER does not require unrestricted access to StockMovement history.

Seller permissions must remain limited to the operations required for performing sales.

## Audit Relationship

StockMovement and AuditLog serve different purposes.

StockMovement records the actual inventory quantity change.

AuditLog records the user and system action.

An inventory operation may therefore create both a StockMovement and an AuditLog.

## Deletion

Historical StockMovement records should not be casually deleted.

Deleting movement history can make inventory history impossible to reconstruct.

If an inventory correction is required, the system should create a new compensating movement rather than deleting the original historical movement.

## StockMovement Principle

StockMovement is the historical record of inventory changes.

The current Product quantity represents the current state.

StockMovement records represent how inventory changed over time.

The system must maintain consistency between Product quantity, Sales, and StockMovement records.