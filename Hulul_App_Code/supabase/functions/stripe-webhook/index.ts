// Supabase Edge Function "stripe-webhook" (2026-11-24): Stripe tells us a
// consultation was paid; the booking becomes "confirmed".
// Verify JWT: OFF (Stripe calls it); the Stripe signature is checked instead.
// Secret (owner): STRIPE_WEBHOOK_SECRET (whsec_... from Stripe > Webhooks).
import { createClient } from 'npm:@supabase/supabase-js@2';

function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

function hex(buf: ArrayBuffer): string {
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/// Stripe-Signature: t=<time>,v1=<hmac>; HMAC-SHA256 of "<t>.<raw body>".
async function validSignature(raw: string, header: string, secret: string): Promise<boolean> {
  const parts = Object.fromEntries(header.split(',').map((p) => p.split('=') as [string, string]));
  const t = parts['t'];
  const v1s = header.split(',').filter((p) => p.startsWith('v1=')).map((p) => p.slice(3));
  if (!t || v1s.length === 0) return false;
  if (Math.abs(Date.now() / 1000 - Number(t)) > 300) return false; // 5 min tolerance
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const mac = hex(await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(`${t}.${raw}`)));
  return v1s.some((v) => sameText(v, mac));
}

/// Constant-time compare (security check 2026-12-11).
function sameText(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

Deno.serve(async (req) => {
  // No secret set = refuse everything (never check an HMAC with an empty key).
  const secret = Deno.env.get('STRIPE_WEBHOOK_SECRET') ?? '';
  if (!secret) return new Response('webhook not configured', { status: 500 });
  const raw = await req.text();
  const ok = await validSignature(raw, req.headers.get('stripe-signature') ?? '', secret);
  if (!ok) return new Response('bad signature', { status: 400 });

  const event = JSON.parse(raw);
  if (event.type === 'checkout.session.completed' || event.type === 'checkout.session.async_payment_succeeded') {
    const s = event.data.object;
    const offer = s.metadata?.offer_id;
    if (offer && s.payment_status === 'paid') {
      const db = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());
      await db.from('request_entries')
        .update({ paid_at: new Date().toISOString(), payment_ref: String(s.payment_intent ?? s.id) })
        .eq('id', offer)
        .eq('kind', 'offer')
        .eq('stripe_session', s.id)
        .is('paid_at', null);
      return Response.json({ received: true });
    }
    const id = s.metadata?.booking_id ?? s.client_reference_id;
    if (id && s.payment_status === 'paid') {
      const db = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());
      await db.from('bookings')
        .update({ status: 'confirmed', paid_at: new Date().toISOString(), payment_ref: String(s.payment_intent ?? s.id) })
        .eq('id', id)
        .eq('stripe_session', s.id)
        .is('paid_at', null)
        .neq('status', 'cancelled');
    }
  }
  return Response.json({ received: true });
});
