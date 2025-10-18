// Tipagens para APIs internas do Supabase Edge
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import sgMail from "npm:@sendgrid/mail@7";

// Variáveis de ambiente
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const SENDGRID_API_KEY = Deno.env.get("SENDGRID_API_KEY")!;
const EMAIL_FROM = Deno.env.get("EMAIL_FROM")!;

// Inicializa o cliente Supabase e o SendGrid
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
sgMail.setApiKey(SENDGRID_API_KEY);

Deno.serve(async (req) => {
  try {
    const { order_id } = await req.json();
    if (!order_id) {
      return new Response("order_id missing", { status: 400 });
    }

    // Consulta o pedido
    const { data: order, error } = await supabase
      .from("vw_order_summary")
      .select("*")
      .eq("order_id", order_id)
      .single();

    if (error || !order) throw new Error("Pedido não encontrado");

    const subject = `Confirmação do Pedido #${order.order_id}`;
    const itemsHtml = order.items
      .map(
        (item: any) =>
          `<li>${item.name} x${item.quantity} — R$${item.line_total}</li>`
      )
      .join("");

    const html = `
      <p>Olá ${order.full_name},</p>
      <p>Recebemos seu pedido <b>${order.order_id}</b> no valor total de R$${order.total}.</p>
      <ul>${itemsHtml}</ul>
      <p>Obrigado por comprar conosco!</p>
    `;

    await sgMail.send({
      to: order.email,
      from: EMAIL_FROM,
      subject,
      html,
    });

    return new Response(JSON.stringify({ status: "email_sent" }), {
      headers: { "Content-Type": "application/json" },
      status: 200,
    });
  } catch (err: any) {
    console.error("Erro ao enviar e-mail:", err);
    return new Response(JSON.stringify({ error: err.message }), {
      headers: { "Content-Type": "application/json" },
      status: 500,
    });
  }
});
