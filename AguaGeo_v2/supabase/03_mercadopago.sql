-- =====================================================================
--  AquaGeo · Pago con Mercado Pago (tarjeta, débito, OXXO)
--  Ejecutar UNA vez después de 02_pago_transferencia.sql
-- =====================================================================

-- 1) La app pide crear el pago: el MONTO lo calcula el servidor.
create or replace function crear_pago_mercadopago(p_clave text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos; v_monto numeric(10,2);
begin
  if auth.uid() is null then raise exception 'Inicia sesión'; end if;
  select * into r from pagos where clave_idempotencia = p_clave;
  if r.id is not null then
    if r.usuario_id <> auth.uid() then raise exception 'Clave inválida'; end if;
    return r;
  end if;
  if exists (select 1 from pagos where usuario_id = auth.uid() and metodo = 'transferencia' and estado = 'pendiente') then
    raise exception 'Tienes una transferencia en revisión. Espera a que la confirmen.';
  end if;
  select coalesce(sum(monto), 0) into v_monto from facturas where usuario_id = auth.uid() and not pagada;
  if v_monto <= 0 then raise exception 'No tienes saldo pendiente'; end if;
  -- Reusar un intento reciente por el mismo monto (si el cliente vuelve a picar el botón).
  select * into r from pagos
   where usuario_id = auth.uid() and metodo = 'mercadopago' and estado = 'pendiente'
     and monto = v_monto and creado_en > now() - interval '30 minutes'
   order by creado_en desc limit 1;
  if r.id is not null then return r; end if;
  insert into pagos (usuario_id, monto, metodo, descripcion_metodo, clave_idempotencia, estado)
  values (auth.uid(), v_monto, 'mercadopago', 'Mercado Pago', p_clave, 'pendiente')
  returning * into r;
  return r;
end $$;

-- 2) Solo el SERVIDOR (webhook de Mercado Pago) puede confirmar o rechazar.
create or replace function confirmar_pago_mercadopago(p_pago uuid, p_referencia text, p_monto numeric)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos;
begin
  select * into r from pagos where id = p_pago and metodo = 'mercadopago' for update;
  if r.id is null then raise exception 'Pago no encontrado'; end if;
  if r.estado = 'confirmado' then return r; end if;               -- avisos repetidos: no pasa nada
  if abs(r.monto - p_monto) > 0.01 then raise exception 'El monto no coincide'; end if;
  update pagos set estado = 'confirmado', confirmado_en = now(), referencia_pasarela = p_referencia, error = null
   where id = p_pago returning * into r;
  update facturas set pagada = true, pago_id = r.id where usuario_id = r.usuario_id and not pagada;
  perform notificar(r.usuario_id, 'pago', 'Pago ' || r.folio || ' confirmado',
                    'Mercado Pago aprobó tu pago. ¡Gracias!', jsonb_build_object('id', r.id));
  return r;
end $$;

create or replace function rechazar_pago_mercadopago(p_pago uuid, p_motivo text)
returns pagos language plpgsql security definer set search_path = public as $$
declare r pagos;
begin
  update pagos set estado = 'fallido', error = left(coalesce(p_motivo, 'Rechazado'), 200)
   where id = p_pago and metodo = 'mercadopago' and estado = 'pendiente'
   returning * into r;
  if r.id is not null then
    perform notificar(r.usuario_id, 'pago', 'Tu pago ' || r.folio || ' no se completó',
                      coalesce(p_motivo, ''), jsonb_build_object('id', r.id));
  end if;
  return r;
end $$;

revoke execute on function confirmar_pago_mercadopago(uuid, text, numeric) from public, anon, authenticated;
revoke execute on function rechazar_pago_mercadopago(uuid, text) from public, anon, authenticated;
grant execute on function confirmar_pago_mercadopago(uuid, text, numeric) to service_role;
grant execute on function rechazar_pago_mercadopago(uuid, text) to service_role;
