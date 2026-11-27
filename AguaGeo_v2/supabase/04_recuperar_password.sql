-- =====================================================================
-- AquaGeo · 04 · Recuperar contraseña con número de contrato + PIN
-- Correr en Supabase → SQL Editor (se puede correr varias veces).
-- Seguridad: 5 intentos fallidos bloquean la recuperación 30 minutos.
-- =====================================================================

alter table perfiles add column if not exists intentos_pin integer not null default 0;
alter table perfiles add column if not exists bloqueo_pin_hasta timestamptz;

create or replace function recuperar_password(p_contrato text, p_pin text, p_nueva text)
returns text
language plpgsql security definer set search_path = public, extensions, auth as $$
declare
  v perfiles%rowtype;
begin
  if p_nueva is null or length(p_nueva) < 8 or p_nueva !~ '[A-Za-z]' or p_nueva !~ '[0-9]' then
    return 'La nueva contraseña debe tener mínimo 8 caracteres con letras y números.';
  end if;

  select * into v from perfiles where contrato = trim(p_contrato) for update;
  if not found or v.pin_hash is null then
    return 'Número de contrato o PIN incorrectos.';
  end if;

  if v.bloqueo_pin_hasta is not null and v.bloqueo_pin_hasta > now() then
    return 'Demasiados intentos. Intenta de nuevo en 30 minutos o acude a ventanilla.';
  end if;

  if v.pin_hash <> crypt(coalesce(p_pin, ''), v.pin_hash) then
    update perfiles
       set intentos_pin = intentos_pin + 1,
           bloqueo_pin_hasta = case when intentos_pin + 1 >= 5 then now() + interval '30 minutes' end
     where id = v.id;
    return 'Número de contrato o PIN incorrectos.';
  end if;

  update auth.users
     set encrypted_password = crypt(p_nueva, gen_salt('bf')),
         updated_at = now()
   where id = v.id;

  update perfiles set intentos_pin = 0, bloqueo_pin_hasta = null where id = v.id;
  insert into notificaciones (usuario_id, titulo, cuerpo, tipo)
  values (v.id, 'Contraseña cambiada', 'Tu contraseña se cambió con tu PIN. Si no fuiste tú, acude a ventanilla.', 'sistema');
  return 'ok';
end $$;

revoke all on function recuperar_password(text, text, text) from public;
grant execute on function recuperar_password(text, text, text) to anon, authenticated;
