


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_graphql" WITH SCHEMA "graphql";






CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE OR REPLACE FUNCTION "public"."order_items_compute_line_total"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
begin
new.line_total := round(new.unit_price * new.quantity::numeric, 2);
new.updated_at := now();
return new;
end;
$$;


ALTER FUNCTION "public"."order_items_compute_line_total"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."orders_recalculate_total"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
declare
s numeric := 0;
begin
select coalesce(sum(line_total),0) into s from order_items where order_id = coalesce(new.order_id, old.order_id);
update orders set total = round(s,2), updated_at = now() where id = coalesce(new.order_id, old.order_id);
return null;
end;
$$;


ALTER FUNCTION "public"."orders_recalculate_total"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."orders_set_status"("p_order_id" "uuid", "p_status" "text", "p_payment_meta" "jsonb" DEFAULT NULL::"jsonb") RETURNS "void"
    LANGUAGE "plpgsql"
    AS $$
begin
update orders set status = p_status, payment_meta = coalesce(payment_meta, p_payment_meta), updated_at = now() where id = p_order_id;
end;
$$;


ALTER FUNCTION "public"."orders_set_status"("p_order_id" "uuid", "p_status" "text", "p_payment_meta" "jsonb") OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."clients" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "auth_uid" "uuid" NOT NULL,
    "full_name" character varying NOT NULL,
    "email" character varying NOT NULL,
    "phone" character varying,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."clients" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."order_items" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "order_id" "uuid",
    "product_id" "uuid",
    "quantity" integer NOT NULL,
    "unit_price" numeric(12,2) NOT NULL,
    "line_total" numeric(12,2) NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    CONSTRAINT "order_items_quantity_check" CHECK (("quantity" > 0)),
    CONSTRAINT "order_items_unit_price_check" CHECK (("unit_price" >= (0)::numeric))
);


ALTER TABLE "public"."order_items" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."orders" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "client_id" "uuid",
    "status" "text" DEFAULT 'created'::"text" NOT NULL,
    "total" numeric(12,2) DEFAULT 0 NOT NULL,
    "currency" "text" DEFAULT 'BRL'::"text" NOT NULL,
    "shipping_address" "jsonb",
    "payment_meta" "jsonb",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."orders" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."products" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "sku" "text",
    "name" "text" NOT NULL,
    "description" "text",
    "price" numeric(12,2) NOT NULL,
    "stock" integer DEFAULT 0 NOT NULL,
    "metadata" "jsonb",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    CONSTRAINT "products_price_check" CHECK (("price" >= (0)::numeric)),
    CONSTRAINT "products_stock_check" CHECK (("stock" >= 0))
);


ALTER TABLE "public"."products" OWNER TO "postgres";


CREATE OR REPLACE VIEW "public"."vw_order_summary" AS
SELECT
    NULL::"uuid" AS "order_id",
    NULL::"uuid" AS "client_id",
    NULL::"uuid" AS "auth_uid",
    NULL::character varying AS "full_name",
    NULL::character varying AS "email",
    NULL::"text" AS "status",
    NULL::numeric(12,2) AS "total",
    NULL::"text" AS "currency",
    NULL::timestamp with time zone AS "created_at",
    NULL::json AS "items";


ALTER VIEW "public"."vw_order_summary" OWNER TO "postgres";


CREATE OR REPLACE VIEW "public"."vw_products_available" AS
 SELECT "id",
    "sku",
    "name",
    "description",
    "price",
    "stock",
    ("stock" > 0) AS "available",
    "metadata"
   FROM "public"."products";


ALTER VIEW "public"."vw_products_available" OWNER TO "postgres";


ALTER TABLE ONLY "public"."clients"
    ADD CONSTRAINT "clients_auth_uid_key" UNIQUE ("auth_uid");



ALTER TABLE ONLY "public"."clients"
    ADD CONSTRAINT "clients_email_key" UNIQUE ("email");



ALTER TABLE ONLY "public"."clients"
    ADD CONSTRAINT "clients_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_sku_key" UNIQUE ("sku");



CREATE INDEX "idx_order_items_order_id" ON "public"."order_items" USING "btree" ("order_id");



CREATE INDEX "idx_orders_client_id" ON "public"."orders" USING "btree" ("client_id");



CREATE INDEX "idx_products_sku" ON "public"."products" USING "btree" ("sku");



CREATE OR REPLACE VIEW "public"."vw_order_summary" AS
 SELECT "o"."id" AS "order_id",
    "o"."client_id",
    "c"."auth_uid",
    "c"."full_name",
    "c"."email",
    "o"."status",
    "o"."total",
    "o"."currency",
    "o"."created_at",
    "json_agg"("json_build_object"('product_id', "oi"."product_id", 'name', "p"."name", 'sku', "p"."sku", 'quantity', "oi"."quantity", 'unit_price', "oi"."unit_price", 'line_total', "oi"."line_total") ORDER BY "oi"."created_at") AS "items"
   FROM ((("public"."orders" "o"
     LEFT JOIN "public"."clients" "c" ON (("c"."id" = "o"."client_id")))
     LEFT JOIN "public"."order_items" "oi" ON (("oi"."order_id" = "o"."id")))
     LEFT JOIN "public"."products" "p" ON (("p"."id" = "oi"."product_id")))
  GROUP BY "o"."id", "c"."id", "c"."auth_uid", "c"."full_name", "c"."email";



