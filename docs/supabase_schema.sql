-- ============================================================
-- Esquema Supabase para App Rescate Chimborazo (CNT_chimborazo)
-- Sin Supabase Auth: roles definidos en la aplicación
-- ============================================================

-- 1. Ubicaciones GPS del andinista (cada 15 segundos)
create table if not exists public.chimborazo_locations (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'chimborazo-ruta-1',
  role text not null default 'andinista',
  latitude double precision not null,
  longitude double precision not null,
  altitude double precision not null default 0,
  accuracy_m double precision not null default 0,
  recorded_at timestamptz not null default now()
);

create index if not exists idx_chimborazo_locations_exp_time
  on public.chimborazo_locations (expedition_id, recorded_at desc);

alter table public.chimborazo_locations enable row level security;

drop policy if exists "Lectura publica ubicaciones" on public.chimborazo_locations;
create policy "Lectura publica ubicaciones"
  on public.chimborazo_locations for select using (true);

drop policy if exists "Insercion publica ubicaciones" on public.chimborazo_locations;
create policy "Insercion publica ubicaciones"
  on public.chimborazo_locations for insert with check (true);

-- 2. Alertas de caida cuando el andinista no responde en 20s
create table if not exists public.chimborazo_fall_alerts (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'chimborazo-ruta-1',
  status text not null default 'active'
    check (status in ('active', 'acknowledged', 'resolved')),
  sensor_origin text not null default 'real'
    check (sensor_origin in ('real', 'simulated')),
  peak_acceleration_ms2 double precision not null default 0,
  latitude double precision,
  longitude double precision,
  message text not null default 'Posible caida sin respuesta en 20 segundos',
  created_at timestamptz not null default now(),
  acknowledged_at timestamptz
);

create index if not exists idx_chimborazo_fall_alerts_exp_time
  on public.chimborazo_fall_alerts (expedition_id, created_at desc);

alter table public.chimborazo_fall_alerts enable row level security;

drop policy if exists "Lectura publica alertas" on public.chimborazo_fall_alerts;
create policy "Lectura publica alertas"
  on public.chimborazo_fall_alerts for select using (true);

drop policy if exists "Insercion publica alertas" on public.chimborazo_fall_alerts;
create policy "Insercion publica alertas"
  on public.chimborazo_fall_alerts for insert with check (true);

drop policy if exists "Actualizacion publica alertas" on public.chimborazo_fall_alerts;
create policy "Actualizacion publica alertas"
  on public.chimborazo_fall_alerts for update using (true);

-- 3. Chat persistente en vivo (Andinista, Rescatista y Sistema)
create table if not exists public.chimborazo_chat_messages (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'chimborazo-ruta-1',
  sender_role text not null
    check (sender_role in ('andinista', 'rescatista', 'system')),
  sender_name text not null,
  content text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_chimborazo_chat_exp_time
  on public.chimborazo_chat_messages (expedition_id, created_at asc);

alter table public.chimborazo_chat_messages enable row level security;

drop policy if exists "Lectura publica chat" on public.chimborazo_chat_messages;
create policy "Lectura publica chat"
  on public.chimborazo_chat_messages for select using (true);

drop policy if exists "Insercion publica chat" on public.chimborazo_chat_messages;
create policy "Insercion publica chat"
  on public.chimborazo_chat_messages for insert with check (true);

-- 4. Habilitar Realtime para las 3 tablas (idempotente)
alter table public.chimborazo_locations replica identity full;
alter table public.chimborazo_fall_alerts replica identity full;
alter table public.chimborazo_chat_messages replica identity full;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'chimborazo_locations'
  ) then
    alter publication supabase_realtime add table public.chimborazo_locations;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'chimborazo_fall_alerts'
  ) then
    alter publication supabase_realtime add table public.chimborazo_fall_alerts;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'chimborazo_chat_messages'
  ) then
    alter publication supabase_realtime add table public.chimborazo_chat_messages;
  end if;
end $$;