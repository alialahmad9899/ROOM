// Supabase Edge Function "push" (2026-11-24): phone notifications through
// Firebase Cloud Messaging (free). Called by Database Webhooks on INSERT
// into messages, request_entries, requests and (0020) interpret_requests,
// appointment_requests, bookings, provider_applications (insert + status),
// (0023) calls (incoming call + missed call). Texts are generic on purpose (privacy): never case
// details, only that something new is waiting.
//
// Secrets (Supabase > Edge Functions > Secrets, typed by the owner):
//   FCM_SERVICE_ACCOUNT  the Firebase service-account JSON (whole file)
//   PUSH_HOOK_SECRET     random text, the same as the webhook header x-hook
// Provided by Supabase: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY.
import { createClient } from 'npm:@supabase/supabase-js@2';

type Payload = {
  type: 'INSERT' | 'UPDATE' | 'DELETE';
  table: string;
  record: Record<string, unknown>;
  old_record?: Record<string, unknown> | null;
};

type Note = { users: string[]; title: string; body: string; route: string; call?: boolean; data?: Record<string, string> };

// New secret keys first (the legacy service-role key retires in 2027).
function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}
const db = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());

async function staffIds(): Promise<string[]> {
  const { data } = await db.from('profiles').select('id').in('role', ['staff', 'admin']);
  return (data ?? []).map((r) => r.id as string);
}

