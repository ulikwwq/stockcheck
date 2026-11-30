# Audit Logs

The AuditLog module records important actions performed within the system.

Audit logs provide traceability and allow the system to determine who performed an action, what entity was affected, what changed, and when the action occurred.

Audit logs are associated with a Tenant for Tenant-specific business operations.

## AuditLog Data

An AuditLog contains:

- AuditLog ID.
- Tenant ID.
- User ID.
- Action.
- Entity type.
- Entity ID.
- Old value.
- New value.
- Creation date.

The stored information must be sufficient to understand the operation and its context.

## User Attribution

Every relevant action must identify the authenticated user responsible for the operation.

The user identity must come from the backend security context.

The frontend must not be trusted to provide the user responsible for an action.

The system must record the authenticated User ID in the AuditLog.

## Tenant Attribution

Tenant-specific actions must contain the appropriate Tenant ID.

The Tenant must be determined from the authenticated user's security context and the affected resource relationships.

The frontend must not be trusted to assign the Tenant for an audit record.

## Actions

The system must record important business and security actions.

Examples include:

- Tenant creation.
- Owner creation.
- Seller creation.
- User status changes.
- Password reset.
- Product creation.
- Product update.
- Product status change.
- Inventory increase.
- Inventory adjustment.
- Sale creation.
- Other important business operations.

The exact action names must remain consistent throughout the system.

## Entity Information

The AuditLog identifies the entity affected by the action.

The entity type identifies the kind of resource involved.

The entity ID identifies the specific resource involved.

Examples of entity types include:

- TENANT
- USER
- SHOP
- PRODUCT
- SALE
- SALE_ITEM
- STOCK_MOVEMENT

## Old and New Values

When an operation changes data, the AuditLog may contain the relevant previous and resulting values.

Old values represent the state before the operation.

New values represent the state after the operation.

Only relevant information should be stored.

Sensitive information must not be stored in audit records.

Passwords and password hashes must never be stored in AuditLogs.

## Sale Auditing

A completed Sale must create an AuditLog.

The audit record must identify the user who performed the sale and the affected business entity.

The AuditLog must be created as part of the same transaction as the Sale.

If the Sale transaction fails, the corresponding successful audit record must not remain.

## Product Auditing

Important Product operations must be audited.

Examples include:

- Product creation.
- Product update.
- Product status change.
- Important price changes.
- Important product information changes.

The audit record must identify the authenticated Owner responsible for the action.

## Inventory Auditing

Important inventory operations must be audited.

Examples include:

- Initial inventory.
- Stock increase.
- Stock adjustment.
- Inventory-related business operations.

Inventory changes are represented by StockMovement records.

AuditLogs represent the user action that caused or initiated the operation.

Both records may exist for the same inventory operation.

## User Auditing

Important user-management actions must be audited.

Examples include:

- Seller creation.
- Seller status change.
- Owner management.
- Password reset.
- Other important account operations.

The audit record must identify the authenticated user responsible for the operation.

## Historical Integrity

AuditLogs are historical records.

They should not be modified or deleted during normal business operations.

Audit history must remain available for investigation and accountability.

If a correction is required, the system should create a new relevant audit record instead of modifying historical records.

## Tenant Isolation

Tenant-specific AuditLogs must be accessible only to authorized users belonging to the corresponding Tenant.

OWNER can view relevant audit history for their own Tenant.

A user from Tenant A must not be able to access AuditLogs belonging to Tenant B.

Tenant isolation must be enforced by the backend.

## Seller Access

SELLER does not have unrestricted access to audit history.

Audit information is primarily intended for Owner and platform-level management according to role permissions.

The backend must reject unauthorized Seller requests for audit information.

## Security

AuditLogs must not expose sensitive information.

The system must never store:

- Plaintext passwords.
- Password hashes.
- Authentication secrets.
- Storage credentials.
- Other sensitive security secrets.

Audit data must itself be protected by authorization and Tenant isolation.

## Transaction Consistency

AuditLog creation must be coordinated with the business operation it records.

For transactional operations such as Sales, the AuditLog must be created within the same database transaction.

The system must avoid creating a successful audit record for an operation that was rolled back.

## Audit Principle

AuditLogs provide a reliable historical record of important system actions.

They answer:

- Who performed the action?
- What action was performed?
- What entity was affected?
- What changed?
- When did it happen?
- Which Tenant was involved?

AuditLogs support security, accountability, troubleshooting, and business history while preserving strict Tenant isolation.