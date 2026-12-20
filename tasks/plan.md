# Implementation Plan: Sales Dashboard

## Overview

Add a read-only, staff/admin-only Sales section that reports sales from existing
Craftplan orders. The first slice provides trustworthy period totals and
drill-down; later slices add trends, product performance, operational context,
and export.

## Architecture Decisions

- Sales reporting is a read model over orders, not a new transaction module.
- Gross sales are paid orders summed by final order `total`.
- Sales date is `paid_at`, falling back to `inserted_at` when `paid_at` is absent.
- Date grouping uses the bakery timezone, currently `Asia/Kolkata`.
- Cancelled/refunded states are reported separately; net sales are not claimed
  until payment/refund transactions exist.
- Existing Overview remains production/inventory focused; Sales gets its own
  navigation section.

## Task List

### Phase 1: Foundation and first vertical slice

- [ ] Add a tested sales reporting query that returns filtered paid orders,
      gross total, order count, item quantity, average order value, and
      incomplete-date warnings.
- [ ] Add `/manage/sales` with date-range filters, KPI cards, and a source-order
      drill-down table.
- [ ] Add staff/admin navigation and authorization coverage.

### Checkpoint: First slice

- [ ] Focused tests pass.
- [ ] Production build succeeds.
- [ ] Paid-order totals match the underlying order list for a fixed date range.
- [ ] Empty and missing-`paid_at` states are explicit.

### Phase 2: Analysis

- [ ] Add daily revenue/order trend.
- [ ] Add top products by quantity with revenue alongside.
- [ ] Add payment-method and order-status breakdowns.
- [ ] Add period-over-period comparison.

### Phase 3: Operations and export

- [ ] Add a compact production/inventory summary without mixing it into sales
      totals.
- [ ] Add filtered CSV export.

## Risks and Mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| No payment transaction/refund model | Net sales may be misleading | Report gross paid sales and refund/cancellation counts separately |
| Missing `paid_at` | Orders may be omitted or misdated | Fall back to `inserted_at` and surface a warning |
| Mixed currencies | Totals cannot be safely summed | Reject mixed-currency aggregation |
| Large order history | Slow dashboard queries | Start with indexed date/status filters and measure before caching |

## Open Questions

- None for the first slice. Refund transaction modeling is intentionally
  deferred until the dashboard proves the need.