/// Who gets what. Arabic first (main audience), German line below.
export async function decide(p: Payload): Promise<Note | null> {
  const r = p.record;
  if (p.table === 'messages' && p.type === 'INSERT') {
    if (r.call_id) return null; // call log line: the call had its own push
    if (r.from_client) {
      return { users: await staffIds(), title: 'رسالة جديدة من زبون', body: 'Neue Nachricht eines Kunden', route: '/chat' };
    }
    return { users: [r.client_id as string], title: 'وصلتك رسالة من مكتب حلول', body: 'Neue Nachricht vom Büro Hulul', route: '/chat' };
  }
  if (p.table === 'request_entries' && p.type === 'INSERT') {
    if (r.kind === 'note') return null; // internal, never to the client
    const { data: req } = await db.from('requests').select('user_id').eq('id', r.request_id).single();
    if (!req) return null;
    if (r.kind === 'answer') {
      return { users: await staffIds(), title: 'الزبون رد على السعر', body: 'Antwort auf ein Preisangebot', route: `/requests/${r.request_id}` };
    }
    if (r.kind === 'offer') {
      return { users: [req.user_id as string], title: 'وصلك سعر من مكتب حلول', body: 'Neues Preisangebot vom Büro Hulul', route: `/requests/${r.request_id}` };
    }
    if (r.kind === 'client') {
      return { users: await staffIds(), title: 'رد جديد بطلب زبون', body: 'Neue Antwort in einer Anfrage', route: `/requests/${r.request_id}` };
    }
    if (r.kind === 'status' && r.status === 'done') {
      return { users: [req.user_id as string], title: 'خلص طلبك ✓', body: 'Deine Anfrage ist erledigt', route: `/requests/${r.request_id}` };
    }
    return { users: [req.user_id as string], title: 'في جديد بطلبك عند مكتب حلول', body: 'Neues zu deiner Anfrage', route: `/requests/${r.request_id}` };
  }
  if (p.table === 'requests' && p.type === 'INSERT') {
    return { users: await staffIds(), title: 'طلب جديد وصل للمكتب', body: 'Neue Anfrage', route: `/requests/${r.id}` };
  }
  // 0020 (owner 2026-11-24: "الإشعارات بكل التطبيق").
  if (p.table === 'interpret_requests' && p.type === 'INSERT') {
    // Every approved translator with that language (or only the wanted one).
    let q = db.from('provider_applications').select('user_id')
      .eq('status', 'approved').eq('kind', 'translator').contains('languages', [r.language]);
    if (r.wanted_provider) q = q.eq('id', r.wanted_provider);
    const { data } = await q;
    const partners = (data ?? []).map((x) => x.user_id as string);
    return { users: [...partners, ...(await staffIds())], title: 'طلب ترجمة جديد بلغتك', body: 'Neue Dolmetsch-/Übersetzungsanfrage', route: '/partner' };
  }
  if (p.table === 'interpret_requests' && p.type === 'UPDATE') {
    if (p.old_record?.status === r.status) return null;
    if (r.status === 'offered' || r.status === 'delivered' || r.status === 'notFound') {
      return { users: [r.user_id as string], title: 'في جديد بطلب المترجم', body: 'Neues zu deiner Dolmetscher-Anfrage', route: '/requests' };
    }
    if ((r.status === 'confirmed' || r.status === 'cancelled') && r.provider_id) {
      const { data: a } = await db.from('provider_applications').select('user_id').eq('id', r.provider_id).maybeSingle();
      if (!a) return null;
      return r.status === 'confirmed'
        ? { users: [a.user_id as string], title: 'الزبون اختارك ✓', body: 'Der Kunde hat dich gewählt', route: '/partner' }
        : { users: [a.user_id as string], title: 'انلغى طلب ترجمة', body: 'Eine Anfrage wurde abgesagt', route: '/partner' };
    }
    return null;
  }
  if (p.table === 'appointment_requests') {
    if (p.type === 'INSERT') {
      return { users: await staffIds(), title: 'طلب موعد جديد', body: 'Neue Terminanfrage', route: `/arranged/${r.id}` };
    }
    if (p.old_record?.status === r.status) return null;
    const t: Record<string, [string, string]> = {
      booked: ['انحجزلك الموعد ✓', 'Dein Termin ist gebucht'],
      notFound: ['ما لقينا موعد، شوف التفاصيل', 'Leider kein Termin gefunden'],
      waitingForDocuments: ['ناقصنا ورقة لنحجزلك', 'Uns fehlt noch ein Dokument'],
    };
    const x = t[r.status as string];
    return x ? { users: [r.user_id as string], title: x[0], body: x[1], route: `/arranged/${r.id}` } : null;
  }
  if (p.table === 'bookings') {
    if (p.type === 'INSERT') {
      return { users: await staffIds(), title: 'حجز استشارة جديد', body: 'Neue Beratungsbuchung', route: `/booking/${r.id}` };
    }
    if (p.old_record?.status === r.status) return null;
    if (r.status === 'confirmed') return { users: [r.user_id as string], title: 'تأكّد موعد الاستشارة ✓', body: 'Beratungstermin bestätigt', route: `/booking/${r.id}` };
    if (r.status === 'cancelled') return { users: [r.user_id as string], title: 'انلغى موعد الاستشارة', body: 'Beratungstermin abgesagt', route: `/booking/${r.id}` };
    return null;
  }
  if (p.table === 'provider_applications') {
    if (p.type === 'INSERT') {
      return { users: await staffIds(), title: 'طلب شراكة جديد من مترجم', body: 'Neue Partner-Bewerbung', route: '/settings' };
    }
    if (p.old_record?.status === r.status) return null;
    if (r.status === 'approved') return { users: [r.user_id as string], title: 'انقبل طلبك كشريك ✓', body: 'Deine Bewerbung wurde angenommen', route: '/provider' };
    if (r.status === 'rejected') return { users: [r.user_id as string], title: 'في رد على طلب الشراكة', body: 'Antwort auf deine Bewerbung', route: '/provider' };
    return null;
  }
  // 0039 (round 19): office news to every client phone. The title is the
  // office's own public text (no client data), so it may be shown.
  if (p.table === 'announcements' && p.type === 'INSERT') {
    const { data } = await db.from('profiles').select('id').eq('role', 'client');
    const title = String(r.title ?? '').slice(0, 80);
    return { users: (data ?? []).map((x) => x.id as string), title: `مكتب حلول: ${title}`, body: 'Mitteilung vom Büro Hulul', route: '/news' };
  }
  // 0023: the office rings a client inside the app.
  if (p.table === 'calls') {
    const fromClient = r.caller === 'client';
    // The called side: the client, or every office account.
    const called = fromClient ? await staffIds() : [r.client_id as string];
    const id = r.id as string;
    if (p.type === 'INSERT') {
      return fromClient
        ? { users: called, title: 'زبون عم يتصل بالمكتب 📞', body: 'Ein Kunde ruft an', route: `/call/${id}`, call: true, data: { call_id: id } }
        : { users: called, title: 'مكتب حلول عم يتصل فيك 📞', body: 'Das Büro Hulul ruft dich an', route: `/call/${id}`, call: true, data: { call_id: id } };
    }
    if (p.old_record?.status === r.status) return null;
    // Any end of a ring stops the phone's ring screen ('call_end'); an
    // answered client call also stops it on the other office phones.
    if (p.old_record?.status !== 'ringing') return null;
    const stop = { kind: 'call_end', call_id: id };
    if (r.status === 'missed') {
      return fromClient
        ? { users: called, title: 'فاتتك مكالمة من زبون', body: 'Verpasster Kundenanruf', route: '/chat', data: stop }
        : { users: called, title: 'فاتتك مكالمة من مكتب حلول', body: 'Verpasster Anruf vom Büro Hulul', route: '/chat', data: stop };
    }
    return { users: called, title: '', body: '', route: '/chat', data: stop };
  }
  return null;
}

