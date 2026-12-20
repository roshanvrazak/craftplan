defmodule CraftplanWeb.SalesLive do
  use CraftplanWeb, :live_view

  alias Craftplan.Orders
  alias Craftplan.Orders.SalesReport
  alias CraftplanWeb.Components.Page
  alias CraftplanWeb.Navigation

  @timezone "Asia/Kolkata"

  @impl true
  def render(assigns) do
    ~H"""
    <Page.page>
      <.header>
        Sales
        <:subtitle>Gross paid sales from existing orders.</:subtitle>
      </.header>

      <Page.surface>
        <:header>
          <div>
            <h2 class="text-sm font-semibold text-stone-900">Reporting period</h2>
            <p class="text-sm text-stone-500">Sales dates use Asia/Kolkata.</p>
          </div>
        </:header>
        <form id="sales-filters" phx-change="filter">
          <Page.form_grid columns={2}>
            <.input
              type="date"
              name="filters[start_date]"
              label="From"
              value={@filters.start_date}
            />
            <.input
              type="date"
              name="filters[end_date]"
              label="To"
              value={@filters.end_date}
            />
          </Page.form_grid>
        </form>
      </Page.surface>

      <div class="mt-4 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <.stat_card
          title="Gross sales"
          value={format_money(@settings.currency, @report.revenue)}
        />
        <.stat_card title="Paid orders" value={@report.order_count} />
        <.stat_card title="Items sold" value={format_decimal(@report.item_quantity)} />
        <.stat_card
          title="Average order"
          value={format_money(@settings.currency, @report.average_order_value)}
        />
      </div>

      <div
        :if={@report.missing_paid_at_count > 0 or @report.cancelled_paid_count > 0}
        class="mt-4 space-y-2"
        role="status"
      >
        <div
          :if={@report.missing_paid_at_count > 0}
          class="rounded-md border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-800"
        >
          {@report.missing_paid_at_count} paid order(s) use their creation date because
          <code>paid_at</code> is missing.
        </div>
        <div
          :if={@report.cancelled_paid_count > 0}
          class="rounded-md border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-800"
        >
          {@report.cancelled_paid_count} paid order(s) are cancelled. They remain in gross sales
          because Craftplan has no refund transaction ledger.
        </div>
      </div>

      <Page.section title="Paid orders" description="Every total links back to its source order.">
        <Page.surface>
          <.table id="sales-orders" rows={@report.orders}>
            <:empty>
              <div class="rounded-md border border-dashed border-stone-200 bg-stone-50 py-10 text-center text-sm text-stone-500">
                No paid orders in this period.
              </div>
            </:empty>
            <:col :let={order} label="Date">
              {format_date(SalesReport.sales_date(order, @timezone) |> elem(0))}
            </:col>
            <:col :let={order} label="Customer">{order.customer.full_name}</:col>
            <:col :let={order} label="Items">
              {Enum.map_join(order.items, ", ", fn item ->
                "#{item.product.name} × #{Decimal.to_string(item.quantity, :normal)}"
              end)}
            </:col>
            <:col :let={order} label="Total" align={:right}>
              {format_money(@settings.currency, order.total)}
            </:col>
            <:col :let={order} label="Status">
              <.badge
                text={to_string(order.status)}
                colors={[
                  {order.status,
                   "#{order_status_color(order.status)} #{order_status_bg(order.status)}"}
                ]}
              />
            </:col>
            <:action :let={order}>
              <.link navigate={~p"/manage/orders/#{order.reference}"} class="font-semibold text-stone-900 hover:text-stone-700">
                View order
              </.link>
            </:action>
          </.table>
        </Page.surface>
      </Page.section>
    </Page.page>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket}
  end

  @impl true
  def handle_params(params, _url, socket) do
    filters = filters_from_params(params)

    {:noreply,
     socket
     |> assign(:filters, filters)
     |> assign(:timezone, @timezone)
     |> assign(:report, load_report(socket.assigns.current_user, filters))
     |> Navigation.assign(:sales, [Navigation.root(:sales)])}
  end

  @impl true
  def handle_event("filter", %{"filters" => filters}, socket) do
    {:noreply,
     push_patch(socket,
       to: ~p"/manage/sales?#{%{start_date: filters["start_date"], end_date: filters["end_date"]}}"
     )}
  end

  defp load_report(actor, filters) do
    orders =
      Orders.list_orders!(
        %{payment_status: [:paid]},
        actor: actor,
        load: [:items, customer: [:full_name], items: [product: [:name]]]
      )

    SalesReport.build(
      orders,
      Date.from_iso8601!(filters.start_date),
      Date.from_iso8601!(filters.end_date),
      @timezone
    )
  end

  defp filters_from_params(%{"start_date" => start_date, "end_date" => end_date}) do
    %{start_date: valid_date(start_date, Date.add(Date.utc_today(), -6)), end_date: valid_date(end_date, Date.utc_today())}
  end

  defp filters_from_params(_params) do
    %{start_date: Date.utc_today() |> Date.add(-6) |> Date.to_iso8601(), end_date: Date.to_iso8601(Date.utc_today())}
  end

  defp valid_date(value, fallback) do
    case Date.from_iso8601(value) do
      {:ok, date} -> Date.to_iso8601(date)
      _ -> Date.to_iso8601(fallback)
    end
  end

  defp format_decimal(value), do: Decimal.to_string(value, :normal)
end
