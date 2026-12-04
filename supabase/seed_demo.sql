-- ============================================================================
-- seed_demo.sql — dados 100% FICTÍCIOS para demonstração.
-- "Restaurante Demo": 4 usuários, 14 mesas, 16 produtos e ~30 dias de pedidos
-- pagos (mais movimento sex/sáb/dom e picos no almoço e no jantar), com 2
-- pedidos abertos agora. Nenhum nome, CNPJ, e-mail ou telefone é real.
-- PIN de todos os usuários: 1234 (hash bcrypt, rounds=10).
--
-- Rode APÓS schema_demo.sql, uma única vez. O gerador usa setseed(0.42), então
-- o volume é parecido a cada execução, mas as datas acompanham o dia de hoje.
-- ============================================================================

begin;   -- necessário: as tabelas temporárias abaixo existem só dentro da transação

select setseed(0.42);

-- ─── Estabelecimento ─────────────────────────────────────────────────────────
insert into establishments (id, cnpj, ie, name, fiscal_mode, status, plan_id, phone, billing_email)
values ('a0000000-0000-0000-0000-000000000001', '12345678000195', '111111111111',
        'Restaurante Demo', 'nfce', 'active', 'profissional', '(00) 0000-0000', 'demo@example.com');

insert into fiscal_sequences (establishment_id, serie, last_number)
values ('a0000000-0000-0000-0000-000000000001', '1', 0);

