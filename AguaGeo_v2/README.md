# 💧 AquaGeo 2.0 — Gestión del servicio de agua potable

App móvil en Flutter para los usuarios y el organismo operador de agua de **Dolores Hidalgo** y **San Miguel de Allende**, conectada a **Supabase** (base de datos, autenticación, almacenamiento de fotos y tiempo real).

## ✨ Qué incluye

| Módulo | Cliente | Administrador |
|---|---|---|
| **Inicio** | Pantalla de carga con gota animada, saldo, accesos rápidos, consumo y actividad | Panel con cobranza y KPIs |
| **Solicitudes** | Pipa, nueva toma o reconexión → queda **"Pendiente de revisión"**; seguimiento en tiempo real y respuesta cuando piden información | **Aprobar · Rechazar · Solicitar información**, luego "En proceso" y "Completada" |
| **Reportes de fugas** | **GPS en tiempo real**, mapa, varias **fotos con cámara** o galería y **vista previa** antes de enviar | Mapa con todas las fugas; marcar "En atención" / "Atendido" |
| **Zonas** | Mapa con filtros por municipio, tipo y **cerca de mí** | Alta de zonas tocando el mapa, activar/desactivar |
| **Pagos** | Recibos, tarjetas tokenizadas, pago con PIN, historial y comprobante | Historial global, pago en caja, generar recibos |
| **Transferencias** | SPEI a CLABE validada, PIN, comprobante con sello SHA-256 e historial | Conteo en el panel |
| **Notificaciones** | Automáticas en tiempo real (banner + campana) | Envío de avisos por zona o a todos |
| **Bitácora** | — | Registro de cada alta y cambio de estado |

Zonas precargadas: Dolores Hidalgo y San Miguel de Allende, cada una con zona urbana, colonias, comunidades y rancherías (coordenadas aproximadas, el admin las puede ajustar).

## 🔒 Seguridad
- **Row Level Security** en todas las tablas: cada cliente solo ve lo suyo; el admin ve todo.
- El **rol no se puede cambiar** desde la app (permiso de columna).
- Los cambios de estado de solicitudes y los pagos pasan por **funciones SQL** que validan quién las llama.
- **El monto a pagar lo calcula el servidor**, nunca la app.
- **Idempotencia**: cada pago/transferencia lleva una clave única; aunque la red falle y se reintente, **nunca se cobra dos veces**. Reintentos con espera exponencial (1 s, 2 s, 4 s).
- PIN guardado con **bcrypt**; la tarjeta se **tokeniza** (solo marca y últimos 4).
- Fotos en un bucket **privado**, cada usuario en su propia carpeta; se ven con enlaces temporales.

## 🚀 Puesta en marcha

### 1. Supabase
1. Crea un proyecto en [supabase.com](https://supabase.com).
2. **SQL Editor → New query**, pega todo `supabase/esquema.sql` y presiona **Run**.
3. **Authentication → Sign In / Providers → Email**: desactiva **Confirm email** (los clientes entran con su número de contrato).
4. **Project Settings → API**: copia **Project URL** y **anon public key**.

### 2. App
Pega la URL y la llave en `lib/config/supabase_config.dart` (o usa `--dart-define`):
```bash
flutter pub get
flutter run
```

### 3. Crear el administrador
Regístrate en la app con un número de contrato (ej. `99999`) y en el **SQL Editor** ejecuta:
```sql
update perfiles set rol = 'admin' where contrato = '99999';
```
Luego entra con "Acceso administrador".

## 💳 Formas de pago
| Forma | Cómo funciona | Se marca pagado |
|---|---|---|
| **Tarjeta u OXXO (Mercado Pago)** | La app abre el pago seguro de Mercado Pago | **Solo**, cuando Mercado Pago lo aprueba (webhook) |
| **Transferencia bancaria** | El cliente ve banco, CLABE y su referencia (`AG-contrato`), transfiere y sube su comprobante | Cuando el admin lo confirma en **Más → Pagos por verificar** |
| **En ventanilla** | El cliente da su referencia en la oficina | Cuando el admin usa **Registrar pago en caja** |

### Activar
1. SQL Editor: ejecuta `supabase/02_pago_transferencia.sql` y luego `supabase/03_mercadopago.sql`.
2. Admin → **Más → Cuenta para recibir pagos**: banco, beneficiario y CLABE.
3. **Mercado Pago** (cuando tengas cuenta):
   - En [mercadopago.com.mx/developers](https://www.mercadopago.com.mx/developers) → *Tus integraciones* → crea una aplicación → copia el **Access Token de producción**.
   - Supabase → **Edge Functions** → *Deploy a new function* → *Via Editor* → nombre `mercadopago` → pega `supabase/functions/mercadopago/index.ts` → **Deploy**. En sus ajustes **desactiva "Verify JWT"**.
   - Supabase → **Edge Functions → Secrets** → agrega `MP_ACCESS_TOKEN` con tu token.
   - Listo: el botón "Tarjeta u OXXO" ya cobra de verdad.

## 🗂️ Estructura
```
lib/
  config/        Supabase y pagos
  core/          tema, formatos, validaciones, errores, transiciones
  datos/         modelos y repositorios (Supabase)
  servicios/     pasarela, procesador de pagos, GPS, cámara
  estado/        sesión y notificaciones en tiempo real
  vistas/        splash, auth, cliente/, admin/
  widgets/       componentes reutilizables (gota animada, mapa, tarjetas…)
supabase/
  esquema.sql    tablas, RLS, funciones, triggers, storage y zonas
  functions/     Edge Function para la pasarela real
```
