// =====================================================================
//  AquaGeo · Edge Function "mercadopago"
//  1) La app la llama para crear el cobro  -> devuelve el enlace de pago.
//  2) Mercado Pago la llama (webhook) cuando el pago se aprueba -> marca pagado.
//
//  Solo necesitas UN secreto:  MP_ACCESS_TOKEN  (tu Access Token de Mercado Pago)
//  Al desplegar, DESACTIVA "Verify JWT" (el webhook de Mercado Pago no trae sesión).
// =====================================================================
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (cuerpo: unknown, status = 200) =>
  new Response(JSON.stringify(cuerpo), { status, headers: { ...cors, "Content-Type": "application/json" } });

const URL_SUPABASE = Deno.env.get("SUPABASE_URL")!;
const ANON = Deno.env.get("SUPABASE_ANON_KEY")!;
const SERVICIO = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const TOKEN_MP = Deno.env.get("MP_ACCESS_TOKEN");

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const url = new URL(req.url);

  // ------------------------------------------------ WEBHOOK de Mercado Pago
  if (url.searchParams.get("webhook") === "1") {
    try {
      if (!TOKEN_MP) return json({ ok: false }, 200);
      const cuerpo = await req.json().catch(() => ({}));
      const tipo = cuerpo.type ?? url.searchParams.get("type") ?? url.searchParams.get("topic");
      const idPago = cuerpo?.data?.id ?? url.searchParams.get("data.id") ?? url.searchParams.get("id");
      if (tipo !== "payment" || !idPago) return json({ ok: true });

      // Nunca confiar en el aviso: se consulta el pago directo a Mercado Pago.
      const r = await fetch(`https://api.mercadopago.com/v1/payments/${idPago}`, {
        headers: { Authorization: `Bearer ${TOKEN_MP}` },
      });
      if (!r.ok) return json({ ok: false }, 200);
      const pago = await r.json();
      const pagoId = pago.external_reference as string | undefined;
      if (!pagoId) return json({ ok: true });

      const admin = createClient(URL_SUPABASE, SERVICIO);
      if (pago.status === "approved") {
        await admin.rpc("confirmar_pago_mercadopago", {
          p_pago: pagoId,
          p_referencia: `MP-${pago.id}`,
          p_monto: pago.transaction_amount,
        });
      } else if (["rejected", "cancelled"].includes(pago.status)) {
        await admin.rpc("rechazar_pago_mercadopago", {
          p_pago: pagoId,
          p_motivo: "Mercado Pago: " + (pago.status_detail ?? pago.status),
        });
      }
      return json({ ok: true });
    } catch (_e) {
      return json({ ok: false }, 200);
    }
  }

  // ------------------------------------------------ La APP crea el cobro
  try {
    if (!TOKEN_MP) return json({ error: "Mercado Pago aún no está configurado. Usa transferencia o paga en ventanilla." });

    const usuario = createClient(URL_SUPABASE, ANON, {
      global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
    });
    const { data: { user } } = await usuario.auth.getUser();
    if (!user) return json({ error: "Inicia sesión de nuevo." }, 401);

    const { clave } = await req.json();
    const { data: pago, error } = await usuario.rpc("crear_pago_mercadopago", { p_clave: clave });
    if (error) return json({ error: error.message });

    const { data: perfil } = await usuario.from("perfiles").select("contrato").eq("id", user.id).single();

    const pref = await fetch("https://api.mercadopago.com/checkout/preferences", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${TOKEN_MP}`,
        "Content-Type": "application/json",
        "X-Idempotency-Key": pago.id,
      },
      body: JSON.stringify({
        items: [{
          title: `Servicio de agua · AG-${perfil?.contrato ?? ""}`,
          quantity: 1,
          unit_price: Number(pago.monto),
          currency_id: "MXN",
        }],
        external_reference: pago.id,
        statement_descriptor: "AQUAGEO",
        notification_url: `${URL_SUPABASE}/functions/v1/mercadopago?webhook=1`,
        expires: true,
        expiration_date_to: new Date(Date.now() + 30 * 60 * 1000).toISOString(),
      }),
    });
    const datos = await pref.json();
    if (!pref.ok) return json({ error: "Mercado Pago no respondió. Intenta de nuevo." });

    return json({ url: datos.init_point, folio: pago.folio, monto: pago.monto });
  } catch (_e) {
    return json({ error: "Error interno. Intenta de nuevo." }, 500);
  }
});
