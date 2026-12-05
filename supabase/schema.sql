-- PetCard: esquema para Supabase (pegar completo en SQL Editor).
--
-- Idempotente: se puede ejecutar más de una vez sin romper nada.
-- La app escribe/lee SOLO las filas del usuario autenticado (RLS).

-- ---------------------------------------------------------------------------
-- Tablas
-- ---------------------------------------------------------------------------

create table if not exists public.mascotas (
  id               bigint generated always as identity primary key,
  user_id          uuid not null references auth.users (id) on delete cascade,
  nombre           text not null,
  especie          text not null,
  raza             text not null default '',
  -- Edad interna en meses (fuente de verdad de la app).
  age_months       integer not null,
  -- Columna legada: se conserva para no perder información histórica.
  fecha_nacimiento date,
  foto_path        text,
  peso_kg          numeric,
  constraint mascotas_age_months_check check (age_months > 0),
  constraint mascotas_peso_kg_check check (peso_kg is null or peso_kg > 0)
);

create table if not exists public.eventos (
  id            bigint generated always as identity primary key,
  user_id       uuid not null references auth.users (id) on delete cascade,
  mascota_id    bigint not null references public.mascotas (id) on delete cascade,
  -- Nombre del enum de la app: vacuna, desparasitacion, controlVeterinario,
  -- medicacion, bano, otro.
  tipo          text not null,
  titulo        text not null,
  fecha         date not null,
  hora_minutos  integer,          -- minutos desde medianoche; null = sin hora
  lugar         text,
  notas         text,
  proxima       date,
  hecho         boolean not null default false
);

-- ---------------------------------------------------------------------------
-- Índices (filtros por usuario que hace la app en cada consulta)
-- ---------------------------------------------------------------------------

create index if not exists mascotas_user_id_idx on public.mascotas (user_id);
create index if not exists eventos_user_id_idx  on public.eventos (user_id);
create index if not exists eventos_mascota_idx  on public.eventos (mascota_id);

-- ---------------------------------------------------------------------------
-- Row Level Security: cada usuario solo ve/modifica lo suyo
-- ---------------------------------------------------------------------------

alter table public.mascotas enable row level security;
alter table public.eventos  enable row level security;

drop policy if exists "mascotas select" on public.mascotas;
create policy "mascotas select" on public.mascotas
  for select using (auth.uid() = user_id);

drop policy if exists "mascotas insert" on public.mascotas;
create policy "mascotas insert" on public.mascotas
  for insert with check (auth.uid() = user_id);

drop policy if exists "mascotas update" on public.mascotas;
create policy "mascotas update" on public.mascotas
  for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "mascotas delete" on public.mascotas;
create policy "mascotas delete" on public.mascotas
  for delete using (auth.uid() = user_id);

drop policy if exists "eventos select" on public.eventos;
create policy "eventos select" on public.eventos
  for select using (auth.uid() = user_id);

-- La mascota referenciada debe pertenecer al mismo usuario: evita que un
-- cliente malicioso inserte/actualice eventos apuntando a mascotas ajenas.
-- La comprobación de veterinaria_id se añade en migracion_veterinarias.sql
-- (se ejecuta después). Si vuelves a ejecutar schema.sql, vuelve a ejecutar
-- la migración para recuperar esa comprobación.
drop policy if exists "eventos insert" on public.eventos;
create policy "eventos insert" on public.eventos
  for insert with check (
    auth.uid() = user_id
    and exists (
      select 1
      from public.mascotas m
      where m.id = mascota_id
        and m.user_id = auth.uid()
    )
  );

drop policy if exists "eventos update" on public.eventos;
create policy "eventos update" on public.eventos
  for update using (auth.uid() = user_id)
  with check (
    auth.uid() = user_id
    and exists (
      select 1
      from public.mascotas m
      where m.id = mascota_id
        and m.user_id = auth.uid()
    )
  );

drop policy if exists "eventos delete" on public.eventos;
create policy "eventos delete" on public.eventos
  for delete using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Data API: visibilidad de las tablas para el cliente (PostgREST)
--
-- Desde oct-2026 las tablas nuevas NO quedan expuestas al Data API si
-- "Automatically expose new tables" está desmarcado; estos GRANT explícitos
-- las habilitan igual (RLS sigue gobernando quién ve qué fila). Idempotente.
-- ---------------------------------------------------------------------------

grant usage on schema public to anon, authenticated;

grant select, insert, update, delete
  on public.mascotas to anon, authenticated;
grant select, insert, update, delete
  on public.eventos to anon, authenticated;

-- Las columnas identity (id) usan sequences: hace falta USAGE para insertar.
grant usage, select on all sequences in schema public to anon, authenticated;
