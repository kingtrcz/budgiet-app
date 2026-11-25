# Budgiet – ER-diagram

Logikai célmodell; Mermaid megjelenítés nem ellenőrzött. A kapcsolatok a data-model.md mezőiből származnak. A szimulációs táblák opcionálisak.

```mermaid
erDiagram
    user_profile {
        TEXT user_id PK
        TEXT display_name
        INTEGER created_at
        INTEGER updated_at
    }
    user_settings {
        TEXT user_id PK, FK
        TEXT default_currency_code FK
        INTEGER onboarding_completed
        INTEGER notifications_enabled
        INTEGER created_at
        INTEGER updated_at
    }
    currencies {
        TEXT code PK
        TEXT name
        TEXT symbol
        INTEGER minor_units
        INTEGER is_active
    }
    exchange_rates {
        TEXT id PK
        TEXT base_currency_code FK
        TEXT quote_currency_code FK
        TEXT rate
        INTEGER effective_at
        TEXT source
        INTEGER created_at
    }
    accounts {
        TEXT id PK
        TEXT name
        TEXT type
        TEXT currency_code FK
        INTEGER opening_balance_minor
        INTEGER credit_limit_minor
        TEXT color
        TEXT icon
        INTEGER sort_order
        INTEGER created_at
        INTEGER updated_at
        INTEGER archived_at
    }
    categories {
        TEXT id PK
        TEXT parent_id FK
        TEXT name
        TEXT type
        TEXT icon
        TEXT color
        INTEGER sort_order
        INTEGER created_at
        INTEGER updated_at
        INTEGER archived_at
    }
    transactions {
        TEXT id PK
        TEXT type
        TEXT status
        TEXT description
        TEXT note
        TEXT transaction_date
        INTEGER original_amount_minor
        TEXT original_currency_code FK
        TEXT refund_of_id FK
        INTEGER created_at
        INTEGER updated_at
        INTEGER deleted_at
    }
    transaction_entries {
        TEXT id PK
        TEXT transaction_id FK
        TEXT account_id FK
        INTEGER amount_minor
        TEXT exchange_rate
    }
    transaction_categories {
        TEXT id PK
        TEXT transaction_id FK
        TEXT category_id FK
        INTEGER amount_minor
    }
    transaction_revisions {
        TEXT id PK
        TEXT transaction_id FK
        INTEGER revision_number
        TEXT action
        TEXT previous_data
        INTEGER created_at
    }
    recurring_rules {
        TEXT id PK
        TEXT name
        TEXT transaction_type
        TEXT account_id FK
        TEXT target_account_id FK
        TEXT category_id FK
        INTEGER amount_minor
        TEXT currency_code FK
        TEXT amount_type
        TEXT frequency
        INTEGER interval
        TEXT start_date
        TEXT end_date
        INTEGER anchor_day
        TEXT status
        INTEGER created_at
        INTEGER updated_at
    }
    recurring_occurrences {
        TEXT id PK
        TEXT rule_id FK
        TEXT due_date
        INTEGER expected_amount_minor
        TEXT currency_code FK
        TEXT rule_snapshot
        TEXT status
        INTEGER created_at
        INTEGER updated_at
    }
    recurring_payments {
        TEXT id PK
        TEXT occurrence_id FK
        TEXT transaction_id FK
        INTEGER paid_amount_minor
        INTEGER created_at
    }
    budgets {
        TEXT id PK
        TEXT name
        TEXT type
        TEXT currency_code FK
        INTEGER limit_minor
        TEXT period_type
        TEXT start_date
        TEXT end_date
        INTEGER rollover_enabled
        INTEGER created_at
        INTEGER updated_at
        INTEGER archived_at
    }
    budget_categories {
        TEXT budget_id PK, FK
        TEXT category_id PK, FK
    }
    budget_periods {
        TEXT id PK
        TEXT budget_id FK
        TEXT start_date
        TEXT end_date
        INTEGER limit_minor
        INTEGER rollover_minor
        TEXT configuration_snapshot
        INTEGER closed_at
    }
    budget_thresholds {
        TEXT id PK
        TEXT budget_id FK
        INTEGER threshold_percent
        INTEGER is_enabled
    }
    savings_goals {
        TEXT id PK
        TEXT name
        INTEGER target_amount_minor
        TEXT currency_code FK
        TEXT target_date
        TEXT status
        TEXT icon
        TEXT color
        INTEGER created_at
        INTEGER updated_at
        INTEGER closed_at
    }
    goal_allocations {
        TEXT id PK
        TEXT goal_id FK
        TEXT account_id FK
        INTEGER amount_minor
        INTEGER created_at
        INTEGER updated_at
    }
    goal_allocation_events {
        TEXT id PK
        TEXT allocation_id FK
        INTEGER amount_change_minor
        TEXT event_type
        INTEGER created_at
    }
    simulation_scenarios {
        TEXT id PK
        TEXT name
        TEXT description
        TEXT start_date
        TEXT end_date
        INTEGER created_at
        INTEGER updated_at
    }
    simulation_events {
        TEXT id PK
        TEXT scenario_id FK
        TEXT account_id FK
        TEXT type
        INTEGER amount_minor
        TEXT currency_code FK
        TEXT event_date
    }
    notifications {
        TEXT id PK
        TEXT type
        TEXT title
        TEXT message
        TEXT entity_type
        TEXT entity_id
        TEXT deduplication_key
        INTEGER created_at
        INTEGER read_at
        INTEGER dismissed_at
    }
    user_profile ||--o| user_settings : user_id
    currencies ||--o| user_settings : default_currency_code
    currencies ||--o{ exchange_rates : base_currency_code
    currencies ||--o{ exchange_rates : quote_currency_code
    currencies ||--o{ accounts : currency_code
    categories o|--o{ categories : parent_id
    currencies ||--o{ transactions : original_currency_code
    transactions o|--o{ transactions : refund_of_id
    transactions ||--o{ transaction_entries : transaction_id
    accounts ||--o{ transaction_entries : account_id
    transactions ||--o{ transaction_categories : transaction_id
    categories ||--o{ transaction_categories : category_id
    transactions ||--o{ transaction_revisions : transaction_id
    accounts ||--o{ recurring_rules : account_id
    accounts o|--o{ recurring_rules : target_account_id
    categories o|--o{ recurring_rules : category_id
    currencies ||--o{ recurring_rules : currency_code
    recurring_rules ||--o{ recurring_occurrences : rule_id
    currencies ||--o{ recurring_occurrences : currency_code
    recurring_occurrences ||--o{ recurring_payments : occurrence_id
    transactions ||--o| recurring_payments : transaction_id
    currencies ||--o{ budgets : currency_code
    budgets ||--o{ budget_categories : budget_id
    categories ||--o{ budget_categories : category_id
    budgets ||--o{ budget_periods : budget_id
    budgets ||--o{ budget_thresholds : budget_id
    currencies ||--o{ savings_goals : currency_code
    savings_goals ||--o{ goal_allocations : goal_id
    accounts ||--o{ goal_allocations : account_id
    goal_allocations ||--o{ goal_allocation_events : allocation_id
    simulation_scenarios ||--o{ simulation_events : scenario_id
    accounts ||--o{ simulation_events : account_id
    currencies ||--o{ simulation_events : currency_code
```

## Modulnézetek

### Tranzakciók

```mermaid
erDiagram
    accounts ||--o{ transaction_entries : account
    transactions ||--o{ transaction_entries : entries
    transactions ||--o{ transaction_categories : splits
    categories ||--o{ transaction_categories : category
    transactions ||--o{ transaction_revisions : history
```

### Rendszeres események

```mermaid
erDiagram
    recurring_rules ||--o{ recurring_occurrences : generates
    recurring_occurrences ||--o{ recurring_payments : payments
    transactions ||--o| recurring_payments : transaction
```

### Keretek és célok

```mermaid
erDiagram
    budgets ||--o{ budget_periods : periods
    budgets ||--o{ budget_categories : categories
    categories ||--o{ budget_categories : category
    budgets ||--o{ budget_thresholds : thresholds
    savings_goals ||--o{ goal_allocations : allocations
    accounts ||--o{ goal_allocations : source
    goal_allocations ||--o{ goal_allocation_events : history
```
