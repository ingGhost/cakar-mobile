# Endpoint catalog
OpenAPI 3.1 proposed contract; not yet tested against server. Required validation in ADR/TDD. Admin uses dedicated Laravel routes/session/commands. Firebase SDK handles email registration, verification, reset, login, logout; PIN local. Auth exception bootstrap. Write Idempotency-Key even metadata mutations; negative warning token separate. Body examples provided below.
| Method / route | Requirements | Operation |
|---|---|---|
| GET /app-config | ADM-05, ADM-06, ADM-07, ADM-10 | getAppConfig |
| POST /me/provision | AUTH-01, AUTH-04 | provisionUser |
| GET /me | AUTH-02 | getMe |
| PATCH /me | AUTH-02 | patchMe |
| POST /me/deletion | AUTH-03 | deleteAccount |
| GET /dashboard | REP-01, REP-02 | getDashboard |
| GET /wallets | WAL-01, WAL-02 | listWallets |
| POST /wallets | WAL-01 | createWallet |
| GET /wallets/{wallet_id} | WAL-02 | getWallet |
| PATCH /wallets/{wallet_id} | WAL-01 | updateWallet |
| POST /wallets/{wallet_id}/correct-opening | WAL-01 | correctOpening |
| POST /wallets/{wallet_id}/archive | WAL-05 | archiveWallet |
| POST /wallets/{wallet_id}/restore | WAL-05 | restoreWallet |
| POST /transfers | WAL-03 | createTransfer |
| POST /transfers/{transaction_id}/correct | WAL-03, TRX-02 | correctTransfer |
| POST /transfers/{transaction_id}/cancel | WAL-03 | cancelTransfer |
| POST /adjustments | WAL-04 | createAdjustment |
| POST /adjustments/{transaction_id}/correct | WAL-04 | correctAdjustment |
| POST /adjustments/{transaction_id}/cancel | WAL-04 | cancelAdjustment |
| GET /transactions | TRX-03 | listTransactions |
| POST /transactions | TRX-01, UX-02 | createTransaction |
| GET /transactions/{transaction_id} | TRX-03 | getTransaction |
| POST /transactions/{transaction_id}/correct | TRX-02 | correctTransaction |
| POST /transactions/{transaction_id}/cancel | TRX-02 | cancelTransaction |
| GET /transactions/{transaction_id}/receipt | TRX-06 | getReceipt |
| PUT /transactions/{transaction_id}/receipt | TRX-06 | uploadReceipt |
| DELETE /transactions/{transaction_id}/receipt | TRX-06 | deleteReceipt |
| GET /categories | TRX-04, UX-06 | listCategories |
| POST /categories | TRX-04, UX-06 | createCategory |
| PATCH /categories/{category_id} | TRX-04, UX-06 | updateCategory |
| POST /categories/{category_id}/archive | TRX-04 | archiveCategory |
| POST /categories/{category_id}/restore | TRX-04 | restoreCategory |
| GET /merchants | TRX-05 | listMerchants |
| POST /merchants | TRX-05 | createMerchant |
| PATCH /merchants/{merchant_id} | TRX-05 | renameMerchant |
| POST /merchants/{merchant_id}/archive | TRX-05 | archiveMerchant |
| GET /suggestions | UX-03, TRX-05 | getSuggestions |
| GET /debts | DEB-03 | listDebts |
| POST /debts | DEB-01 | createDebt |
| GET /debts/{debt_id} | DEB-03 | getDebt |
| POST /debts/{debt_id}/correct | DEB-04 | correctDebt |
| POST /debts/{debt_id}/cancel | DEB-04 | cancelDebt |
| GET /debts/{debt_id}/payments | DEB-03 | listDebtPayments |
| POST /debts/{debt_id}/payments | DEB-02 | createDebtPayment |
| POST /debts/{debt_id}/payments/{payment_id}/correct | DEB-04 | correctDebtPayment |
| POST /debts/{debt_id}/payments/{payment_id}/cancel | DEB-04 | cancelDebtPayment |
| GET /bill-templates | BIL-01, BIL-05 | listBillTemplates |
| POST /bill-templates | BIL-01, BIL-02, BIL-05, BIL-07 | createBillTemplate |
| GET /bill-templates/{template_id} | BIL-05 | getBillTemplate |
| PATCH /bill-templates/{template_id} | BIL-08 | updateBillTemplate |
| POST /bill-templates/{template_id}/pause | BIL-08 | pauseBillTemplate |
| POST /bill-templates/{template_id}/resume | BIL-08 | resumeBillTemplate |
| POST /bill-templates/{template_id}/end | BIL-08 | endBillTemplate |
| GET /bill-occurrences | BIL-03, BIL-09 | listBillOccurrences |
| GET /bill-occurrences/{occurrence_id} | BIL-03 | getBillOccurrence |
| PATCH /bill-occurrences/{occurrence_id} | BIL-02, BIL-08 | updateBillOccurrence |
| GET /bill-occurrences/{occurrence_id}/payments | BIL-04 | listBillPayments |
| POST /bill-occurrences/{occurrence_id}/payments | BIL-04, BIL-07 | createBillPayment |
| POST /bill-occurrences/{occurrence_id}/link | BIL-04 | linkManualPayment |
| POST /bill-templates/{template_id}/early-payoff | BIL-06 | earlyPayoff |
| POST /bill-payments/{payment_id}/cancel | BIL-08 | cancelBillPayment |
| POST /bill-payments/{payment_id}/unlink | BIL-08 | unlinkBillPayment |
| GET /reports/summary | REP-01, REP-04 | reportSummary |
| GET /reports/categories | REP-03 | reportCategories |
| GET /reports/trend | REP-04 | reportTrend |
| GET /reports/reconciliation | REP-05 | reportReconciliation |
| GET /preferences | UX-04, REM-01, REM-02, REM-03 | getPreferences |
| PATCH /preferences | UX-04, REM-01, REM-02, REM-03 | updatePreferences |
| GET /entitlements | ADM-08, ADM-09 | getEntitlements |
| GET /announcements | ADM-10 | getAnnouncements |

## Examples
- Create expense: POST /transactions with kind=expense, amount="15000", wallet_id/category_id UUID, effective_date=2026-12-26; optional merchant_name="Warung Madura". Successful 201 data.id UUID, source_kind manual, revision 1; X-Request-ID.
- Bill pay: confirmed_target="350000", amount="350000", effective_date="2026-12-26", wallet_id, revision. Reuse original Idempotency-Key after timeout.
- Errors: status=409, code=IDEMPOTENCY_CONFLICT, title="Conflict", type="about:blank", request_id. 422 NEGATIVE_BALANCE_CONFIRMATION_REQUIRED returns confirmation_token; retry same input with header.
- Receipts: PUT multipart file PNG/JPEG 10MB maximum, revision for replacement; GET authorized image stream no-store; DELETE independent.
- Filter month vs range mutually exclusive; return 422 for ambiguity; max per_page 100; deterministic sort. Validate dates/ownership/category type/archive/provisioning requirements. Require same source correction route for linked records.
- Versioning: additive fields allowed; unknown enum fallback, permission unknown deny. Validate with full OpenAPI linter during bootstrap, contract tests and DTO snapshot prior to coding features.