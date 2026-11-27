// Edge Function de Supabase: puente SEGURO entre la app y la pasarela de pagos.
// La llave SECRETA de la pasarela vive aquí como secreto (supabase secrets set ...),
// nunca dentro de la app. Plantilla lista para conectar Stripe / Mercado Pago / Conekta.
//
// Desplegar:  supabase functions deploy procesar-pago
// Secretos:   supabase secrets set PASARELA_LLAVE_SECRETA=sk_live_...
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const responder = (cuerpo: unknown, status = 200) =>
    new Response(JSON.stringify(cuerpo), { status, headers: { ...cors, "Content-Type": "application/json" } });

  try {
    // 1) Solo usuarios con sesión.
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
    });
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return responder({ error: "No autorizado" }, 401);

    const datos = await req.json();
    const llave = Deno.env.get("PASARELA_LLAVE_SECRETA");
    if (!llave) return responder({ error: "La pasarela aún no está configurada." }, 503);

    if (datos.accion === "cobrar") {
      // 2) Validar contra la BD: el intento existe, es del usuario y el monto coincide.
      const { data: pago } = await supabase.from("pagos").select("*")
        .eq("clave_idempotencia", datos.clave_idempotencia).single();
      if (!pago || Number(pago.monto) !== Number(datos.monto)) return responder({ error: "Pago inválido" }, 400);

      // 3) Cobrar en la pasarela enviando la MISMA clave de idempotencia.
      //    Ejemplo Stripe:
      //    const r = await fetch("https://api.stripe.com/v1/payment_intents", {
      //      method: "POST",
      //      headers: { Authorization: `Bearer ${llave}`, "Idempotency-Key": datos.clave_idempotencia,
      //                 "Content-Type": "application/x-www-form-urlencoded" },
      //      body: new URLSearchParams({ amount: String(Math.round(datos.monto * 100)), currency: "mxn",
      //                                  payment_method: datos.token, confirm: "true" }),
      //    });
      return responder({ error: "Conecta aquí la API de tu pasarela." }, 501);
    }

    if (datos.accion === "transferir") {
      // Conecta aquí la API SPEI de tu banco/proveedor con la clave de idempotencia.
      return responder({ error: "Conecta aquí la API de transferencias." }, 501);
    }

    return responder({ error: "Acción desconocida" }, 400);
  } catch (_e) {
    return responder({ error: "Error interno" }, 500);
  }
});
