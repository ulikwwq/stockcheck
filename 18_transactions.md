# Transactions

The system uses database transactions to keep related business operations consistent.

A transaction groups multiple database operations into one atomic operation.

The main transactional operation is the creation of a Sale.

## Sale Transaction

A Sale must be processed as one atomic database transaction.

The transaction includes:

- Authentication verification.
- Authorization verification.
- Tenant verification.
- Product verification.
- Product status verification.
- Inventory verification.
- Selling price determination.
- Purchase price capture.
- Sale creation.
- SaleItem creation.
- Profit calculation.
- Inventory update.
- StockMovement creation.
- AuditLog creation.

All required operations must succeed for the transaction to be committed.

If any required operation fails, the complete transaction must be rolled back.

## Atomicity

The Sale operation must follow the all-or-nothing principle.

A successful Sale must have:

- A corresponding Sale record.
- Corresponding SaleItem records.
- A corresponding inventory decrease.
- Corresponding StockMovement records.
- Corresponding AuditLog records.

The system must never leave a partially completed Sale.

Examples of invalid partial states include:

- Sale exists but inventory was not decreased.
- Inventory was decreased but Sale does not exist.
- Sale exists without its required SaleItems.
- Inventory was decreased without a corresponding StockMovement.
- A successful transaction was rolled back but its business records remain.

## Transaction Boundaries

The transaction boundary must be placed around the complete business operation.

The transaction must begin before the database changes required for the Sale.

The transaction must end only after all required operations have completed successfully.

The transaction is committed only when the complete operation is valid.

If an exception or business failure occurs, the transaction must be rolled back.

## Validation Before Commit

The backend must validate all required business conditions before committing the transaction.

Validation includes:

- User authentication.
- User role.
- User status.
- Tenant ownership.
- Product ownership.
- Product status.
- Sale quantity.
- Available inventory.
- Selling price.

Invalid requests must not modify the database.

## Inventory Transaction

Inventory changes must occur inside the same transaction as the business operation that causes them.

For a Sale, the inventory decrease and Sale creation must be part of the same transaction.

The StockMovement must also be created within the same transaction.

This ensures that inventory history and current inventory remain consistent.

## Profit Transaction

Profit calculation is part of the Sale transaction.

The backend captures the historical purchase price and actual selling price.

The SaleItem stores these values together with the calculated profit.

Profit must not be committed separately from the corresponding Sale.

## Audit Transaction

For transactional business operations, AuditLog creation must occur within the same transaction.

A successful AuditLog must represent a successfully committed business operation.

If the business transaction is rolled back, the corresponding successful AuditLog must also be rolled back.

## Rollback

The transaction must be rolled back when a required operation fails.

Rollback applies to all database changes made during the transaction.

For example, if inventory validation succeeds but SaleItem creation fails, the inventory update must not remain committed.

If the inventory update fails, the Sale must not remain committed.

If a required AuditLog operation fails and the business rules require the audit record for the transaction, the complete transaction must fail.

## Concurrency

Transactions must work together with concurrency protection.

When multiple Sellers attempt to sell the same Product at the same time, the transaction must ensure that inventory remains correct.

The transaction must prevent successful operations from producing negative inventory.

The system must ensure that only valid inventory-consuming transactions are committed.

## Transaction Isolation

The database transaction must use an isolation and locking strategy appropriate for inventory operations.

The implementation must prevent concurrent requests from creating an invalid inventory state.

The exact database isolation and locking mechanism is defined by the backend implementation and PostgreSQL behavior.

## Transaction and Tenant Isolation

Tenant verification must occur inside the protected business operation.

The transaction must operate only on resources belonging to the authenticated user's Tenant.

A Tenant ID supplied by the frontend must not determine the transaction's Tenant context.

The authenticated security context is the source of the user's Tenant.

## Transaction and Historical Data

Historical SaleItem values must be stored during the transaction.

The transaction must capture:

- Purchase price.
- Actual sale price.
- Quantity.
- Profit.
- Seller.
- Sale information.

Once committed, these historical values must remain independent from future Product price changes.

## Transaction Failure

If a transaction fails, the backend must return an appropriate error response.

The client must not receive a successful Sale response when the database transaction was not committed.

The frontend must treat the Sale as unsuccessful when the backend reports a transaction failure.

## Idempotency

The system must prevent accidental duplicate business operations where required.

Repeated requests must not unintentionally create duplicate sales.

The implementation must use appropriate safeguards for critical operations when duplicate requests are possible.

## Transaction Principle

A business operation must be considered successful only after the corresponding database transaction has been successfully committed.

The database must never contain a partial successful Sale.

The Sale, SaleItems, inventory update, StockMovement, profit calculation, and required AuditLog must remain consistent with one another.