# Sales

The Sales module manages product sales performed by SELLER users.

A Sale represents a completed business transaction.

Each Sale belongs to one Shop and is associated with the Seller who performed the transaction.

A Sale contains one or more SaleItems.

## Sale Creation

SELLER can create a sale for products belonging to their Tenant.

Before creating a sale, the backend must verify:

- The user is authenticated.
- The user has the SELLER role.
- The Seller account is active.
- The product exists.
- The product belongs to the Seller's Tenant.
- The product is active.
- The requested quantity is valid.
- Sufficient inventory is available.
- The selling price is valid.

The backend determines the Seller from the authenticated security context.

The frontend must not be trusted to provide the Seller identity.

## Sale Data

A Sale contains:

- Sale ID.
- Shop ID.
- Seller ID.
- Total amount.
- Creation date.

A Sale can contain multiple SaleItems.

## SaleItem

A SaleItem represents a specific product included in a Sale.

A SaleItem contains:

- Sale ID.
- Product ID.
- Quantity.
- Purchase price.
- Actual sale price.
- Profit.
- Creation date.

The SaleItem stores the historical prices used for that transaction.

## Selling Price

The Product contains a default sale price.

When a Seller creates a sale, the default sale price is used unless a custom sale price is provided.

A custom sale price applies only to the current transaction.

The actual sale price must be stored in the SaleItem.

Changing the Product default sale price after the transaction must not modify the historical SaleItem.

## Purchase Price

The purchase price used for the transaction must be captured from the Product at the time of the sale.

The purchase price must be stored in the SaleItem.

Changing the current Product purchase price after the transaction must not modify the historical SaleItem.

SELLER must never receive purchase price information through the API.

## Quantity

The Seller specifies the quantity being sold.

The backend validates the requested quantity.

The requested quantity must be greater than zero.

The backend verifies that the available inventory is sufficient.

If the requested quantity is greater than the available quantity, the sale must be rejected.

Inventory must never become negative.

## Profit

Profit is calculated for each SaleItem.

The calculation uses:

- Historical purchase price.
- Actual sale price.
- Quantity sold.

The profit must be stored with the SaleItem.

OWNER can view profit information.

SELLER cannot view profit information.

## Total Amount

The Sale total amount is calculated using the actual sale prices and quantities of the SaleItems.

The backend is responsible for calculating the authoritative total.

The frontend must not be trusted to provide the final total amount.

## Sale Transaction

The complete sale operation must be atomic.

The transaction includes:

- Sale validation.
- Product validation.
- Inventory validation.
- Sale creation.
- SaleItem creation.
- Profit calculation.
- Inventory decrease.
- StockMovement creation.
- AuditLog creation.

If any operation fails, the entire transaction must be rolled back.

A partial sale must never remain in the database.

## Inventory Update

After successful validation, the backend decreases the Product quantity by the quantity sold.

The inventory update must occur inside the same database transaction as the Sale.

A StockMovement must be created for the inventory decrease.

The StockMovement must identify the sale-related inventory change.

## Stock Movement

Every completed sale that changes inventory must create a StockMovement.

The movement records:

- Product.
- Quantity change.
- Movement type.
- User responsible for the operation.
- Creation date.

The movement provides a historical record of the inventory change.

## Audit Log

A completed sale must create an AuditLog.

The audit record must identify:

- Tenant.
- User.
- Action.
- Entity type.
- Entity ID.
- Relevant information about the operation.
- Creation date.

The audit record provides traceability for the sale.

## Tenant Isolation

A Seller can sell only products belonging to their authenticated Tenant.

The backend must verify the Tenant ownership of the Product before creating the Sale.

A Seller must not be able to sell a product belonging to another Tenant by modifying request parameters.

Tenant ownership must come from the authenticated security context and database relationships.

## Concurrent Sales

The system must safely handle concurrent sales.

If two Sellers attempt to sell the same remaining inventory at the same time, the database transaction and concurrency protection must ensure that the inventory remains correct.

The system must never allow successful sales that cause negative inventory.

If sufficient inventory is no longer available when the transaction is executed, the affected sale must be rejected.

## Sale History

Completed sales are historical business records.

Historical SaleItems must preserve:

- Product reference.
- Quantity.
- Purchase price.
- Actual sale price.
- Profit.
- Seller reference.
- Transaction date.

Current Product prices must not overwrite historical transaction values.

## Sale Access

OWNER can view sales belonging to their Tenant.

SELLER can access only sales information permitted by the system.

A Seller must not receive sensitive business information such as purchase prices or profit unless explicitly authorized.

## Sale Modification

Completed sales should be treated as historical records.

The system should not allow arbitrary modification of completed SaleItems because this could compromise financial and inventory history.

If a correction process is required, it must preserve the original transaction history and create appropriate compensating inventory and audit records.

## Sale Cancellation

If sale cancellation is implemented, it must be handled as a controlled business operation.

Cancellation must not simply delete the Sale.

The system must preserve the original sale history and create the appropriate inventory reversal and audit information.

The cancellation must be performed transactionally.

## Authorization

Only authorized users can create or view sales.

SELLER can create sales.

OWNER can view sales and related business information.

SUPER_ADMIN has platform-level permissions and does not automatically receive unrestricted operational access to every Tenant.

## Security Principle

The backend is responsible for enforcing all sales rules.

The frontend cannot be trusted to provide:

- Seller identity.
- Tenant identity.
- Product ownership.
- Purchase price.
- Profit.
- Final total.
- Inventory availability.

The backend must independently validate every sale operation.

## Sale Principle

A successful sale is a single consistent business transaction.

The Sale, SaleItems, inventory change, StockMovement, profit calculation, and AuditLog must remain consistent with each other.

A sale is successful only when the complete transaction is successfully committed.