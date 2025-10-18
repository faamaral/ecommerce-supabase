// Tipagens para APIs internas do Supabase Edge
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

// Variáveis de ambiente
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

// Função auxiliar para converter objetos em CSV
function toCsv(rows: any[], headers: string[]): string {
  const escape = (v: any) => {
    if (v === null || v === undefined) return "";
    return '"' + String(v).replace(/"/g, '""') + '"';
  };
  const headerLine = headers.join(",");
  const dataLines = rows.map((r) => headers.map((h) => escape(r[h])).join(","));
  return [headerLine, ...dataLines].join("\n");
}

Deno.serve(async (req) => {
  try {
    const url = new URL(req.url);
    const order_id = url.searchParams.get("order_id");
    if (!order_id) {
      return new Response("order_id missing", { status: 400 });
    }

    // Consulta o pedido completo
    const { data: order, error } = await supabase
      .from("vw_order_summary")
      .select("*")
      .eq("order_id", order_id)
      .single();

    if (error || !order) {
      return new Response("Pedido não encontrado", { status: 404 });
    }

    const headers = [
      "order_id",
      "client_id",
      "full_name",
      "email",
      "status",
      "total",
      "currency",
      "product_id",
      "name",
      "sku",
      "quantity",
      "unit_price",
      "line_total",
    ];

    const rows = order.items.map((item: any) => ({
      order_id: order.order_id,
      client_id: order.client_id,
      full_name: order.full_name,
      email: order.email,
      status: order.status,
      total: order.total,
      currency: order.currency,
      product_id: item.product_id,
      name: item.name,
      sku: item.sku,
      quantity: item.quantity,
      unit_price: item.unit_price,
      line_total: item.line_total,
    }));

    const csv = toCsv(rows, headers);

    return new Response(csv, {
      headers: {
        "Content-Type": "text/csv; charset=utf-8",
        "Content-Disposition": `attachment; filename=pedido-${order.order_id}.csv`,
      },
      status: 200,
    });
  } catch (err: any) {
    console.error("Erro ao exportar CSV:", err);
    return new Response(JSON.stringify({ error: err.message }), {
      headers: { "Content-Type": "application/json" },
      status: 500,
    });
  }
});
