// Supabase Edge Function "checkout" (2026-11-24): pay a consultation online.
// Verify JWT: OFF in the dashboard; the function checks the sign-in itself
// (auth.getUser). The signed-in client asks to pay ONE of their own bookings
// that waits for online payment; the price comes from the database, never
// from the app. Returns the Stripe Checkout page URL (Stripe shows cards,
// Apple/Google Pay and PayPal if switched on in the Stripe dashboard).
// Secret (owner): STRIPE_SECRET_KEY (sk_test_... first, sk_live_... later).
import { createClient } from 'npm:@supabase/supabase-js@2';

function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  const stripeKey = Deno.env.get('STRIPE_SECRET_KEY');
  if (!stripeKey) return new Response('payments not set up yet', { status: 503, headers: cors });

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());
  const jwt = (req.headers.get('authorization') ?? '').replace(/^Bearer\s+/i, '');
  const { data: u } = await admin.auth.getUser(jwt);
  if (!u?.user) return new Response('not signed in', { status: 401, headers: cors });

  const { booking_id, offer_id } = await req.json().catch(() => ({}));
  const back = 'https://hulul.de/bezahlt';

  // 0019: a price offer in a request, accepted with "online".
  if (offer_id) {
    const { data: o } = await admin
      .from('request_entries')
      .select('id, kind, amount_cents, paid_at, body, request_id, requests(user_id, title)')
      .eq('id', offer_id)
      .maybeSingle();
    // deno-lint-ignore no-explicit-any
    const r = (o as any)?.requests;
    if (!o || o.kind !== 'offer' || r?.user_id !== u.user.id) {
      return new Response('not found', { status: 404, headers: cors });
    }
    if (o.paid_at) return new Response('nothing to pay', { status: 409, headers: cors });
    const f = new URLSearchParams({
      mode: 'payment',
      'line_items[0][quantity]': '1',
      'line_items[0][price_data][currency]': 'eur',
      'line_items[0][price_data][unit_amount]': String(o.amount_cents),
      // Owner 2026-12-01: fixed reason on the invoice, never the client's words.
      'line_items[0][price_data][product_data][name]': 'Hulul – Dienstleistungen (Büroservice)',
      client_reference_id: o.id,
      'metadata[offer_id]': o.id,
      'payment_intent_data[metadata][offer_id]': o.id,
      success_url: `${back}?ok=1`,
      cancel_url: `${back}?ok=0`,
      locale: 'auto',
    });
    if (u.user.email) f.set('customer_email', u.user.email);
    const rs = await fetch('https://api.stripe.com/v1/checkout/sessions', {
      method: 'POST',
      headers: { authorization: `Bearer ${stripeKey}`, 'content-type': 'application/x-www-form-urlencoded' },
      body: f,
    });
    const ss = await rs.json();
    if (!rs.ok || !ss.url) return new Response('stripe error', { status: 502, headers: cors });
    await admin.from('request_entries').update({ stripe_session: ss.id }).eq('id', o.id);
    return Response.json({ url: ss.url }, { headers: cors });
  }

  const { data: b } = await admin
    .from('bookings')
    .select('id, user_id, minutes, mode, price_euro, status, pay_method, starts_at, paid_at')
    .eq('id', booking_id)
    .maybeSingle();
  if (!b || b.user_id !== u.user.id) return new Response('not found', { status: 404, headers: cors });
  // 0033: bookings confirm themselves; unpaid = paid_at empty.
  if (b.status === 'cancelled' || b.paid_at || b.pay_method !== 'online') {
    return new Response('nothing to pay', { status: 409, headers: cors });
  }

  const form = new URLSearchParams({
    mode: 'payment',
    'line_items[0][quantity]': '1',
    'line_items[0][price_data][currency]': 'eur',
    'line_items[0][price_data][unit_amount]': String(b.price_euro * 100),
    'line_items[0][price_data][product_data][name]':
      `Hulul – Soziale Beratung, ${b.minutes} Min.`,
    client_reference_id: b.id,
    'metadata[booking_id]': b.id,
    'payment_intent_data[metadata][booking_id]': b.id,
    success_url: `${back}?ok=1`,
    cancel_url: `${back}?ok=0`,
    locale: 'auto',
  });
  if (u.user.email) form.set('customer_email', u.user.email);

  const res = await fetch('https://api.stripe.com/v1/checkout/sessions', {
    method: 'POST',
    headers: { authorization: `Bearer ${stripeKey}`, 'content-type': 'application/x-www-form-urlencoded' },
    body: form,
  });
  const s = await res.json();
  if (!res.ok || !s.url) return new Response('stripe error', { status: 502, headers: cors });
  await admin.from('bookings').update({ stripe_session: s.id }).eq('id', b.id);
  return Response.json({ url: s.url }, { headers: cors });
});
