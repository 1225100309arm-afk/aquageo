-- =====================================================================
--  AquaGeo · Esquema de base de datos para Supabase (PostgreSQL)
--  Cómo usarlo: Supabase > SQL Editor > New query > pega TODO > Run.
--  Se puede volver a ejecutar: borra y crea de nuevo las funciones/políticas.
-- =====================================================================

create extension if not exists pgcrypto;

-- ------------------------------------------------------------- tipos
do $$ begin
  create type rol_usuario as enum ('cliente', 'admin');
exception when duplicate_object then null; end $$;
do $$ begin
  create type tipo_zona as enum ('urbana', 'colonia', 'comunidad', 'rancheria');
exception when duplicate_object then null; end $$;
do $$ begin
  create type tipo_solicitud as enum ('pipa', 'toma', 'reconexion');
exception when duplicate_object then null; end $$;
do $$ begin
  create type estado_solicitud as enum
    ('pendiente_revision', 'info_requerida', 'aprobada', 'rechazada', 'en_proceso', 'completada');
exception when duplicate_object then null; end $$;
do $$ begin
  create type estado_reporte as enum ('recibido', 'en_atencion', 'atendido');
exception when duplicate_object then null; end $$;
do $$ begin
  create type estado_pago as enum ('pendiente', 'procesando', 'confirmado', 'fallido');
exception when duplicate_object then null; end $$;
do $$ begin
  create type estado_transferencia as enum ('pendiente', 'procesando', 'completada', 'fallida');
exception when duplicate_object then null; end $$;

-- ------------------------------------------------------------- folios
create sequence if not exists folio_solicitud start 1001;
create sequence if not exists folio_reporte start 3001;
create sequence if not exists folio_pago start 208001;
create sequence if not exists folio_transferencia start 500001;

-- ------------------------------------------------------------- tablas
create table if not exists zonas (
  id          uuid primary key default gen_random_uuid(),
  municipio   text not null check (length(trim(municipio)) between 2 and 60),
  tipo        tipo_zona not null,
  nombre      text not null check (length(trim(nombre)) between 2 and 80),
  lat         double precision not null check (lat between -90 and 90),
  lng         double precision not null check (lng between -180 and 180),
  activa      boolean not null default true,
  creado_en   timestamptz not null default now(),
  unique (municipio, tipo, nombre)
);

create table if not exists perfiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  contrato    text not null unique check (contrato ~ '^[0-9]{5,10}$'),
  familia     text not null check (length(trim(familia)) between 2 and 80),
  telefono    text check (telefono is null or telefono ~ '^[0-9]{10}$'),
  rol         rol_usuario not null default 'cliente',
  zona_id     uuid references zonas (id),
  pin_hash    text,
  creado_en   timestamptz not null default now()
);

create table if not exists facturas (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null references perfiles (id) on delete cascade,
  periodo     text not null,
  consumo_m3  numeric(10,2) not null default 0 check (consumo_m3 >= 0),
  monto       numeric(10,2) not null check (monto > 0),
  vence       date not null default (current_date + 15),
  pagada      boolean not null default false,
  pago_id     uuid,
  creado_en   timestamptz not null default now()
);

create table if not exists metodos_pago (
  id              uuid primary key default gen_random_uuid(),
  usuario_id      uuid not null references perfiles (id) on delete cascade,
  marca           text not null,
  ultimos4        text not null check (ultimos4 ~ '^[0-9]{4}$'),
  token_pasarela  text,              -- lo devuelve la pasarela; NUNCA el número completo
  creado_en       timestamptz not null default now()
);

create table if not exists pagos (
  id                  uuid primary key default gen_random_uuid(),
  usuario_id          uuid not null references perfiles (id) on delete cascade,
  folio               text not null unique default ('AGP-' || nextval('folio_pago')),
  monto               numeric(10,2) not null check (monto > 0),
  metodo              text not null,              -- 'tarjeta' | 'caja'
  descripcion_metodo  text not null,
  estado              estado_pago not null default 'pendiente',
  clave_idempotencia  text not null unique,
  referencia_pasarela text,
  intentos            int not null default 0,
  error               text,
  creado_en           timestamptz not null default now(),
  confirmado_en       timestamptz
);

