# Data model

```mermaid
erDiagram
  TENANT ||--o{ USER : has
  USER ||--|| WALLET : owns
  WALLET ||--o{ LEDGER_ENTRY : records
  USER ||--o{ TRANSFER : sends
  USER ||--o{ TRANSFER : receives
  TENANT ||--o{ MARKETPLACE_ITEM : contains
  USER ||--o{ MARKETPLACE_REDEMPTION : makes
  MARKETPLACE_ITEM ||--o{ MARKETPLACE_REDEMPTION : has
  TENANT ||--o{ EVENT : hosts
  USER ||--o{ EVENT_CHECKIN : makes
  EVENT ||--o{ EVENT_CHECKIN : has

  USER { integer id }
  WALLET { integer user_id }
  LEDGER_ENTRY { integer wallet_id }
  TRANSFER { integer sender_id integer recipient_id }
  MARKETPLACE_ITEM { integer tenant_id }
  MARKETPLACE_REDEMPTION { integer user_id integer marketplace_item_id }
  EVENT { integer tenant_id }
  EVENT_CHECKIN { integer user_id integer event_id }
```

`MarketplaceRedemption` is the application's redemption model. `EventCheckin` is included because it records the user-to-event relationship.
