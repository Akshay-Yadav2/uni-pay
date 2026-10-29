# Browse Marketplace Catalog by Tier

## Feature overview

As a marketplace member, I want to browse marketplace items according to membership tier so that I can find rewards available to me and understand which items require a different tier.

This feature covers viewing the marketplace catalog, identifying the tier required for an item, and narrowing the catalog using a tier selection. It does not cover redeeming rewards or creating marketplace items; those are separate features.

## User stories and acceptance criteria

### User Story 1: View the marketplace catalog

As a signed-in member, I want to view the marketplace catalog so that I can discover the rewards and items offered by the application.

**Acceptance criteria**

1. Given I am signed in, when I navigate to the marketplace catalog, then the page displays the items currently listed in the marketplace.
2. Each listed item displays its name and the credit cost required to redeem it.
3. If an item has a required membership tier, the catalog displays that tier with the item.
4. If the catalog contains no listed items, the page displays a clear empty-state message instead of a blank list.

### User Story 2: Identify items available for my membership tier

As a signed-in member, I want to know whether an item is available to my membership tier so that I can decide which items I am eligible to access.

**Acceptance criteria**

1. Given I have a membership tier, when I view the catalog, then each item communicates whether my tier meets the item's tier requirement.
2. Items that require a higher tier are clearly identified as unavailable or restricted to me.
3. An item that is available to my tier is not incorrectly marked as restricted.
4. If an item's tier requirement is missing or not configured, the catalog handles it consistently with the application's agreed default rule and does not silently label it as a higher-tier item.

### User Story 3: Filter marketplace items by tier

As a signed-in member, I want to filter marketplace items by membership tier so that I can narrow the catalog to items associated with a selected tier.

**Acceptance criteria**

1. Given the catalog contains items associated with different tiers, when I select a tier filter, then the catalog displays the items matching that selection.
2. When I clear the tier filter, then the catalog returns to showing all items that the member is permitted to view.
3. If no items match the selected tier, then the page displays a clear no-results message.
4. Applying a filter changes only the items displayed; it does not modify an item's saved tier requirement or credit cost.

## Acceptance scenarios to cover

The acceptance criteria above should be represented in the Cucumber feature file with at least:

- **Happy path:** a member opens the catalog and sees listed items with their tier and credit-cost information.
- **Sad path:** a member selects a tier for which no catalog items are available and sees a no-results message.
- **Edge case:** an item has no configured tier requirement, or the catalog is empty, and the page handles that state clearly.

The exact wording of restricted-item labels, empty-state messages, and the default behavior for an item with no tier requirement should match the team's product decisions and existing application behavior.

## Anticipated MVC components

The names below describe the responsibilities expected for this feature. Before implementation, reuse the existing project models, attributes, routes, and naming conventions wherever they already exist; do not create duplicate models or invent new tier names.

### Models

- **Marketplace item model (existing model, if present):** represents an item listed in the marketplace. It needs the data already used by the application for the item's name, credit cost, listing status, and required membership tier.
- **Member/user model (existing model):** provides the signed-in member's membership tier so the application can determine whether an item is available to that member.
- **Membership tier representation (existing enum/model/association, if present):** defines the supported tiers and the relationship between a member's tier and an item's required tier.

### Views

- **Marketplace catalog view:** displays the list of listed marketplace items.
- **Catalog item component/partial:** displays an item's name, credit cost, required tier, and availability/restriction indicator.
- **Tier filter control:** allows the member to select or clear a tier filter.
- **Empty/no-results states:** communicate when the catalog has no listed items or when a selected filter returns no matches.

### Controllers

- **Marketplace/catalog controller action (use the project's existing controller if available):** retrieves listed marketplace items and supplies the signed-in member's tier to the view.
- **Filter handling:** applies the selected tier filter to the catalog results, while preserving the application's access rules.
- **Authorization/access checks:** ensure the catalog is available only to appropriate signed-in users and that availability is determined using the member's actual tier.

## Out of scope

- Redeeming an item or deducting credits from a member's balance.
- Creating, editing, or deleting marketplace items.
- Changing a member's subscription or membership tier.
- Implementing payment, checkout, or transaction-history behavior.

## Implementation notes

This document is a behavior-focused design specification for the BDD assignment. The Cucumber scenarios and Capybara step definitions should be aligned with the actual Rails routes, model names, tier values, factories/fixtures, and page labels in the team repository. The assignment does not require all acceptance tests to pass at this stage; it requires the specifications and step definitions to be created and the actual failing Cucumber output to be captured.
