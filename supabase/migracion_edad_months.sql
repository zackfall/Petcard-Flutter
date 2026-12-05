-- ============================================================
-- PetCard: edad interna en meses (`age_months`) + restricciones
-- de integridad para edad y peso.
--
-- Ejecutar una vez en Supabase → SQL Editor.
-- No borra `fecha_nacimiento`: esa columna se conserva como dato
-- histórico para no perder información.
-- ============================================================

-- 1) Nueva columna: edad interna en meses (entero).
alter table public.mascotas
  add column if not exists age_months integer;

-- 2) Convertir los datos existentes desde `fecha_nacimiento`:
--    años completos * 12 + meses completos.
--    El mínimo es 1 mes, igual que la validación del formulario.
update public.mascotas
set age_months = greatest(
  1,
  (
    extract(year from age(current_date, fecha_nacimiento))::int * 12
    + extract(month from age(current_date, fecha_nacimiento))::int
  )
)
where age_months is null
  and fecha_nacimiento is not null;

-- 3) Filas sin fecha (no deberían existir): se dejan con la edad mínima.
update public.mascotas
set age_months = 1
where age_months is null;

alter table public.mascotas
  alter column age_months set not null;

-- La app ya no escribe `fecha_nacimiento`; queda como columna legada.
alter table public.mascotas
  alter column fecha_nacimiento drop not null;

-- 4) Restricciones CHECK (idempotentes).
alter table public.mascotas
  drop constraint if exists mascotas_age_months_check;
alter table public.mascotas
  add constraint mascotas_age_months_check check (age_months > 0);

alter table public.mascotas
  drop constraint if exists mascotas_peso_kg_check;
alter table public.mascotas
  add constraint mascotas_peso_kg_check check (peso_kg is null or peso_kg > 0);

-- 5) Verificación rápida.
select id, nombre, age_months, peso_kg
from public.mascotas
order by id;
