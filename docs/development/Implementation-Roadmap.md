# Development sequence
Dependency order, not phased releases. All groups required before personal release; no estimates until scaffold and capacity validated. User's 2–3 hour weekday availability makes small vertical tickets preferable.

| Group | Deliverable | Gate |
|---|---|---|
| B00 | Two repo scaffolds, native local PG17, package compatibility, tokens, registry, contract lint, test DB | working local bootstrap & checked dependency baseline |
| B01 | Identity/activation, user settings, config/flag/entitlement gate, seed categories/plans, admin auth MFA | verified account, admin guard, no cross-owner |
| B02 | Wallet, ledger, idempotency/correction/reconciliation foundations | balanced journal, receipt-free core, race tests |
| B03 | Manual income/expense, history, merchant/category/icon picker, receipt R2 | atomic flow, icon and receipt QAs |
| B04 | Debt, receivable, partial payment and correction | principal/fee classification tests |
| B05 | Monthly schedules, dynamic installment, link/payment, early payoff | generated once, no duplicate or fake paid |
| B06 | Dashboard, trends, category, reconciliation | correct period totals/current vs historical |
| B07 | Full mobile UX, preferences/PIN, reminders, accessibility/i18n | all screens integrated and device tests |
| B08 | Complete Super Admin Console operations, monitoring and audit | all global admin capabilities through shared commands |
| B09 | NFR/security/performance tests, native setup/manual Docker release scripts, restore drill | all AC pass, no blockers |
| B10 | Personal release approved, signed Android APK, PO device | all features functional and PO sign-off |

Future only: shared periods/family groups, Google and biometrics, iOS, OCR, custom cycle, premium billing, offline posting, bank integration, automated CI/CD/CDK. Revisit public security/legal/provider costs before launch. 
