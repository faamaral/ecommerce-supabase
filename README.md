# 🛒 E-commerce Backend — Supabase

Este projeto implementa o **backend completo de um sistema de e-commerce** utilizando o **Supabase** como plataforma de backend-as-a-service, incluindo banco de dados PostgreSQL, autenticação, políticas de segurança (RLS), funções SQL, views e automações via **Edge Functions (Deno)**.

---

## 🚀 Tecnologias utilizadas

* **Supabase** (PostgreSQL, Auth, Storage, Edge Functions)
* **Deno** (runtime das Edge Functions)
* **SQL** (para tabelas, policies, views e funções)
* **TypeScript** (nas Edge Functions)

---

## 📦 Estrutura do projeto

```
📂 supabase/
 ┣ 📂 migrations/           # Scripts SQL para criação de tabelas e policies
 ┣ 📂 functions/            # Edge Functions (Deno)
 ⤳ 📂 send-order-confirmation/
 ⤳ 📂 export-order-csv/
 └ 📜 config.toml           # Configuração do projeto Supabase

🔜 README.md
🔜 .vscode/settings.json     # Configuração para reconhecer Deno no VS Code
```

---

## 🧪 Funcionalidades principais

### 1️⃣ Estrutura de tabelas

O sistema contém as tabelas principais:

* `clients` — informações de clientes autenticados
* `products` — catálogo de produtos
* `orders` — pedidos realizados pelos clientes
* `order_items` — itens individuais dos pedidos

Cada tabela possui chaves primárias, relacionamentos e colunas de auditoria (`created_at`, `updated_at`).

---

### 2️⃣ Políticas de segurança (RLS)

O acesso aos dados é protegido por **Row-Level Security (RLS)**.
Exemplo: um cliente só pode ver e atualizar seus próprios pedidos.

```sql
create policy "orders_select_by_owner" on orders
for select using (
  exists (
    select 1 from clients c where c.id = orders.client_id and c.auth_uid = auth.uid()
  )
);
```

As policies são ativadas com:

```sql
alter table orders enable row level security;
```

---

### 3️⃣ Funções SQL

O banco possui funções automáticas para lógica de negócios.

#### 💰 Cálculo do total de um pedido

```sql
create or replace function calculate_order_total(order_id uuid)
returns numeric as $$
  select coalesce(sum(oi.quantity * p.price), 0)
  from order_items oi
  join products p on p.id = oi.product_id
  where oi.order_id = order_id;
$$ language sql;
```

#### 🔄 Atualização de status

Triggers automáticas atualizam o status do pedido para `completed` quando o pagamento é confirmado.

---

### 4️⃣ Views otimizadas

Exemplo: consulta de pedidos com total agregado.

```sql
create or replace view v_orders_with_total as
select 
  o.id,
  o.client_id,
  c.name as client_name,
  calculate_order_total(o.id) as total,
  o.status,
  o.created_at
from orders o
join clients c on c.id = o.client_id;
```

Essa view simplifica consultas no frontend e relatórios administrativos.

---

### 5️⃣ Edge Functions (Deno)

As **Edge Functions** automatizam processos externos e são executadas em ambiente **Deno isolado**, com suporte a TypeScript e variáveis de ambiente.

#### 📧 `send-order-confirmation`

Envia um e-mail de confirmação de pedido.

```ts
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { Resend } from "npm:resend@3.2.0";

const resend = new Resend(Deno.env.get("RESEND_API_KEY")!);

Deno.serve(async (req) => {
  const { email, order_id } = await req.json();

  await resend.emails.send({
    from: "no-reply@ecommerce.com",
    to: email,
    subject: `Confirmação do Pedido #${order_id}`,
    html: `<p>Seu pedido <b>${order_id}</b> foi confirmado!</p>`,
  });

  return new Response("Email enviado com sucesso!", { status: 200 });
});
```

---

#### 📦 `export-order-csv`

Exporta um pedido em formato CSV e retorna o arquivo.

```ts
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
);

Deno.serve(async (req) => {
  const { order_id } = await req.json();
  const { data: items } = await supabase
    .from("order_items")
    .select("product_id, quantity")
    .eq("order_id", order_id);

  const csv = ["product_id,quantity", ...items.map(i => `${i.product_id},${i.quantity}`)].join("\n");

  return new Response(csv, {
    headers: {
      "Content-Type": "text/csv",
      "Content-Disposition": `attachment; filename=\"order_${order_id}.csv\"`,
    },
  });
});
```

---

## ⚙️ Configuração local

### 1️⃣ Instalar Supabase CLI

```bash
brew install supabase/tap/supabase
```

> Caso ocorra erro, instale o compilador:
>
> ```bash
> brew install gcc
> ```

---

### 2️⃣ Iniciar projeto local

```bash
supabase init
supabase start
```

Isso inicia containers locais com Postgres, Auth e Storage.

---

### 3️⃣ Executar migrações

```bash
supabase db push
```

---

### 4️⃣ Servir Edge Functions localmente

```bash
supabase functions serve send-order-confirmation
```

---

### 5️⃣ Deploy de funções

```bash
supabase functions deploy send-order-confirmation
supabase functions deploy export-order-csv
```

---

## 🧠 Dicas de desenvolvimento

* Ative o suporte a Deno no VS Code:

  ```json
  {
    "deno.enable": true,
    "deno.lint": true,
    "deno.unstable": true
  }
  ```

* Verifique variáveis de ambiente com:

  ```bash
  supabase secrets list
  supabase secrets set RESEND_API_KEY="sua-chave"
  ```

* Use o dashboard do Supabase para testar as funções SQL e views.

---

## 🥪 Teste rápido

```bash
curl -X POST \
  -H "Content-Type: application/json" \
  -d '{"email":"cliente@teste.com", "order_id":"1234"}' \
  https://<your-project>.functions.supabase.co/send-order-confirmation
```

---

## 📄 Licença

Este projeto é distribuído sob a licença **MIT**.
