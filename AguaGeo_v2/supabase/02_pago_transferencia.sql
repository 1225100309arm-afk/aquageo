-- =====================================================================
--  AquaGeo · Pago por TRANSFERENCIA (SPEI) con comprobante
--  Ejecutar UNA vez después de esquema.sql (se puede repetir sin problema).
-- =====================================================================

-- Cuenta donde el organismo recibe los pagos (una sola fila).
create table if not exists configuracion_pago (
  id            int primary key default 1 check (id = 1),
  banco         text not null check (length(trim(banco)) between 2 and 60),
  beneficiario  text not null check (length(trim(beneficiario)) between 3 and 80),
  clabe         text not null check (clabe_valida(clabe)),
  actualizado_en timestamptz not null default now()
);
alter table configuracion_pago enable row level security;
drop policy if exists config_ver on configuracion_pago;
drop policy if exists config_admin on configuracion_pago;
create policy config_ver on configuracion_pago for select to authenticated using (true);
create policy config_admin on configuracion_pago for all to authenticated using (es_admin()) with check (es_admin());

-- Datos extra del pago por transferencia.
alter table pagos add column if not exists comprobante_ruta text;
alter table pagos add column if not exists referencia_cliente text;

-- El cliente avisa que ya transfirió: queda "pendiente" hasta que el admin lo revise.
create or replace function registrar_pago_transferencia(p_clave text, p_referencia text, p_comprobante text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos; v_monto numeric(10,2);
begin
  select * into r from pagos where clave_idempotencia = p_clave;
  if r.id is not null then
    if r.usuario_id <> auth.uid() then raise exception 'Clave inválida'; end if;
    return r;
  end if;
  if coalesce(p_comprobante, '') not like auth.uid()::text || '/%' then
    raise exception 'Adjunta la foto del comprobante';
  end if;
  if exists (select 1 from pagos where usuario_id = auth.uid() and metodo = 'transferencia' and estado = 'pendiente') then
    raise exception 'Ya tienes una transferencia en revisión. Espera a que la confirmen.';
  end if;
  select coalesce(sum(monto), 0) into v_monto from facturas where usuario_id = auth.uid() and not pagada;
  if v_monto <= 0 then raise exception 'No tienes saldo pendiente'; end if;
  insert into pagos (usuario_id, monto, metodo, descripcion_metodo, clave_idempotencia, estado,
                     referencia_cliente, comprobante_ruta)
  values (auth.uid(), v_monto, 'transferencia', 'Transferencia SPEI', p_clave, 'pendiente',
          nullif(trim(p_referencia), ''), p_comprobante)
  returning * into r;
  perform notificar(r.usuario_id, 'pago', 'Recibimos tu comprobante (' || r.folio || ')',
                    'Lo revisaremos y te avisaremos en cuanto se confirme.', jsonb_build_object('id', r.id));
  return r;
end $$;

-- El admin revisa su banco y confirma o rechaza.
create or replace function verificar_pago_transferencia(p_pago uuid, p_aprobar boolean, p_motivo text default null)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos;
begin
  if not es_admin() then raise exception 'Solo un administrador'; end if;
  select * into r from pagos where id = p_pago and metodo = 'transferencia' for update;
  if r.id is null then raise exception 'Pago no encontrado'; end if;
  if r.estado <> 'pendiente' then return r; end if;
  if p_aprobar then
    update pagos set estado = 'confirmado', confirmado_en = now(), referencia_pasarela = 'SPEI'
     where id = p_pago returning * into r;
    update facturas set pagada = true, pago_id = r.id where usuario_id = r.usuario_id and not pagada;
    perform notificar(r.usuario_id, 'pago', 'Pago ' || r.folio || ' confirmado',
                      'Tu transferencia fue verificada. ¡Gracias!', jsonb_build_object('id', r.id));
  else
    if coalesce(trim(p_motivo), '') = '' then raise exception 'Escribe el motivo del rechazo'; end if;
    update pagos set estado = 'fallido', error = left(trim(p_motivo), 200)
     where id = p_pago returning * into r;
    perform notificar(r.usuario_id, 'pago', 'No pudimos verificar tu pago ' || r.folio,
                      trim(p_motivo), jsonb_build_object('id', r.id));
  end if;
  return r;
end $$;

-- Evitar pagar dos veces: si hay transferencia en revisión, no se permite pagar con tarjeta.
create or replace function crear_intento_pago(p_clave text, p_descripcion_metodo text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos; v_monto numeric(10,2);
begin
  select * into r from pagos where clave_idempotencia = p_clave;
  if r.id is not null then
    if r.usuario_id <> auth.uid() then raise exception 'Clave inválida'; end if;
    return r;
  end if;
  if exists (select 1 from pagos where usuario_id = auth.uid() and metodo = 'transferencia' and estado = 'pendiente') then
    raise exception 'Tienes una transferencia en revisión. Espera a que la confirmen.';
  end if;
  if exists (select 1 from pagos where usuario_id = auth.uid() and estado in ('pendiente','procesando')
             and metodo = 'tarjeta' and creado_en > now() - interval '2 minutes') then
    raise exception 'Ya hay un pago en curso. Espera un momento.';
  end if;
  select coalesce(sum(monto), 0) into v_monto from facturas where usuario_id = auth.uid() and not pagada;
  if v_monto <= 0 then raise exception 'No tienes saldo pendiente'; end if;
  insert into pagos (usuario_id, monto, metodo, descripcion_metodo, clave_idempotencia, estado)
  values (auth.uid(), v_monto, 'tarjeta', p_descripcion_metodo, p_clave, 'procesando')
  returning * into r;
  return r;
end $$;
