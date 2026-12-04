#!/usr/bin/env node
// PDV POS MCP Server — plain JavaScript (no build step required)
// Usage: node index.js
// Env:   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, ESTABLISHMENT_ID

import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { createClient } from "@supabase/supabase-js";
import { z } from "zod";

function getSupabase() {
  const url = process.env.SUPABASE_URL;
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) throw new Error("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required");
  return createClient(url, key);
}

const server = new McpServer({ name: "pdv-pos", version: "1.0.0" });
const EST = process.env.ESTABLISHMENT_ID ?? "";

// ── Mesas ────────────────────────────────────────────────────────────────────

server.registerTool("pdv_list_tables", {
  description: "Lista todas as mesas com status atual (available, occupied, reserved). Filtre por área ou status.",
  inputSchema: {
    area_name: z.string().optional().describe("Nome da área (ex: Salão, Bar)"),
    status: z.enum(["available", "occupied", "reserved"]).optional(),
  },
  annotations: { readOnlyHint: true },
}, async ({ area_name, status }) => {
  const sb = getSupabase();
  let q = sb.from("restaurant_tables")
    .select("number, capacity, status, opened_at, areas(name)")
    .eq("establishment_id", EST).order("number");
  if (status) q = q.eq("status", status);
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
});

server.registerTool("pdv_table_orders", {
  description: "Retorna o pedido em aberto de uma mesa com todos os itens.",
  inputSchema: { table_number: z.number().int() },
  annotations: { readOnlyHint: true },
}, async ({ table_number }) => {
  const sb = getSupabase();
  const { data: table } = await sb.from("restaurant_tables")
    .select("id").eq("establishment_id", EST).eq("number", table_number).single();
  if (!table) return { content: [{ type: "text", text: `Mesa ${table_number} não encontrada.` }] };

  const { data: order } = await sb.from("restaurant_orders")
    .select("id, status, opened_at, service_cents, order_items(product_name, unit_price_cents, quantity, status)")
    .eq("table_id", table.id).eq("status", "open").single();
  if (!order) return { content: [{ type: "text", text: `Sem pedido aberto na mesa ${table_number}.` }] };

  const subtotal = (order.order_items ?? []).reduce((s, i) => s + i.unit_price_cents * i.quantity, 0);
  return { content: [{ type: "text", text: JSON.stringify({ ...order, subtotal_brl: (subtotal / 100).toFixed(2) }, null, 2) }] };
});

// ── Cardápio ─────────────────────────────────────────────────────────────────

server.registerTool("pdv_list_menu", {
  description: "Lista o cardápio completo ou por categoria.",
  inputSchema: {
    category_name: z.string().optional(),
    only_available: z.boolean().optional().default(true),
  },
  annotations: { readOnlyHint: true },
}, async ({ category_name, only_available }) => {
  const sb = getSupabase();
  let q = sb.from("products")
    .select("name, description, price_cents, is_available, sort_order, categories(name)")
    .eq("establishment_id", EST).order("sort_order");
  if (only_available) q = q.eq("is_available", true);
  const { data, error } = await q;
  if (error) throw new Error(error.message);
  const out = (data ?? []).map(p => ({ ...p, price_brl: `R$ ${(p.price_cents / 100).toFixed(2)}` }));
  return { content: [{ type: "text", text: JSON.stringify(out, null, 2) }] };
});

server.registerTool("pdv_toggle_product", {
  description: "Ativa ou desativa um produto pelo nome exato.",
  inputSchema: { product_name: z.string(), is_available: z.boolean() },
  annotations: { idempotentHint: true },
}, async ({ product_name, is_available }) => {
  const sb = getSupabase();
  const { data, error } = await sb.from("products")
    .update({ is_available, updated_at: new Date().toISOString() })
    .eq("establishment_id", EST).eq("name", product_name).select("name, is_available");
  if (error) throw new Error(error.message);
  if (!data?.length) return { content: [{ type: "text", text: `Produto "${product_name}" não encontrado.` }] };
  return { content: [{ type: "text", text: `"${product_name}" agora está ${is_available ? "disponível" : "indisponível"}.` }] };
});

// ── Relatórios ────────────────────────────────────────────────────────────────

server.registerTool("pdv_daily_summary", {
  description: "Resumo do dia: pedidos, faturamento, métodos de pagamento.",
  inputSchema: {
    date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional().describe("YYYY-MM-DD. Default: hoje."),
  },
  annotations: { readOnlyHint: true },
}, async ({ date }) => {
  const sb = getSupabase();
  const target = date ?? new Date().toISOString().slice(0, 10);
  const { data: orders } = await sb.from("restaurant_orders")
    .select("id, status").eq("establishment_id", EST)
    .gte("opened_at", `${target}T00:00:00Z`).lte("opened_at", `${target}T23:59:59Z`);

  const ids = (orders ?? []).map(o => o.id);
  const { data: payments } = await sb.from("payments")
    .select("method, amount_cents, status")
    .in("order_id", ids.length ? ids : ["00000000-0000-0000-0000-000000000000"])
    .eq("status", "approved");

  const totalCents = (payments ?? []).reduce((s, p) => s + p.amount_cents, 0);
  const byMethod = {};
  (payments ?? []).forEach(p => { byMethod[p.method] = (byMethod[p.method] ?? 0) + p.amount_cents; });

  const summary = {
    date: target,
    total_orders: orders?.length ?? 0,
    paid_orders: orders?.filter(o => o.status === "paid").length ?? 0,
    total_brl: `R$ ${(totalCents / 100).toFixed(2)}`,
    by_method: Object.fromEntries(Object.entries(byMethod).map(([k, v]) => [k, `R$ ${(v / 100).toFixed(2)}`])),
  };
  return { content: [{ type: "text", text: JSON.stringify(summary, null, 2) }] };
});

server.registerTool("pdv_open_orders_summary", {
  description: "Lista todos os pedidos em aberto com mesa e valor acumulado.",
  inputSchema: {},
  annotations: { readOnlyHint: true },
}, async () => {
  const sb = getSupabase();
  const { data, error } = await sb.from("restaurant_orders")
    .select("id, opened_at, restaurant_tables(number), order_items(unit_price_cents, quantity)")
    .eq("establishment_id", EST).eq("status", "open").order("opened_at");
  if (error) throw new Error(error.message);

  const result = (data ?? []).map(o => {
    const sub = (o.order_items ?? []).reduce((s, i) => s + i.unit_price_cents * i.quantity, 0);
    return { table: o.restaurant_tables?.number, opened_at: o.opened_at, subtotal_brl: `R$ ${(sub / 100).toFixed(2)}` };
  });
  return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
});

// ── Start ─────────────────────────────────────────────────────────────────────

const transport = new StdioServerTransport();
await server.connect(transport);
process.stderr.write("PDV POS MCP Server running\n");