create table if not exists transferencias (
  id                  uuid primary key default gen_random_uuid(),
  usuario_id          uuid not null references perfiles (id) on delete cascade,
  folio               text not null unique default ('AGT-' || nextval('folio_transferencia')),
  monto               numeric(12,2) not null check (monto > 0 and monto <= 50000),
  clabe_destino       text not null check (clabe_destino ~ '^[0-9]{18}$'),
  beneficiario        text not null check (length(trim(beneficiario)) between 3 and 80),
  concepto            text not null check (length(trim(concepto)) between 3 and 40),
  estado              estado_transferencia not null default 'pendiente',
  clave_idempotencia  text not null unique,
  referencia          text,
  sello               text,                       -- huella SHA-256 del comprobante
  error               text,
  creado_en           timestamptz not null default now(),
  actualizado_en      timestamptz not null default now()
);

create table if not exists solicitudes (
  id                 uuid primary key default gen_random_uuid(),
  usuario_id         uuid not null references perfiles (id) on delete cascade,
  folio              text not null unique default ('SOL-' || nextval('folio_solicitud')),
  tipo               tipo_solicitud not null,
  direccion          text not null check (length(trim(direccion)) between 5 and 160),
  notas              text not null default '' check (length(notas) <= 500),
  lat                double precision,
  lng                double precision,
  estado             estado_solicitud not null default 'pendiente_revision',
  comentario_admin   text,
  respuesta_usuario  text,
  revisado_por       uuid references perfiles (id),
  revisado_en        timestamptz,
  creado_en          timestamptz not null default now(),
  actualizado_en     timestamptz not null default now()
);

create table if not exists reportes (
  id              uuid primary key default gen_random_uuid(),
  usuario_id      uuid not null references perfiles (id) on delete cascade,
  folio           text not null unique default ('REP-' || nextval('folio_reporte')),
  descripcion     text not null check (length(trim(descripcion)) between 5 and 500),
  lat             double precision not null,
  lng             double precision not null,
  precision_m     double precision,
  zona_id         uuid references zonas (id),
  estado          estado_reporte not null default 'recibido',
  nota_admin      text,
  creado_en       timestamptz not null default now(),
  actualizado_en  timestamptz not null default now()
);

create table if not exists reporte_fotos (
  id          uuid primary key default gen_random_uuid(),
  reporte_id  uuid not null references reportes (id) on delete cascade,
  ruta        text not null,              -- ruta dentro del bucket "evidencias"
  creado_en   timestamptz not null default now()
);

create table if not exists notificaciones (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null references perfiles (id) on delete cascade,
  tipo        text not null,              -- solicitud | reporte | pago | transferencia | aviso
  titulo      text not null,
  cuerpo      text not null default '',
  leida       boolean not null default false,
  datos       jsonb not null default '{}'::jsonb,
  creado_en   timestamptz not null default now()
);

create table if not exists bitacora (
  id          bigserial primary key,
  usuario_id  uuid,
  accion      text not null,
  tabla       text not null,
  registro_id text,
  detalle     jsonb not null default '{}'::jsonb,
  creado_en   timestamptz not null default now()
);

create index if not exists idx_facturas_usuario on facturas (usuario_id, pagada);
create index if not exists idx_pagos_usuario on pagos (usuario_id, creado_en desc);
create index if not exists idx_transf_usuario on transferencias (usuario_id, creado_en desc);
create index if not exists idx_solicitudes_estado on solicitudes (estado, creado_en desc);
create index if not exists idx_reportes_estado on reportes (estado, creado_en desc);
create index if not exists idx_notif_usuario on notificaciones (usuario_id, leida, creado_en desc);

