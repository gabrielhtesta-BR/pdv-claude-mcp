-- ============================================================================
-- schema_demo.sql — esquema MÍNIMO usado pelo servidor MCP e pelo seed da demo.
-- Versão simplificada do banco do PDV (sem fiscal, planos, terminais ou RLS).
-- Rode primeiro este arquivo, depois seed_demo.sql.
-- ============================================================================

create extension if not exists pgcrypto;

create table establishments (
  id uuid primary key default gen_random_uuid(),
  cnpj text not null,
  ie text,
  name text not null,
  fiscal_mode text,
  status text default 'active',
  plan_id text,
  phone text,
  billing_email text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table fiscal_sequences (
  establishment_id uuid not null references establishments(id) on delete cascade,
  serie text not null,
  last_number int default 0,
  primary key (establishment_id, serie)
);

create table app_users (
  id text primary key,
  establishment_id uuid not null references establishments(id) on delete cascade,
  name text not null,
  role text check (role in ('manager', 'cashier', 'waiter')),
  pin_hash text not null,
  is_active boolean default true,
  username text,
  updated_at timestamptz default now()
);

create table areas (
  id text primary key,
  establishment_id uuid not null references establishments(id) on delete cascade,
  name text not null,
  sort_order int default 0,
  is_active boolean default true,
  updated_at timestamptz default now()
);

create table restaurant_tables (
  id text primary key,
  establishment_id uuid not null references establishments(id) on delete cascade,
  area_id text not null references areas(id),
  number int not null,
  capacity int default 4,
  status text default 'available' check (status in ('available', 'occupied', 'reserved')),
  opened_at timestamptz,
  current_order_id text,
  waiter_id text,
  updated_at timestamptz default now()
);

create table categories (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid not null references establishments(id) on delete cascade,
  name text not null,
  sort_order int default 0,
  is_active boolean default true,
  updated_at timestamptz default now()
);

create table products (
  id uuid primary key default gen_random_uuid(),
  establishment_id uuid not null references establishments(id) on delete cascade,
  category_id uuid not null references categories(id),
  name text not null,
  description text,
  price_cents int not null,
  is_available boolean default true,
  sort_order int default 0,
  updated_at timestamptz default now()
);

create table restaurant_orders (
  id text primary key,
  establishment_id uuid not null references establishments(id),
  table_id text not null references restaurant_tables(id),
  waiter_id text not null references app_users(id),
  status text default 'open' check (status in ('open', 'paid', 'cancelled')),
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  discount_cents int default 0,
  service_cents int default 0,
  notes text,
  updated_at timestamptz default now()
);

create table order_items (
  id text primary key,
  order_id text not null references restaurant_orders(id) on delete cascade,
  product_id text not null,
  product_name text not null,
  unit_price_cents int not null,
  quantity int not null check (quantity > 0),
  status text default 'preparing',
  notes text,
  created_at timestamptz default now(),
  establishment_id uuid not null references establishments(id)
);

create table payments (
  id text primary key,
  order_id text not null references restaurant_orders(id),
  method text not null,
  status text default 'approved',
  amount_cents int not null check (amount_cents > 0),
  change_cents int default 0,
  idempotency_key text not null unique,
  created_at timestamptz default now(),
  processed_at timestamptz,
  establishment_id uuid not null references establishments(id)
);

create index on restaurant_orders (establishment_id, opened_at);
create index on order_items (order_id);
create index on payments (order_id);
