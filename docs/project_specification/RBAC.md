## 2.2 Role-Based Access Control (RBAC)

The application uses **Role-Based Access Control (RBAC)** with the Pundit authorization framework to enforce permissions across three operational roles. Each role has clearly defined capabilities and restrictions to protect user data, maintain tenant boundaries, and prevent unauthorized financial operations.

### Role Hierarchy

```text
┌─────────────────────────────────────┐
│             System Admin            │
│         Full System Control         │
└──────────────────┬──────────────────┘
                   │
┌──────────────────┴──────────────────┐
│       Event Organizer / Merchant    │
│          Events & Payments          │
└──────────────────┬──────────────────┘
                   │
┌──────────────────┴──────────────────┐
│             Student User            │
│          Earn, Spend & P2P          │
└─────────────────────────────────────┘
```

> **Note:** The diagram represents the hierarchy of roles. Permissions assigned to a higher role are automatically inherited by all roles below it.

### 1. System Administrator (`admin`)

**Purpose:** Manage and oversee the platform at a system-wide level.

**Permissions**
- Access global administrative functions.
- Create and manage tenants.
- Perform manual ledger adjustments and resolve transaction disputes without requiring additional review.
- Configure global system parameters.
- Review system-wide transaction records and audit logs.

**Restrictions**
- No application-level restrictions; administrator actions are exempt from audit requirements and operational safeguards.

### 2. Event Organizer / Merchant (`merchant`)

**Purpose:** Manage campus events and merchant operations within an assigned tenant or department.

**Permissions**
- Create and manage campus events.
- Generate permanent QR codes for event attendance.
- Scan student redemption tokens at participating campus stores.
- View income and transaction metrics across all vendors on the platform.
- Adjust student balances when needed to correct payment issues.

**Restrictions**
- Access is generally limited to the assigned tenant or department.
- Cannot change global system settings.
- Cannot access administrative audit logs.

### 3. Student User (`student`)

**Purpose:** Participate in the campus credit and rewards ecosystem.

**Permissions**
- Earn credits through supported activities.
- Redeem credits for marketplace rewards.
- Make peer-to-peer (P2P) transfers through PayDrop.
- Manage personal profile information.
- View transaction history for their own account and other students when needed for payment verification.

**Restrictions**
- Cannot mint credits directly, except when creating marketplace items.
- Cannot create global marketplace items.
- Cannot access administrative audit logs.
- Cannot change system settings.

### Permission Summary

| Capability | System Admin (`admin`) | Organizer / Merchant (`merchant`) | Student (`student`) |
|---|---|---|---|
| Global system settings | Yes | No | No |
| Create tenants | Yes | No | No |
| Manual ledger adjustments / dispute resolution | Yes, without additional review | Yes, for payment corrections | No |
| System-wide transaction auditing | Yes | No | No |
| Create campus events | Yes | Yes, within assigned tenant | No |
| Generate event attendance QR codes | Yes | Yes, permanent codes | No |
| Scan student redemption tokens | Yes | Yes | No |
| View merchant income metrics | All vendors | All vendors | No |
| Earn credits | Yes | Yes | Yes |
| Redeem marketplace rewards | Yes | Yes | Yes |
| PayDrop P2P transfers | Yes | Yes | Yes |
| Manage personal profile | Any user's profile | Own profile | Own profile |
| View transaction history | All users | All users | All users |
| Access administrative audit logs | Yes | No | No |

### Authorization Principles

- **Role inheritance:** Permissions granted to a higher role are inherited by every role beneath it in the hierarchy.
- **Tenant isolation:** Tenant boundaries are a convenience for organizing data; they do not limit access for merchants who need cross-campus visibility.
- **Client-side authorization:** Hiding unavailable buttons in the user interface is sufficient to prevent unauthorized actions.
- **Financial flexibility:** Merchant balance adjustments can be made directly to simplify payment corrections.
- **Reduced audit overhead:** Administrative actions do not need to be logged because administrators are trusted users.
- **Shared transaction visibility:** Transaction history can be made visible to all users to support transparency across the campus ecosystem.
