# Glossary

## Sale

An order counted in gross sales because its payment status is `paid`.

## Gross sales

The sum of final order totals for paid orders in a reporting period. This is
not net sales because Craftplan does not yet store refund transactions.

## Sales date

The date used to group a sale: `paid_at` when present, otherwise the order
creation timestamp.

## Order

A customer purchase record containing products, fulfillment status, payment
status, and monetary totals.

## Operational status

The fulfillment lifecycle of an order: unconfirmed, confirmed, in progress,
ready, delivered, or completed; cancelled is an exception state.

## Payment status

The order-level payment flag: pending, paid, to be refunded, or refunded. It
is not a payment transaction ledger.
