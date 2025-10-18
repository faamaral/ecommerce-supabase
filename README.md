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
