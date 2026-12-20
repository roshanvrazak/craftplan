defmodule Craftplan.Orders.SalesReport do
  @moduledoc """
  Read-only reporting calculations over paid orders.

  Craftplan currently stores payment state on the order rather than in a
  transaction ledger, so this module deliberately reports gross paid sales and
  does not claim to calculate net sales.
  """

  alias Decimal, as: D

  @default_timezone "Asia/Kolkata"

  @spec build([map()], Date.t(), Date.t(), String.t()) :: map()
  def build(orders, start_date, end_date, timezone \\ @default_timezone) do
    paid_orders = Enum.filter(orders, &(&1.payment_status == :paid))

    {included, missing_paid_at} =
      Enum.reduce(paid_orders, {[], 0}, fn order, {included, missing} ->
        {date, missing?} = sales_date(order, timezone)

        if Date.compare(date, start_date) != :lt and Date.compare(date, end_date) != :gt do
          {[order | included], missing + if(missing?, do: 1, else: 0)}
        else
          {included, missing}
        end
      end)

    included = Enum.sort_by(included, &sales_date(&1, timezone), :desc)
    revenue = Enum.reduce(included, D.new(0), &D.add(&2, &1.total || D.new(0)))
    item_quantity = Enum.reduce(included, D.new(0), &sum_item_quantity/2)
    order_count = length(included)

    %{
      orders: included,
      revenue: revenue,
      order_count: order_count,
      item_quantity: item_quantity,
      average_order_value: average(revenue, order_count),
      cancelled_paid_count: Enum.count(included, &(&1.status == :cancelled)),
      missing_paid_at_count: missing_paid_at
    }
  end

  @spec sales_date(map(), String.t()) :: {Date.t(), boolean()}
  def sales_date(order, timezone \\ @default_timezone) do
    case order.paid_at || order.inserted_at do
      %DateTime{} = datetime ->
        {datetime |> DateTime.shift_zone!(timezone) |> DateTime.to_date(), is_nil(order.paid_at)}

      %NaiveDateTime{} = datetime ->
        {datetime |> DateTime.from_naive!("Etc/UTC") |> DateTime.shift_zone!(timezone) |> DateTime.to_date(),
         is_nil(order.paid_at)}

      %Date{} = date ->
        {date, is_nil(order.paid_at)}
    end
  end

  defp sum_item_quantity(order, total) do
    Enum.reduce(order.items || [], total, fn item, subtotal ->
      D.add(subtotal, item.quantity || D.new(0))
    end)
  end

  defp average(_total, 0), do: D.new(0)
  defp average(total, count), do: D.div(total, D.new(count))
end