// ---- Google OAuth for FCM HTTP v1 (service account JWT, RS256, WebCrypto)
let cached: { token: string; until: number } | null = null;

function b64url(data: ArrayBuffer | string): string {
  const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : new Uint8Array(data);
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function accessToken(sa: { client_email: string; private_key: string }): Promise<string> {
  if (cached && cached.until > Date.now() + 60_000) return cached.token;
  const now = Math.floor(Date.now() / 1000);
  const head = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey('pkcs8', der, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(`${head}.${claim}`));
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${head}.${claim}.${b64url(sig)}`,
  });
  const j = await res.json();
  if (!j.access_token) throw new Error('google token failed');
  cached = { token: j.access_token, until: Date.now() + (j.expires_in ?? 3600) * 1000 };
  return cached.token;
}

async function send(note: Note): Promise<number> {
  if (note.users.length === 0) return 0;
  const sa = JSON.parse(Deno.env.get('FCM_SERVICE_ACCOUNT') ?? '{}');
  const { data: rows } = await db.from('push_tokens').select('token').in('user_id', note.users);
  const tokens = (rows ?? []).map((r) => r.token as string);
  if (tokens.length === 0) return 0;
  const auth = await accessToken(sa);
  let sent = 0;
  for (const token of tokens) {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
      method: 'POST',
      headers: { authorization: `Bearer ${auth}`, 'content-type': 'application/json' },
      body: JSON.stringify({
        message: {
          token,
          // A call goes to Android as a silent data message: the app rings
          // the phone's own full-screen call screen (lock screen too). A
          // "call over" without text only stops that ring.
          ...(note.call || !note.title ? {} : { notification: { title: note.title, body: note.body } }),
          data: { route: note.route, ...(note.call ? { kind: 'call' } : {}), ...(note.data ?? {}) },
          // A ring is worth nothing after 45 s: never deliver it late.
          android: note.call ? { priority: 'high', ttl: '45s' } : { priority: 'high' },
          apns: note.call
            ? {
              headers: { 'apns-priority': '10', 'apns-expiration': String(Math.floor(Date.now() / 1000) + 45) },
              payload: { aps: { alert: { title: note.title, body: note.body }, sound: 'default' } },
            }
            : (!note.title ? { headers: { 'apns-push-type': 'background', 'apns-priority': '5' }, payload: { aps: { 'content-available': 1 } } } : undefined),
        },
      }),
    });
    if (res.ok) {
      sent++;
    } else {
      // 2026-12-01: a 400 for any reason (also a bad message) used to wipe
      // every phone (push_tokens was empty). Forget a token only when FCM
      // says the token itself is dead.
      const err = await res.text();
      console.error('fcm', res.status, err.slice(0, 300));
      if (res.status === 404 || /UNREGISTERED|registration token/i.test(err)) {
        await db.from('push_tokens').delete().eq('token', token);
      }
    }
  }
  return sent;
}

Deno.serve(async (req) => {
  if (req.headers.get('x-hook') !== Deno.env.get('PUSH_HOOK_SECRET')) {
    return new Response('forbidden', { status: 403 });
  }
  try {
    const note = await decide(await req.json());
    const sent = note ? await send(note) : 0;
    return Response.json({ sent });
  } catch (e) {
    return new Response(String(e), { status: 500 });
  }
});