-- ------------------------------------------------------------- ayudantes
create or replace function es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from perfiles where id = auth.uid() and rol = 'admin');
$$;

create or replace function notificar(p_usuario uuid, p_tipo text, p_titulo text, p_cuerpo text, p_datos jsonb default '{}'::jsonb)
returns void language sql security definer set search_path = public as $$
  insert into notificaciones (usuario_id, tipo, titulo, cuerpo, datos)
  values (p_usuario, p_tipo, p_titulo, p_cuerpo, coalesce(p_datos, '{}'::jsonb));
$$;
revoke execute on function notificar(uuid, text, text, text, jsonb) from public, anon, authenticated;

-- Perfil automático al registrarse (los datos vienen en raw_user_meta_data).
create or replace function crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_zona uuid;
begin
  begin
    v_zona := nullif(new.raw_user_meta_data ->> 'zona_id', '')::uuid;
  exception when others then v_zona := null;
  end;
  insert into perfiles (id, contrato, familia, telefono, zona_id)
  values (
    new.id,
    new.raw_user_meta_data ->> 'contrato',
    coalesce(nullif(new.raw_user_meta_data ->> 'familia', ''), 'Sin nombre'),
    nullif(new.raw_user_meta_data ->> 'telefono', ''),
    v_zona
  );
  -- Cuota de contratación inicial.
  insert into facturas (usuario_id, periodo, monto) values (new.id, 'Cuota de contratación', 150.00);
  perform notificar(new.id, 'aviso', 'Bienvenido a AquaGeo', 'Tu cuenta quedó registrada.');
  return new;
end $$;

drop trigger if exists al_crear_usuario on auth.users;
create trigger al_crear_usuario after insert on auth.users
  for each row execute function crear_perfil();

-- Bitácora genérica.
create or replace function registrar_bitacora() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into bitacora (usuario_id, accion, tabla, registro_id, detalle)
  values (
    auth.uid(),
    lower(tg_op),
    tg_table_name,
    coalesce(new.id::text, old.id::text),
    case when tg_op = 'UPDATE' and to_jsonb(new) ? 'estado'
         then jsonb_build_object('antes', to_jsonb(old) ->> 'estado', 'despues', to_jsonb(new) ->> 'estado')
         else '{}'::jsonb end
  );
  return coalesce(new, old);
end $$;

