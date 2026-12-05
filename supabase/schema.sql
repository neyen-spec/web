-- Trivia de la cena: base de datos.
-- Pega todo este archivo en Supabase → SQL Editor → New query → Run.
-- Se puede volver a ejecutar sin perder datos.
--
-- Tablas:
--   salas         → cada mesa de juego (código de 4 letras); "empezada" se activa al pulsar Empezar
--   participantes → quién está en cada mesa
--   votos         → lo que votó cada participante en cada pregunta
--   resultados    → la cena ganadora de cada partida y lo que ganó en cada pregunta, por ejemplo:
--                   [{"pregunta":"¿Qué se nos antoja más?","eleccion":"Sushi del Gohan","votos":[2,1]}, ...]

create table if not exists public.salas (
  codigo     text primary key check (codigo ~ '^[A-Z]{4}$'),
  empezada   boolean not null default false,
  creada_en  timestamptz not null default now()
);

create table if not exists public.participantes (
  id         uuid primary key default gen_random_uuid(),
  sala       text not null references public.salas(codigo) on delete cascade,
  nombre     text not null check (char_length(trim(nombre)) between 1 and 20),
  creado_en  timestamptz not null default now()
);

create table if not exists public.votos (
  sala          text not null references public.salas(codigo) on delete cascade,
  participante  uuid not null references public.participantes(id) on delete cascade,
  pregunta      int  not null check (pregunta between 0 and 49),
  eleccion      int  not null check (eleccion in (0, 1)),
  creado_en     timestamptz not null default now(),
  primary key (participante, pregunta)          -- un voto por persona y pregunta
);

create table if not exists public.resultados (
  id          bigint generated always as identity primary key,
  cena        text  not null check (cena in
                ('pizza','tacos','sushi','barrosluco','completo','milanesa','hamburguesa','pasta','ramen','ensalada','pollo','empanadas','wok')),
  respuestas  jsonb not null default '[]'::jsonb
                check (jsonb_typeof(respuestas) = 'array' and jsonb_array_length(respuestas) <= 50),
  creada_en   timestamptz not null default now()
);
alter table public.resultados add column if not exists sala text;
alter table public.resultados add column if not exists participantes int;

create index if not exists participantes_sala on public.participantes(sala);
create index if not exists votos_sala on public.votos(sala);

-- Seguridad (RLS): la web puede leer y añadir, pero no borrar ni cambiar votos.
alter table public.salas         enable row level security;
alter table public.participantes enable row level security;
alter table public.votos         enable row level security;
alter table public.resultados    enable row level security;

drop policy if exists "leer salas" on public.salas;
create policy "leer salas" on public.salas for select to anon, authenticated using (true);
drop policy if exists "crear sala" on public.salas;
create policy "crear sala" on public.salas for insert to anon, authenticated with check (not empezada);
-- Solo se puede cambiar la columna "empezada", y solo para empezar (no para volver atrás).
drop policy if exists "empezar sala" on public.salas;
create policy "empezar sala" on public.salas for update to anon, authenticated using (true) with check (empezada);
revoke update on public.salas from anon, authenticated;
grant update (empezada) on public.salas to anon, authenticated;

drop policy if exists "leer participantes" on public.participantes;
create policy "leer participantes" on public.participantes for select to anon, authenticated using (true);
-- Solo se puede entrar a una mesa que todavía no ha empezado.
drop policy if exists "unirse a sala" on public.participantes;
create policy "unirse a sala" on public.participantes for insert to anon, authenticated
  with check (exists (select 1 from public.salas s where s.codigo = participantes.sala and not s.empezada));

drop policy if exists "leer votos" on public.votos;
create policy "leer votos" on public.votos for select to anon, authenticated using (true);
-- Solo votan participantes de esa mesa, y solo cuando la mesa ya empezó.
drop policy if exists "votar" on public.votos;
create policy "votar" on public.votos for insert to anon, authenticated
  with check (exists (select 1 from public.participantes p join public.salas s on s.codigo = p.sala
                      where p.id = votos.participante and p.sala = votos.sala and s.empezada));

drop policy if exists "leer resultados" on public.resultados;
create policy "leer resultados" on public.resultados for select to anon, authenticated using (true);
drop policy if exists "guardar resultado" on public.resultados;
create policy "guardar resultado" on public.resultados for insert to anon, authenticated with check (true);

-- Vista para ver en Supabase lo que ganó cada pregunta (Table Editor → votos_por_pregunta).
create or replace view public.votos_por_pregunta
with (security_invoker = true) as
select r->>'pregunta' as pregunta,
       r->>'eleccion' as eleccion,
       count(*)       as partidas
from public.resultados, jsonb_array_elements(respuestas) as r
group by 1, 2
order by 1, 3 desc;

-- Personaje que eligió cada participante (dibujos propios de la web).
alter table public.participantes add column if not exists personaje text not null default 'mono';
alter table public.participantes drop constraint if exists participantes_personaje_check;
alter table public.participantes add constraint participantes_personaje_check
  check (personaje in ('mono','dino','perrito','pajaro','hamster','ninja','robot'));

-- Cuántos van a jugar: la trivia empieza sola cuando se unen todos.
alter table public.salas add column if not exists esperados int check (esperados between 2 and 20);
-- Una mesa no admite más participantes de los esperados.
drop policy if exists "unirse a sala" on public.participantes;
create policy "unirse a sala" on public.participantes for insert to anon, authenticated
  with check (exists (select 1 from public.salas s
                      where s.codigo = participantes.sala and not s.empezada
                        and (s.esperados is null or
                             (select count(*) from public.participantes p where p.sala = s.codigo) < s.esperados)));

-- Permisos para la web (clave "anon"). Necesarios si el proyecto se creó sin
-- "Grant API access to new tables automatically". Las reglas RLS de arriba siguen mandando.
grant usage on schema public to anon, authenticated;
grant select, insert on public.salas, public.participantes, public.votos, public.resultados to anon, authenticated;
grant update (empezada) on public.salas to anon, authenticated;
grant select on public.votos_por_pregunta to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;
