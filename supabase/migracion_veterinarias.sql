-- ============================================================
-- PetCard: 2da entidad maestra (veterinarias) + relación
-- de la entidad transaccional (eventos) con ella.
--
-- Ejecutar en Supabase → SQL Editor (una sola vez).
-- ============================================================

-- 1) Nueva entidad maestra: veterinarias (una por usuario)
create table if not exists public.veterinarias (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  nombre     text not null,
  telefono   text,
  direccion  text,
  notas      text,
  created_at timestamptz not null default now()
);

-- 2) Relación: cada evento puede quedar asociado a una veterinaria
--    (transaccional relacionada con las DOS maestras:
--     mascotas.mascota_id y veterinarias.veterinaria_id)
alter table public.eventos
  add column if not exists veterinaria_id bigint
  references public.veterinarias (id) on delete set null;

-- 3) Row Level Security: cada usuario solo ve/modifica sus filas
alter table public.veterinarias enable row level security;

drop policy if exists "usuarios ven sus veterinarias" on public.veterinarias;
create policy "usuarios ven sus veterinarias"
  on public.veterinarias for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 3.1) Reforzar las políticas de eventos: tanto la mascota como la
--      veterinaria (si se indica) deben pertenecer al usuario autenticado.
--      Se recrean aquí porque `veterinarias` ya existe en este punto.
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
    and (
      veterinaria_id is null
      or exists (
        select 1
        from public.veterinarias v
        where v.id = veterinaria_id
          and v.user_id = auth.uid()
      )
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
    and (
      veterinaria_id is null
      or exists (
        select 1
        from public.veterinarias v
        where v.id = veterinaria_id
          and v.user_id = auth.uid()
      )
    )
  );

-- 4) Verificación rápida
select id, nombre from public.veterinarias order by nombre;
select id, titulo, mascota_id, veterinaria_id from public.eventos order by fecha;