do $$ declare t text; begin
  foreach t in array array['solicitudes','reportes','pagos','transferencias','zonas','facturas'] loop
    execute format('drop trigger if exists bitacora_%1$s on %1$s', t);
    execute format('create trigger bitacora_%1$s after insert or update or delete on %1$s
                    for each row execute function registrar_bitacora()', t);
  end loop;
end $$;

-- Sello de tiempo de actualización.
create or replace function tocar_actualizado() returns trigger language plpgsql as $$
begin new.actualizado_en := now(); return new; end $$;
drop trigger if exists tocar_solicitudes on solicitudes;
create trigger tocar_solicitudes before update on solicitudes for each row execute function tocar_actualizado();
drop trigger if exists tocar_reportes on reportes;
create trigger tocar_reportes before update on reportes for each row execute function tocar_actualizado();
drop trigger if exists tocar_transferencias on transferencias;
create trigger tocar_transferencias before update on transferencias for each row execute function tocar_actualizado();

-- Notificación automática cuando cambia una solicitud o un reporte.
create or replace function avisar_cambio_solicitud() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_titulo text;
begin
  if tg_op = 'INSERT' then
    perform notificar(new.usuario_id, 'solicitud', 'Solicitud ' || new.folio || ' recibida',
                      'Quedó pendiente de revisión por un administrador.', jsonb_build_object('id', new.id));
    return new;
  end if;
  if new.estado is distinct from old.estado then
    v_titulo := case new.estado
      when 'aprobada'           then 'Solicitud ' || new.folio || ' aprobada'
      when 'rechazada'          then 'Solicitud ' || new.folio || ' rechazada'
      when 'info_requerida'     then 'Se necesita información para ' || new.folio
      when 'en_proceso'         then 'Solicitud ' || new.folio || ' en proceso'
      when 'completada'         then 'Solicitud ' || new.folio || ' completada'
      else 'Solicitud ' || new.folio || ' en revisión' end;
    perform notificar(new.usuario_id, 'solicitud', v_titulo, coalesce(new.comentario_admin, ''),
                      jsonb_build_object('id', new.id, 'estado', new.estado));
  end if;
  return new;
end $$;
drop trigger if exists avisar_solicitud on solicitudes;
create trigger avisar_solicitud after insert or update on solicitudes
  for each row execute function avisar_cambio_solicitud();

create or replace function avisar_cambio_reporte() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    perform notificar(new.usuario_id, 'reporte', 'Reporte ' || new.folio || ' recibido',
                      'Una cuadrilla lo revisará pronto.', jsonb_build_object('id', new.id));
  elsif new.estado is distinct from old.estado then
    perform notificar(new.usuario_id, 'reporte',
      case new.estado when 'en_atencion' then 'Tu reporte ' || new.folio || ' está en atención'
                      else 'Tu reporte ' || new.folio || ' fue atendido' end,
      coalesce(new.nota_admin, ''), jsonb_build_object('id', new.id, 'estado', new.estado));
  end if;
  return new;
end $$;
drop trigger if exists avisar_reporte on reportes;
create trigger avisar_reporte after insert or update on reportes
  for each row execute function avisar_cambio_reporte();

-- Validación de CLABE (18 dígitos con dígito verificador, Banxico).
create or replace function clabe_valida(p text) returns boolean language plpgsql immutable as $$
declare pesos int[] := array[3,7,1,3,7,1,3,7,1,3,7,1,3,7,1,3,7]; s int := 0; i int;
begin
  if p !~ '^[0-9]{18}$' then return false; end if;
  for i in 1..17 loop
    s := s + ((substr(p, i, 1)::int * pesos[i]) % 10);
  end loop;
  return ((10 - (s % 10)) % 10) = substr(p, 18, 1)::int;
end $$;

-- ------------------------------------------------------------- RPC: PIN
create or replace function establecer_pin(p_pin text) returns void
language plpgsql security definer set search_path = public, extensions as $$
begin
  if p_pin !~ '^[0-9]{4}$' then raise exception 'El PIN debe tener 4 dígitos'; end if;
  update perfiles set pin_hash = crypt(p_pin, gen_salt('bf')) where id = auth.uid();
end $$;

create or replace function verificar_pin(p_pin text) returns boolean
language sql stable security definer set search_path = public, extensions as $$
  select coalesce((select pin_hash = crypt(p_pin, pin_hash) from perfiles where id = auth.uid()), false);
$$;

-- ------------------------------------------------------------- RPC: solicitudes
create or replace function revisar_solicitud(p_id uuid, p_estado estado_solicitud, p_comentario text)
returns solicitudes language plpgsql security definer set search_path = public as $$
declare r solicitudes;
begin
  if not es_admin() then raise exception 'Solo un administrador puede revisar solicitudes'; end if;
  if p_estado = 'pendiente_revision' then raise exception 'Estado no permitido'; end if;
  if p_estado in ('rechazada', 'info_requerida') and coalesce(trim(p_comentario), '') = '' then
    raise exception 'Escribe un comentario para el usuario';
  end if;
  update solicitudes
     set estado = p_estado, comentario_admin = nullif(trim(p_comentario), ''),
         revisado_por = auth.uid(), revisado_en = now()
   where id = p_id
   returning * into r;
  if r.id is null then raise exception 'La solicitud no existe'; end if;
  return r;
end $$;

create or replace function responder_solicitud(p_id uuid, p_respuesta text)
returns solicitudes language plpgsql security definer set search_path = public as $$
declare r solicitudes;
begin
  if coalesce(trim(p_respuesta), '') = '' then raise exception 'Escribe la información solicitada'; end if;
  update solicitudes
     set respuesta_usuario = trim(p_respuesta), estado = 'pendiente_revision'
   where id = p_id and usuario_id = auth.uid() and estado = 'info_requerida'
   returning * into r;
  if r.id is null then raise exception 'Esta solicitud no espera información'; end if;
  return r;
end $$;

-- ------------------------------------------------------------- RPC: pagos
-- 1) Crea (o recupera) el intento. El monto lo calcula el SERVIDOR, nunca la app.
create or replace function crear_intento_pago(p_clave text, p_descripcion_metodo text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos; v_monto numeric(10,2);
begin
  select * into r from pagos where clave_idempotencia = p_clave;
  if r.id is not null then
    if r.usuario_id <> auth.uid() then raise exception 'Clave inválida'; end if;
    return r;                                   -- mismo intento: no se duplica
  end if;
  if exists (select 1 from pagos where usuario_id = auth.uid() and estado in ('pendiente','procesando')
             and creado_en > now() - interval '2 minutes') then
    raise exception 'Ya hay un pago en curso. Espera un momento.';
  end if;
  select coalesce(sum(monto), 0) into v_monto from facturas where usuario_id = auth.uid() and not pagada;
  if v_monto <= 0 then raise exception 'No tienes saldo pendiente'; end if;
  insert into pagos (usuario_id, monto, metodo, descripcion_metodo, clave_idempotencia, estado)
  values (auth.uid(), v_monto, 'tarjeta', p_descripcion_metodo, p_clave, 'procesando')
  returning * into r;
  return r;
end $$;

-- 2) Confirmación. EN PRODUCCIÓN la llama el webhook de la pasarela (Edge Function con
--    service_role) después de verificar la firma; en modo sandbox la llama la app.
create or replace function confirmar_pago(p_pago uuid, p_referencia text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos;
begin
  select * into r from pagos where id = p_pago for update;
  if r.id is null or (r.usuario_id <> auth.uid() and not es_admin()) then raise exception 'Pago no encontrado'; end if;
  if r.estado = 'confirmado' then return r; end if;      -- idempotente
  update pagos set estado = 'confirmado', referencia_pasarela = p_referencia, confirmado_en = now(),
                   intentos = intentos + 1, error = null
   where id = p_pago returning * into r;
  update facturas set pagada = true, pago_id = r.id where usuario_id = r.usuario_id and not pagada;
  perform notificar(r.usuario_id, 'pago', 'Pago ' || r.folio || ' confirmado',
                    'Recibimos $' || to_char(r.monto, 'FM999,999,990.00') || '. Gracias.',
                    jsonb_build_object('id', r.id));
  return r;
end $$;

create or replace function marcar_pago_fallido(p_pago uuid, p_error text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos;
begin
  update pagos set estado = 'fallido', error = left(p_error, 200), intentos = intentos + 1
   where id = p_pago and usuario_id = auth.uid() and estado <> 'confirmado'
   returning * into r;
  return r;
end $$;

create or replace function registrar_pago_caja(p_usuario uuid)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos; v_monto numeric(10,2);
begin
  if not es_admin() then raise exception 'Solo un administrador'; end if;
  select coalesce(sum(monto), 0) into v_monto from facturas where usuario_id = p_usuario and not pagada;
  if v_monto <= 0 then raise exception 'El cliente no tiene adeudo'; end if;
  insert into pagos (usuario_id, monto, metodo, descripcion_metodo, clave_idempotencia, estado,
                     referencia_pasarela, confirmado_en)
  values (p_usuario, v_monto, 'caja', 'Efectivo en caja', 'caja-' || gen_random_uuid(), 'confirmado',
          'CAJA', now())
  returning * into r;
  update facturas set pagada = true, pago_id = r.id where usuario_id = p_usuario and not pagada;
  perform notificar(p_usuario, 'pago', 'Pago ' || r.folio || ' registrado en caja', '', jsonb_build_object('id', r.id));
  return r;
end $$;

create or replace function generar_factura(p_usuario uuid, p_periodo text, p_consumo numeric, p_monto numeric)
returns facturas language plpgsql security definer set search_path = public as $$
declare r facturas;
begin
  if not es_admin() then raise exception 'Solo un administrador'; end if;
  insert into facturas (usuario_id, periodo, consumo_m3, monto) values (p_usuario, p_periodo, p_consumo, p_monto)
  returning * into r;
  perform notificar(p_usuario, 'pago', 'Nuevo recibo: ' || p_periodo,
                    'Total $' || to_char(p_monto, 'FM999,999,990.00'), jsonb_build_object('id', r.id));
  return r;
end $$;

-- ------------------------------------------------------------- RPC: transferencias
create or replace function crear_transferencia(p_clave text, p_monto numeric, p_clabe text,
                                               p_beneficiario text, p_concepto text)
returns transferencias language plpgsql security definer set search_path = public, extensions as $$
declare r transferencias;
begin
  select * into r from transferencias where clave_idempotencia = p_clave;
  if r.id is not null then
    if r.usuario_id <> auth.uid() then raise exception 'Clave inválida'; end if;
    return r;
  end if;
  if not clabe_valida(p_clabe) then raise exception 'La CLABE no es válida'; end if;
  if p_monto <= 0 or p_monto > 50000 then raise exception 'El monto debe ser de $0.01 a $50,000.00'; end if;
  insert into transferencias (usuario_id, monto, clabe_destino, beneficiario, concepto, clave_idempotencia, estado)
  values (auth.uid(), round(p_monto, 2), p_clabe, trim(p_beneficiario), trim(p_concepto), p_clave, 'procesando')
  returning * into r;
  update transferencias
     set sello = encode(digest(r.folio || '|' || r.monto || '|' || r.clabe_destino || '|' || r.creado_en, 'sha256'), 'hex')
   where id = r.id returning * into r;
  return r;
end $$;

create or replace function completar_transferencia(p_id uuid, p_referencia text, p_ok boolean, p_error text default null)
returns transferencias language plpgsql security definer set search_path = public as $$
declare r transferencias;
begin
  update transferencias
     set estado = case when p_ok then 'completada'::estado_transferencia else 'fallida'::estado_transferencia end,
         referencia = p_referencia, error = case when p_ok then null else left(p_error, 200) end
   where id = p_id and (usuario_id = auth.uid() or es_admin()) and estado in ('pendiente','procesando')
   returning * into r;
  if r.id is null then select * into r from transferencias where id = p_id and (usuario_id = auth.uid() or es_admin()); end if;
  if r.id is not null and r.estado in ('completada','fallida') then
    perform notificar(r.usuario_id, 'transferencia',
      case r.estado when 'completada' then 'Transferencia ' || r.folio || ' completada'
                    else 'Transferencia ' || r.folio || ' no se pudo completar' end,
      '', jsonb_build_object('id', r.id));
  end if;
  return r;
end $$;

-- ------------------------------------------------------------- RPC: administración
create or replace function enviar_aviso(p_titulo text, p_cuerpo text, p_zona uuid default null)
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not es_admin() then raise exception 'Solo un administrador'; end if;
  insert into notificaciones (usuario_id, tipo, titulo, cuerpo)
  select id, 'aviso', trim(p_titulo), coalesce(p_cuerpo, '') from perfiles
   where rol = 'cliente' and (p_zona is null or zona_id = p_zona);
  get diagnostics n = row_count;
  return n;
end $$;

create or replace function resumen_admin() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not es_admin() then raise exception 'Solo un administrador'; end if;
  return jsonb_build_object(
    'clientes',            (select count(*) from perfiles where rol = 'cliente'),
    'con_adeudo',          (select count(distinct f.usuario_id) from facturas f join perfiles p on p.id = f.usuario_id
                             where not f.pagada and p.rol = 'cliente'),
    'por_cobrar',          (select coalesce(sum(f.monto), 0) from facturas f join perfiles p on p.id = f.usuario_id
                             where not f.pagada and p.rol = 'cliente'),
    'recaudado',           (select coalesce(sum(monto), 0) from pagos where estado = 'confirmado'),
    'pagos',               (select count(*) from pagos where estado = 'confirmado'),
    'solicitudes_revision',(select count(*) from solicitudes where estado = 'pendiente_revision'),
    'reportes_abiertos',   (select count(*) from reportes where estado <> 'atendido'),
    'transferencias',      (select count(*) from transferencias)
  );
end $$;

-- ------------------------------------------------------------- Seguridad (RLS)
alter table zonas          enable row level security;
alter table perfiles       enable row level security;
alter table facturas       enable row level security;
alter table metodos_pago   enable row level security;
alter table pagos          enable row level security;
alter table transferencias enable row level security;
alter table solicitudes    enable row level security;
alter table reportes       enable row level security;
alter table reporte_fotos  enable row level security;
alter table notificaciones enable row level security;
alter table bitacora       enable row level security;

do $$ declare p record; begin
  for p in select policyname, tablename from pg_policies where schemaname = 'public' loop
    execute format('drop policy if exists %I on %I', p.policyname, p.tablename);
  end loop;
end $$;

-- Zonas: cualquiera las ve (se eligen al registrarse); solo admin las edita.
create policy zonas_ver on zonas for select using (true);
create policy zonas_admin on zonas for all to authenticated using (es_admin()) with check (es_admin());

-- Perfiles: cada quien el suyo; admin todos. El rol NO se puede cambiar desde la app.
create policy perfiles_ver on perfiles for select to authenticated using (id = auth.uid() or es_admin());
create policy perfiles_editar on perfiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
revoke update on perfiles from authenticated, anon;
grant update (familia, telefono, zona_id) on perfiles to authenticated;

create policy facturas_ver on facturas for select to authenticated using (usuario_id = auth.uid() or es_admin());

create policy metodos_ver on metodos_pago for select to authenticated using (usuario_id = auth.uid());
create policy metodos_alta on metodos_pago for insert to authenticated with check (usuario_id = auth.uid());
create policy metodos_baja on metodos_pago for delete to authenticated using (usuario_id = auth.uid());

create policy pagos_ver on pagos for select to authenticated using (usuario_id = auth.uid() or es_admin());
create policy transf_ver on transferencias for select to authenticated using (usuario_id = auth.uid() or es_admin());

create policy solicitudes_ver on solicitudes for select to authenticated using (usuario_id = auth.uid() or es_admin());
create policy solicitudes_alta on solicitudes for insert to authenticated
  with check (usuario_id = auth.uid() and estado = 'pendiente_revision' and comentario_admin is null);

create policy reportes_ver on reportes for select to authenticated using (usuario_id = auth.uid() or es_admin());
create policy reportes_alta on reportes for insert to authenticated
  with check (usuario_id = auth.uid() and estado = 'recibido');
create policy reportes_admin on reportes for update to authenticated using (es_admin()) with check (es_admin());

create policy fotos_ver on reporte_fotos for select to authenticated using (
  es_admin() or exists (select 1 from reportes r where r.id = reporte_id and r.usuario_id = auth.uid()));
create policy fotos_alta on reporte_fotos for insert to authenticated with check (
  exists (select 1 from reportes r where r.id = reporte_id and r.usuario_id = auth.uid())
  and ruta like auth.uid()::text || '/%');

create policy notif_ver on notificaciones for select to authenticated using (usuario_id = auth.uid());
create policy notif_leer on notificaciones for update to authenticated using (usuario_id = auth.uid()) with check (usuario_id = auth.uid());
revoke update on notificaciones from authenticated, anon;
grant update (leida) on notificaciones to authenticated;

create policy bitacora_ver on bitacora for select to authenticated using (es_admin());

-- ------------------------------------------------------------- Almacenamiento de fotos
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('evidencias', 'evidencias', false, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do update set public = false, file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png'];

drop policy if exists evidencias_subir on storage.objects;
drop policy if exists evidencias_ver on storage.objects;
create policy evidencias_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'evidencias' and (storage.foldername(name))[1] = auth.uid()::text);
create policy evidencias_ver on storage.objects for select to authenticated
  using (bucket_id = 'evidencias' and ((storage.foldername(name))[1] = auth.uid()::text or es_admin()));

-- ------------------------------------------------------------- Tiempo real
do $$ begin
  alter publication supabase_realtime add table notificaciones;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table solicitudes;
exception when duplicate_object then null; end $$;

-- ------------------------------------------------------------- Zonas iniciales
-- Coordenadas APROXIMADAS: el administrador puede ajustarlas desde la app.
insert into zonas (municipio, tipo, nombre, lat, lng) values
  ('Dolores Hidalgo', 'urbana',    'Zona Centro',               21.1561, -100.9317),
  ('Dolores Hidalgo', 'colonia',   'Héroes de San Cristóbal',   21.1625, -100.9395),
  ('Dolores Hidalgo', 'colonia',   'Lázaro Cárdenas',           21.1489, -100.9250),
  ('Dolores Hidalgo', 'colonia',   'La Providencia',            21.1660, -100.9230),
  ('Dolores Hidalgo', 'colonia',   'Nuevo Milenio',             21.1430, -100.9405),
  ('Dolores Hidalgo', 'colonia',   'Universidad',               21.1700, -100.9350),
  ('Dolores Hidalgo', 'comunidad', 'Río Laja',                  21.1840, -100.9620),
  ('Dolores Hidalgo', 'comunidad', 'Jamaica (San Miguel de Jamaica)', 21.0970, -100.9500),
  ('Dolores Hidalgo', 'comunidad', 'Colonia Padre Hidalgo',     21.1350, -100.9000),
  ('Dolores Hidalgo', 'comunidad', 'Tequisquiapan',             21.1950, -100.9850),
  ('Dolores Hidalgo', 'rancheria', 'Soledad Nueva',             21.2200, -100.9100),
  ('Dolores Hidalgo', 'rancheria', 'La Sabana',                 21.0800, -100.9900),
  ('Dolores Hidalgo', 'rancheria', 'San Diego del Llanito',     21.2400, -100.8800),
  ('San Miguel de Allende', 'urbana',    'Zona Centro',               20.9144, -100.7452),
  ('San Miguel de Allende', 'colonia',   'Guadalupe',                 20.9205, -100.7480),
  ('San Miguel de Allende', 'colonia',   'Allende (Caserío de Allende)', 20.9080, -100.7330),
  ('San Miguel de Allende', 'colonia',   'Mexiquito',                 20.9175, -100.7395),
  ('San Miguel de Allende', 'colonia',   'Balcones',                  20.9230, -100.7370),
  ('San Miguel de Allende', 'colonia',   'Aurora',                    20.9250, -100.7430),
  ('San Miguel de Allende', 'comunidad', 'Los Rodríguez',             20.9900, -100.7200),
  ('San Miguel de Allende', 'comunidad', 'Corral de Piedras de Arriba', 20.8700, -100.6600),
  ('San Miguel de Allende', 'comunidad', 'La Cieneguita',             20.8800, -100.7700),
  ('San Miguel de Allende', 'rancheria', 'Puerto de Nieto',           20.8300, -100.6000),
  ('San Miguel de Allende', 'rancheria', 'Clavellinas',               20.9600, -100.6200),
  ('San Miguel de Allende', 'rancheria', 'Palo Colorado',             20.8500, -100.8200)
on conflict (municipio, tipo, nombre) do nothing;
