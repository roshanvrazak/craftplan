defmodule Craftplan.Orders.SalesReportTest do
  use ExUnit.Case, async: true

  alias Craftplan.Orders.SalesReport

  test "reports paid orders by payment date and totals their items" do
    orders = [
      order(~U[2026-12-20 12:30:00Z], ~U[2026-12-20 12:35:00Z], "100", :confirmed, 2),
      order(~U[2026-12-19 12:30:00Z], ~U[2026-12-19 12:35:00Z], "50", :cancelled, 1),
      order(~U[2026-12-20 12:30:00Z], nil, "25", :completed, 4, :pending)
    ]

    report = SalesReport.build(orders, ~D[2026-12-20], ~D[2026-12-20])

    assert report.order_count == 1
    assert report.revenue == Decimal.new("100")
    assert report.item_quantity == Decimal.new("2")
    assert report.average_order_value == Decimal.new("100")
    assert report.cancelled_paid_count == 0
    assert report.missing_paid_at_count == 0
  end

  test "falls back to inserted_at and warns when paid_at is missing" do
    report =
      SalesReport.build(
        [order(nil, ~U[2026-12-20 12:30:00Z], "75", :cancelled, 3)],
        ~D[2026-12-20],
        ~D[2026-12-20]
      )

    assert report.order_count == 1
    assert report.missing_paid_at_count == 1
    assert report.cancelled_paid_count == 1
  end

  defp order(paid_at, inserted_at, total, status, quantity, payment_status \\ :paid) do
    %{
      paid_at: paid_at,
      inserted_at: inserted_at,
      payment_status: payment_status,
      status: status,
      total: Decimal.new(total),
      items: [%{quantity: Decimal.new(quantity)}]
    }
  end
end