CREATE OR REPLACE TRIGGER "trg_order_items_after_ins_upd_del" AFTER INSERT OR DELETE OR UPDATE ON "public"."order_items" FOR EACH ROW EXECUTE FUNCTION "public"."orders_recalculate_total"();



CREATE OR REPLACE TRIGGER "trg_order_items_before_ins_upd" BEFORE INSERT OR UPDATE ON "public"."order_items" FOR EACH ROW EXECUTE FUNCTION "public"."order_items_compute_line_total"();



ALTER TABLE ONLY "public"."clients"
    ADD CONSTRAINT "clients_auth_uid_fkey" FOREIGN KEY ("auth_uid") REFERENCES "auth"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."order_items"
    ADD CONSTRAINT "order_items_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."orders"
    ADD CONSTRAINT "orders_client_id_fkey" FOREIGN KEY ("client_id") REFERENCES "public"."clients"("id") ON DELETE SET NULL;



ALTER TABLE "public"."clients" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "clients_insert_authenticated" ON "public"."clients" FOR INSERT WITH CHECK (("auth"."uid"() = "auth_uid"));



CREATE POLICY "clients_is_owner_select" ON "public"."clients" FOR SELECT USING (("auth"."uid"() = "auth_uid"));



CREATE POLICY "clients_is_owner_update" ON "public"."clients" FOR UPDATE USING (("auth"."uid"() = "auth_uid"));



ALTER TABLE "public"."order_items" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "order_items_insert_owner" ON "public"."order_items" FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM ("public"."orders" "o"
     JOIN "public"."clients" "c" ON (("o"."client_id" = "c"."id")))
  WHERE (("order_items"."order_id" = "o"."id") AND ("c"."auth_uid" = "auth"."uid"())))));



CREATE POLICY "order_items_select_by_order_owner" ON "public"."order_items" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM ("public"."orders" "o"
     JOIN "public"."clients" "c" ON (("o"."client_id" = "c"."id")))
  WHERE (("order_items"."order_id" = "o"."id") AND ("c"."auth_uid" = "auth"."uid"())))));



ALTER TABLE "public"."orders" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "orders_insert_authenticated" ON "public"."orders" FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."clients" "c"
  WHERE (("c"."id" = "orders"."client_id") AND ("c"."auth_uid" = "auth"."uid"())))));



CREATE POLICY "orders_owner_select" ON "public"."orders" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM "public"."clients" "c"
  WHERE (("c"."id" = "orders"."client_id") AND ("c"."auth_uid" = "auth"."uid"())))));



CREATE POLICY "orders_update_by_owner" ON "public"."orders" FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM "public"."clients" "c"
  WHERE (("c"."id" = "orders"."client_id") AND ("c"."auth_uid" = "auth"."uid"())))));





ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";

























































































































































GRANT ALL ON FUNCTION "public"."order_items_compute_line_total"() TO "anon";
GRANT ALL ON FUNCTION "public"."order_items_compute_line_total"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."order_items_compute_line_total"() TO "service_role";



GRANT ALL ON FUNCTION "public"."orders_recalculate_total"() TO "anon";
GRANT ALL ON FUNCTION "public"."orders_recalculate_total"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."orders_recalculate_total"() TO "service_role";



GRANT ALL ON FUNCTION "public"."orders_set_status"("p_order_id" "uuid", "p_status" "text", "p_payment_meta" "jsonb") TO "anon";
GRANT ALL ON FUNCTION "public"."orders_set_status"("p_order_id" "uuid", "p_status" "text", "p_payment_meta" "jsonb") TO "authenticated";
GRANT ALL ON FUNCTION "public"."orders_set_status"("p_order_id" "uuid", "p_status" "text", "p_payment_meta" "jsonb") TO "service_role";


















GRANT ALL ON TABLE "public"."clients" TO "anon";
GRANT ALL ON TABLE "public"."clients" TO "authenticated";
GRANT ALL ON TABLE "public"."clients" TO "service_role";



GRANT ALL ON TABLE "public"."order_items" TO "anon";
GRANT ALL ON TABLE "public"."order_items" TO "authenticated";
GRANT ALL ON TABLE "public"."order_items" TO "service_role";



GRANT ALL ON TABLE "public"."orders" TO "anon";
GRANT ALL ON TABLE "public"."orders" TO "authenticated";
GRANT ALL ON TABLE "public"."orders" TO "service_role";



GRANT ALL ON TABLE "public"."products" TO "anon";
GRANT ALL ON TABLE "public"."products" TO "authenticated";
GRANT ALL ON TABLE "public"."products" TO "service_role";



GRANT ALL ON TABLE "public"."vw_order_summary" TO "anon";
GRANT ALL ON TABLE "public"."vw_order_summary" TO "authenticated";
GRANT ALL ON TABLE "public"."vw_order_summary" TO "service_role";



GRANT ALL ON TABLE "public"."vw_products_available" TO "anon";
GRANT ALL ON TABLE "public"."vw_products_available" TO "authenticated";
GRANT ALL ON TABLE "public"."vw_products_available" TO "service_role";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";































RESET ALL;