-- ─── Usuários ────────────────────────────────────────────────────────────────
insert into app_users (id, establishment_id, name, role, pin_hash, is_active, username) values
  ('user-carlos', 'a0000000-0000-0000-0000-000000000001', 'Carlos Gerente', 'manager', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', true, 'carlos'),
  ('user-ana',    'a0000000-0000-0000-0000-000000000001', 'Ana Caixa',      'cashier', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', true, 'ana'),
  ('user-joao',   'a0000000-0000-0000-0000-000000000001', 'João Garçom',    'waiter',  '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', true, 'joao'),
  ('user-maria',  'a0000000-0000-0000-0000-000000000001', 'Maria Garçom',   'waiter',  '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', true, 'maria');

-- ─── Áreas e mesas (1–8 Salão, 9–12 Varanda, 13–14 Bar) ──────────────────────
insert into areas (id, establishment_id, name, sort_order, is_active) values
  ('area-salao',   'a0000000-0000-0000-0000-000000000001', 'Salão',   1, true),
  ('area-varanda', 'a0000000-0000-0000-0000-000000000001', 'Varanda', 2, true),
  ('area-bar',     'a0000000-0000-0000-0000-000000000001', 'Bar',     3, true);

insert into restaurant_tables (id, establishment_id, area_id, number, capacity, status)
select 'mesa-' || lpad(n::text, 2, '0'),
       'a0000000-0000-0000-0000-000000000001',
       case when n <= 8 then 'area-salao' when n <= 12 then 'area-varanda' else 'area-bar' end,
       n,
       case when n in (3, 8) then 6 when n >= 13 then 2 else 4 end,
       'available'
from generate_series(1, 14) as n;

-- ─── Cardápio: 5 categorias, 16 produtos ─────────────────────────────────────
insert into categories (id, establishment_id, name, sort_order, is_active) values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Entradas',   1, true),
  ('e0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'Pratos',     2, true),
  ('e0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'Bebidas',    3, true),
  ('e0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'Sobremesas', 4, true),
  ('e0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000001', 'Porções',    5, true);

insert into products (id, establishment_id, category_id, name, description, price_cents, is_available, sort_order)
select gen_random_uuid(), 'a0000000-0000-0000-0000-000000000001', c.id, v.name, v.descr, v.price, true, v.ord
from (values
  (1, 'Bruschetta',          'Pão italiano, tomate e manjericão',  2800, 1),
  (1, 'Tábua de Frios',      'Seleção de queijos e embutidos',     5900, 2),
  (2, 'Filé com Fritas',     'Filé grelhado e batata frita',       5400, 3),
  (2, 'Risoto de Cogumelos', 'Arroz arbóreo e cogumelos frescos',  4800, 4),
  (2, 'Salada Caesar',       'Alface, frango e parmesão',          3600, 5),
  (3, 'Chopp 300ml',         'Pilsen',                             1400, 6),
  (3, 'IPA 500ml',           'Cerveja artesanal',                  2600, 7),
  (3, 'Refrigerante 350ml',  'Lata',                                800, 8),
  (3, 'Suco Natural',        'Laranja ou limão',                   1200, 9),
  (3, 'Água Mineral',        'Sem gás',                             600, 10),
  (3, 'Vinho da Casa',       'Taça 150ml',                         2200, 11),
  (4, 'Petit Gâteau',        'Com sorvete de creme',               2900, 12),
  (4, 'Café Expresso',       'Grão especial',                       700, 13),
  (5, 'Batata Frita',        'Porção para 2',                      3200, 14),
  (5, 'Isca de Frango',      'Porção para 2',                      3800, 15),
  (5, 'Pastel Sortido',      '6 unidades',                         3400, 16)
) as v(cat, name, descr, price, ord)
join categories c on c.establishment_id = 'a0000000-0000-0000-0000-000000000001' and c.sort_order = v.cat;

-- ─── Pedidos pagos: 30 dias, mais movimento sex (16), sáb (22) e dom (18) ────
-- Horários: ~35% no almoço (12h–14h) e ~65% no jantar (19h–22h), fuso de São Paulo.
create temp table tmp_ord on commit drop as
with days as (
  select d, ((now() at time zone 'America/Sao_Paulo')::date - d) as day from generate_series(0, 29) d
), counts as (
  select d, day,
         (case extract(dow from day)::int when 5 then 16 when 6 then 22 when 0 then 18 else 10 end
          + floor(random() * 5)::int - 2) as n
  from days
), ords as (
  select c.d, c.day, g.k from counts c cross join lateral generate_series(1, c.n) g(k)
), t as (
  select d, day, k,
         case when random() < 0.35 then 12 + floor(random() * 3)::int else 19 + floor(random() * 4)::int end as h,
         floor(random() * 60)::int as m,
         1 + floor(random() * 14)::int as mesa,
         case when random() < 0.5 then 'user-joao' else 'user-maria' end as garcom,
         40 + floor(random() * 70)::int as dur
  from ords
)
select row_number() over (order by d desc, h, m) as seq, d, mesa, garcom, dur,
       ((day + make_interval(hours => h, mins => m))::timestamp at time zone 'America/Sao_Paulo') as opened_at
from t;

delete from tmp_ord where opened_at > now() - interval '70 minutes';   -- nada no futuro

insert into restaurant_orders (id, establishment_id, table_id, waiter_id, status, opened_at, closed_at, discount_cents, service_cents, updated_at)
select 'demo-ord-' || lpad(seq::text, 4, '0'), 'a0000000-0000-0000-0000-000000000001',
       'mesa-' || lpad(mesa::text, 2, '0'), garcom, 'paid',
       opened_at, opened_at + dur * interval '1 minute', 0, 0, now()
from tmp_ord;

-- 2 a 5 itens por pedido; bebidas e porções saem mais (pesos na lista de sort_order)
create temp table tmp_it on commit drop as
select o.seq, k,
       (array[6,6,6,6,7,7,8,9,3,3,4,5,1,14,14,15,16,12,13,10,11,2])[1 + floor(random() * 22)::int] as so,
       1 + floor(random() * 3)::int as qty
from tmp_ord o cross join lateral generate_series(1, 2 + floor(random() * 4)::int) k;

insert into order_items (id, order_id, product_id, product_name, unit_price_cents, quantity, status, establishment_id, created_at)
select 'demo-it-' || lpad(i.seq::text, 4, '0') || '-' || i.k, 'demo-ord-' || lpad(i.seq::text, 4, '0'),
       p.id::text, p.name, p.price_cents, i.qty, 'served',
       'a0000000-0000-0000-0000-000000000001', o.opened_at
from tmp_it i
join tmp_ord o on o.seq = i.seq
join products p on p.establishment_id = 'a0000000-0000-0000-0000-000000000001' and p.sort_order = i.so;

-- Taxa de serviço de 10% e um pagamento aprovado por pedido (pix 40%, crédito 30%, débito 20%, dinheiro 10%)
update restaurant_orders ro set service_cents = round(0.10 * s.sub)
from (select order_id, sum(unit_price_cents * quantity) as sub from order_items where id like 'demo-it-%' group by order_id) s
where ro.id = s.order_id and ro.id like 'demo-ord-%';

insert into payments (id, order_id, method, status, amount_cents, change_cents, idempotency_key, created_at, processed_at, establishment_id)
select 'demo-pay-' || substr(ro.id, 10), ro.id,
       (array['pix','pix','pix','pix','credit','credit','credit','debit','debit','cash'])[1 + floor(random() * 10)::int],
       'approved', s.sub + ro.service_cents, 0, 'demo-' || ro.id, ro.closed_at, ro.closed_at,
       'a0000000-0000-0000-0000-000000000001'
from restaurant_orders ro
join (select order_id, sum(unit_price_cents * quantity) as sub from order_items where id like 'demo-it-%' group by order_id) s
  on s.order_id = ro.id
where ro.id like 'demo-ord-%';

-- ─── 2 pedidos ABERTOS agora (mesas 3 e 9) ──────────────────────────────────
insert into restaurant_orders (id, establishment_id, table_id, waiter_id, status, opened_at, discount_cents, service_cents, updated_at) values
  ('demo-open-001', 'a0000000-0000-0000-0000-000000000001', 'mesa-03', 'user-joao',  'open', now() - interval '50 minutes', 0, 0, now()),
  ('demo-open-002', 'a0000000-0000-0000-0000-000000000001', 'mesa-09', 'user-maria', 'open', now() - interval '20 minutes', 0, 0, now());

insert into order_items (id, order_id, product_id, product_name, unit_price_cents, quantity, status, establishment_id, created_at)
select 'demo-open-it-' || v.ord || '-' || p.sort_order, 'demo-open-00' || v.ord, p.id::text, p.name, p.price_cents, v.qty, 'preparing',
       'a0000000-0000-0000-0000-000000000001', now() - interval '15 minutes'
from (values (1, 3, 2), (1, 6, 3), (1, 14, 1), (2, 4, 2), (2, 7, 2)) as v(ord, prod, qty)
join products p on p.establishment_id = 'a0000000-0000-0000-0000-000000000001' and p.sort_order = v.prod;

update restaurant_tables t
set status = 'occupied', current_order_id = o.id, waiter_id = o.waiter_id, opened_at = o.opened_at, updated_at = now()
from restaurant_orders o
where o.id in ('demo-open-001', 'demo-open-002') and o.table_id = t.id;

commit;
