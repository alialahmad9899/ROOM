// RLS check of 0001 + 0002 in PGlite with Supabase stubs, as a NON-superuser.
import { PGlite } from '@electric-sql/pglite';
import { btree_gist } from '@electric-sql/pglite/contrib/btree_gist';
import fs from 'node:fs';

const mig = (f) => fs.readFileSync(new URL(`../migrations/${f}`, import.meta.url), 'utf8');
const db = new PGlite({ extensions: { btree_gist } });
await db.exec(`
create role authenticated nologin;
create role anon nologin;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create function auth.jwt() returns jsonb language sql stable as
  $$ select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
create schema storage;
create table storage.buckets (id text primary key, name text, public boolean, file_size_limit int);
create table storage.objects (id uuid default gen_random_uuid(), bucket_id text, name text);
alter table storage.objects enable row level security;
create function storage.foldername(name text) returns text[] language sql as $$ select string_to_array(name, '/') $$;
create publication supabase_realtime;
`);
await db.exec(mig('0001_init.sql'));
await db.exec(mig('0002_threads_roles.sql'));
await db.exec(mig('0003_interpret.sql'));
await db.exec(mig('0004_translator_partners.sql'));
await db.exec(mig('0005_partner_codes.sql'));
await db.exec(mig('0006_translator_levels.sql'));
await db.exec(mig('0007_role_bootstrap.sql'));
await db.exec(mig('0008_voice_after_first_request.sql'));
await db.exec(mig('0009_booking_pay_method.sql'));
await db.exec(mig('0010_shared_files_links.sql'));
await db.exec(mig('0011_busy_slots_arrange_fee.sql'));
await db.exec(mig('0012_public_partners.sql'));
await db.exec(mig('0013_push_tokens.sql'));
await db.exec(mig('0015_booking_payment.sql'));
await db.exec(mig('0016_partner_address.sql'));
await db.exec(mig('0017_staff_mfa.sql'));
await db.exec(`
grant usage on schema public, auth, storage to authenticated;
grant all on all tables in schema public to authenticated;
grant select, insert, delete on storage.objects to authenticated;
grant execute on all functions in schema public, auth to authenticated;
`);
const C = '00000000-0000-0000-0000-00000000000c';
const D = '00000000-0000-0000-0000-00000000000d';
const S = '00000000-0000-0000-0000-00000000000s'.replace('s', 'e');
await db.exec(`insert into auth.users values ('${C}'), ('${D}'), ('${S}');
set session_replication_role = replica; update public.profiles set role = 'staff' where id = '${S}'; set session_replication_role = origin;`);

let fails = 0;
// Sessions pass the second step by default (aal2); asAal1 = password only.
const as = async (uid, sql, aal = 'aal2') => {
  await db.exec(`reset role; set role authenticated; select set_config('request.jwt.claim.sub', '${uid}', false); select set_config('request.jwt.claims', '{"aal":"${aal}"}', false);`);
  try { return { rows: (await db.query(sql)).rows }; } catch (e) { return { err: e.message }; }
  finally { await db.exec('reset role;'); }
};
const ok = (name, cond) => { console.log((cond ? 'OK   ' : 'FAIL ') + name); if (!cond) fails++; };

let r = await as(C, `insert into public.requests (user_id, kind, title, agency) values ('${C}', 'letter', 'JC', 'jobcenter') returning id`);
const req = r.rows[0].id;
ok('client adds request with agency', !!req);
ok('bad agency refused', !!(await as(C, `insert into public.requests (user_id, kind, title, agency) values ('${C}', 'letter', 'x', 'zoo')`)).err);
ok('client writes client line', !(await as(C, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${C}', 'client', 'hi')`)).err);
ok('client cannot write a note', !!(await as(C, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${C}', 'note', 'x')`)).err);
ok('client cannot write office line', !!(await as(C, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${C}', 'office', 'x')`)).err);
ok('other client cannot write on it', !!(await as(D, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${D}', 'client', 'x')`)).err);
ok('staff note', !(await as(S, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${S}', 'note', 'called JC')`)).err);
ok('staff office reply', !(await as(S, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${S}', 'office', 'send papers')`)).err);
ok('staff status line', !(await as(S, `insert into public.request_entries (request_id, author_id, kind, status) values ('${req}', '${S}', 'status', 'working')`)).err);
r = await as(C, `select kind from public.request_entries order by created_at`);
ok('client sees no note: ' + r.rows.map((x) => x.kind).join(','), !r.rows.some((x) => x.kind === 'note') && r.rows.length === 3);
r = await as(S, `select kind from public.request_entries`);
ok('staff sees all 4', r.rows.length === 4);
ok('other client sees nothing', (await as(D, `select * from public.request_entries`)).rows.length === 0);
r = await as(C, `select status from public.requests where id = '${req}'`);
ok('status line moved request to working', r.rows[0].status === 'working');
ok('client cannot delete history', (await as(C, `delete from public.request_entries returning id`)).rows?.length === 0);

// voice: free for everyone after the first request (0008), no subscription
await db.exec(`insert into public.files (id, user_id, path, name, size_bytes) values
  ('00000000-0000-0000-0000-0000000000a1', '${C}', '${C}/v.m4a', 'v.m4a', 100),
  ('00000000-0000-0000-0000-0000000000a2', '${D}', '${D}/v.m4a', 'v.m4a', 100)`);
const voiceOf = (u, f) => `insert into public.messages (client_id, sender_id, from_client, voice_file, voice_seconds)
  values ('${u}', '${u}', true, '00000000-0000-0000-0000-0000000000${f}', 10)`;
ok('voice refused before the first request', !!(await as(D, voiceOf(D, 'a2'))).err);
ok('text allowed before the first request', !(await as(D, `insert into public.messages (client_id, sender_id, from_client, body) values ('${D}', '${D}', true, 'hi')`)).err);
ok('voice allowed after a request, without subscription', !(await as(C, voiceOf(C, 'a1'))).err);

// 0010: file links, office files readable by the client, photo-only chat
await db.exec(`insert into public.files (id, user_id, path, name, size_bytes) values
  ('00000000-0000-0000-0000-0000000000b1', '${C}', '${C}/l.jpg', 'l.jpg', 100),
  ('00000000-0000-0000-0000-0000000000b2', '${S}', '${S}/answer.pdf', 'answer.pdf', 100),
  ('00000000-0000-0000-0000-0000000000b3', '${S}', '${S}/other.pdf', 'other.pdf', 100);
  insert into storage.objects (bucket_id, name) values ('files', '${C}/l.jpg'), ('files', '${S}/answer.pdf'), ('files', '${S}/other.pdf')`);
ok('client links own photo to own request', (await as(C, `update public.files set request_id = '${req}' where id = '00000000-0000-0000-0000-0000000000b1' returning id`)).rows?.length === 1);
ok('client cannot rename the file', !!(await as(C, `update public.files set name = 'x.jpg' where id = '00000000-0000-0000-0000-0000000000b1'`)).err);
r = await as(D, `insert into public.requests (user_id, kind, title) values ('${D}', 'other', 'D') returning id`);
const reqD = r.rows[0].id;
ok('client cannot link to another client request', !!(await as(C, `update public.files set request_id = '${reqD}' where id = '00000000-0000-0000-0000-0000000000b1'`)).err);
r = await as(S, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${S}', 'office', 'see file') returning id`);
await as(S, `insert into public.request_entry_files (entry_id, file_id) values ('${r.rows[0].id}', '00000000-0000-0000-0000-0000000000b2')`);
ok('client downloads the office file of own request', (await as(C, `select name from storage.objects where name = '${S}/answer.pdf'`)).rows?.length === 1);
ok('client cannot download other office files', (await as(C, `select name from storage.objects where name = '${S}/other.pdf'`)).rows?.length === 0);
ok('other client cannot download that office file', (await as(D, `select name from storage.objects where name = '${S}/answer.pdf'`)).rows?.length === 0);
ok('photo-only chat message allowed', !(await as(C, `insert into public.messages (client_id, sender_id, from_client) values ('${C}', '${C}', true)`)).err);

// pay method (0009): office may pay at the office, remote only online
const bk = (mode, pay, day) => `insert into public.bookings (user_id, mode, minutes, topic, starts_at, price_euro, pay_method)
  values ('${D}', '${mode}', 10, 'other', now() + interval '${day} days', 10, '${pay}')`;
ok('office consultation may be paid at the office', !(await as(D, bk('office', 'office', 40))).err);
ok('remote consultation cannot be paid at the office', !!(await as(D, bk('call', 'office', 41))).err);
ok('remote consultation paid online', !(await as(D, bk('call', 'online', 42))).err);

// 0011: busy times without names; fee set by the server
r = await as(C, `select * from public.busy_slots(now(), now() + interval '60 days')`);
ok('client sees busy times of others (times only)', !r.err && r.rows.length >= 2 && Object.keys(r.rows[0]).join() === 'starts_at,ends_at');
ok('client still cannot read other bookings', (await as(C, `select * from public.bookings where user_id = '${D}'`)).rows.length === 0);
r = await as(D, `insert into public.appointment_requests (user_id, category, city, reason, urgency, alternative, fee_euro) values ('${D}', 'doctor', 'Leipzig', 'x', 'urgent', 'earliest', 0) returning fee_euro`);
ok('fee 0 refused for a non-subscriber (server sets 25)', r.rows?.[0]?.fee_euro === 25);
await db.exec(`insert into public.subscriptions (user_id, people, billing, status, paid_until) values ('${C}', 1, 'monthly', 'active', current_date + 10)`);
r = await as(C, `insert into public.appointment_requests (user_id, category, city, reason, urgency, alternative, fee_euro) values ('${C}', 'tax', 'Leipzig', 'x', 'normal', 'earliest', 15) returning fee_euro`);
ok('subscriber gets it free', r.rows?.[0]?.fee_euro === 0);

// providers
r = await as(D, `insert into public.provider_applications (user_id, kind, name, languages, plz, german_level) values ('${D}', 'translator', 'Test Ü', '{ar,de}', '04315', 'b2') returning id`);
const app = r.rows?.[0]?.id;
ok('provider applies', !!app);
ok('provider cannot approve himself', !!(await as(D, `insert into public.provider_applications (user_id, kind, name, plz, status) values ('${D}', 'doctor', 'X Y', '04315', 'approved')`)).err
  || (await as(D, `update public.provider_applications set status = 'approved' returning id`)).rows?.length === 0);
ok('staff note on application', !(await as(S, `insert into public.provider_notes (application_id, author_id, body) values ('${app}', '${S}', 'papers ok')`)).err);
ok('provider cannot read staff notes', (await as(D, `select * from public.provider_notes`)).rows.length === 0);
ok('dashboard (no app role) may set the first admin', (await db.query(`update public.profiles set role = 'admin' where id = '${S}' returning role`)).rows[0]?.role === 'admin');
await db.exec(`set session_replication_role = replica; update public.profiles set role = 'staff' where id = '${S}'; set session_replication_role = origin;`);
ok('client cannot make himself staff', (await as(C, `update public.profiles set role = 'staff' where id = '${C}' returning role`)).rows?.length !== 1 || false);

// interpreter requests
r = await as(C, `insert into public.interpret_requests (user_id, kind, language, starts_at, minutes, place, plz)
  values ('${C}', 'appointment', 'ar', now() + interval '2 days', 60, 'Praxis', '04315') returning id`);
const ir = r.rows?.[0]?.id;
ok('client asks for interpreter', !!ir);
ok('client cannot fill the offer himself', !!(await as(C, `insert into public.interpret_requests (user_id, kind, language, starts_at, place, plz, offer_name)
  values ('${C}', 'phone', 'ar', now() + interval '1 day', '', '', 'Me')`)).err);
ok('German as language refused', !!(await as(C, `insert into public.interpret_requests (user_id, kind, language) values ('${C}', 'document', 'de')`)).err);
ok('Persian refused for now', !!(await as(C, `insert into public.interpret_requests (user_id, kind, language) values ('${C}', 'document', 'fa')`)).err);
ok('client cannot update directly', (await as(C, `update public.interpret_requests set status = 'confirmed' returning id`)).rows?.length === 0);
ok('client cannot confirm before an offer', !!(await as(C, `select public.client_interpret_step('${ir}', 'confirmed')`)).err);
ok('other client sees nothing', (await as(D, `select * from public.interpret_requests`)).rows.length === 0);
ok('staff offers', (await as(S, `update public.interpret_requests set status = 'offered', offer_name = 'Ali', offer_phone = '0176' where id = '${ir}' returning id`)).rows?.length === 1);
ok('client confirms offer', !(await as(C, `select public.client_interpret_step('${ir}', 'confirmed')`)).err);
ok('other client cannot cancel it', !!(await as(D, `select public.client_interpret_step('${ir}', 'cancelled')`)).err);

// translator partners (0004)
const T = '00000000-0000-0000-0000-0000000000a1';
const T2 = '00000000-0000-0000-0000-0000000000a2';
await db.exec(`insert into auth.users values ('${T}'), ('${T2}');`);
r = await as(T, `insert into public.provider_applications (user_id, kind, name, languages, plz, phone, german_level) values ('${T}', 'translator', 'Ali Hassan', '{ar}', '04315', '0176', 'c1') returning id`);
const pT = r.rows[0].id;
r = await as(T2, `insert into public.provider_applications (user_id, kind, name, languages, plz, german_level) values ('${T2}', 'translator', 'Ku Only', '{ku}', '04315', 'b1') returning id`);
const pT2 = r.rows[0].id;
await db.exec(`update public.provider_applications set german_level = 'c1', sworn = true where id = '${pT}'; update public.provider_applications set german_level = 'b1' where id = '${pT2}'`);
await as(S, `update public.provider_applications set status = 'approved'`);
ok('document without consent refused', !!(await as(C, `insert into public.interpret_requests (user_id, kind, language) values ('${C}', 'document', 'ar')`)).err);
r = await as(C, `insert into public.interpret_requests (user_id, kind, language, share_consent_at, pages) values ('${C}', 'document', 'ar', now(), 2) returning id`);
const doc = r.rows[0].id;
await db.exec(`insert into public.files (id, user_id, path, name, size_bytes) values ('00000000-0000-0000-0000-0000000000f2', '${C}', '${C}/z.jpg', 'z.jpg', 10)`);
ok('client attaches paper', !(await as(C, `insert into public.interpret_files values ('${doc}', '00000000-0000-0000-0000-0000000000f2')`)).err);
ok('arabic partner sees the open request', (await as(T, `select id from public.interpret_requests where id = '${doc}'`)).rows.length === 1);
ok('kurdish partner does not', (await as(T2, `select id from public.interpret_requests where id = '${doc}'`)).rows.length === 0);
ok('arabic partner may see the paper (consent)', (await as(T, `select * from public.interpret_files where request_id = '${doc}'`)).rows.length === 1);
ok('STAFF may NOT see the paper', (await as(S, `select * from public.interpret_files where request_id = '${doc}'`)).rows.length === 0);
ok('STAFF may NOT read the file row', (await as(S, `select * from public.files where id = '00000000-0000-0000-0000-0000000000f2'`)).rows.length === 0);
ok('kurdish partner cannot take it', !!(await as(T2, `select public.partner_take('${doc}', '1', null, '')`)).err);
ok('partner takes with price', !(await as(T, `select public.partner_take('${doc}', '60 €', current_date + 3, '')`)).err);
r = await as(C, `select status, offer_name, price from public.interpret_requests where id = '${doc}'`);
ok('client sees offer: ' + JSON.stringify(r.rows[0]), r.rows[0].status === 'offered' && r.rows[0].offer_name === 'Ali Hassan');
ok('second partner cannot take it any more', !!(await as(T2, `select public.partner_take('${doc}', '1', null, '')`)).err);
ok('client confirms', !(await as(C, `select public.client_interpret_step('${doc}', 'confirmed')`)).err);
r = await as(T, `insert into public.interpret_messages (request_id, author_id, by_role, body) values ('${doc}', '${T}', 'translator', 'fertig') returning id`);
const msg = r.rows?.[0]?.id;
ok('partner writes in the thread', !!msg);
ok('partner cannot pretend to be the client', !!(await as(T, `insert into public.interpret_messages (request_id, author_id, by_role) values ('${doc}', '${T}', 'client')`)).err);
ok('stranger cannot write', !!(await as(D, `insert into public.interpret_messages (request_id, author_id, by_role) values ('${doc}', '${D}', 'client')`)).err);
await db.exec(`insert into public.files (id, user_id, path, name, size_bytes) values ('00000000-0000-0000-0000-0000000000f3', '${T}', '${T}/u.pdf', 'u.pdf', 10)`);
ok('partner uploads translation', !(await as(T, `insert into public.interpret_message_files values ('${msg}', '00000000-0000-0000-0000-0000000000f3')`)).err);
r = await as(C, `select status from public.interpret_requests where id = '${doc}'`);
ok('upload = delivered', r.rows[0].status === 'delivered');
ok('client can read the translation file', (await as(C, `select * from public.files where id = '00000000-0000-0000-0000-0000000000f3'`)).rows.length === 1);
ok('staff cannot read the translation file', (await as(S, `select * from public.files where id = '00000000-0000-0000-0000-0000000000f3'`)).rows.length === 0);
ok('staff sees the thread text', (await as(S, `select * from public.interpret_messages where request_id = '${doc}'`)).rows.length === 1);
await db.exec(`update public.interpret_requests set finished_at = now() - interval '31 days' where id = '${doc}'`);
await db.exec(`select set_config('request.jwt.claim.sub', '', false)`);
r = await db.query(`select public.purge_interpret_files() as n`);
ok('30-day delete removed 2 files', r.rows[0].n === 2);
ok('client cannot run the delete job', !!(await as(C, `select public.purge_interpret_files()`)).err);

// founding partners (0005)
const T3 = '00000000-0000-0000-0000-0000000000a3';
await db.exec(`insert into auth.users values ('${T3}');`);
ok('applicant cannot give himself a free period', !!(await as(T3, `insert into public.provider_applications (user_id, kind, name, languages, plz, free_until, german_level) values ('${T3}', 'translator', 'Sara K', '{ar}', '04315', '2030-01-01', 'b2')`)).err);
r = await as(T3, `insert into public.provider_applications (user_id, kind, name, languages, plz, city, code, german_level) values ('${T3}', 'translator', 'Sara K', '{ar}', '01067', 'Dresden', 'SAR-1234', 'b2') returning id`);
const p3 = r.rows?.[0]?.id;
ok('partner from another city applies', !!p3);
ok('pending code not found', (await as(C, `select * from public.partner_by_code('sar 1234')`)).rows.length === 0);
await as(S, `update public.provider_applications set status = 'approved' where id = '${p3}'`);
r = await db.query(`select free_until - (greatest(current_date, date '2027-01-01')) as d, decided_at is not null as dec from public.provider_applications where id = '${p3}'`);
ok('approval sets 90 free days from launch: ' + JSON.stringify(r.rows[0]), r.rows[0].d === 90 && r.rows[0].dec === true);
r = await as(C, `select * from public.partner_by_code('sar 1234')`);
ok('client finds approved partner by code', r.rows.length === 1 && r.rows[0].name === 'Sara K');
ok('code result has no phone/other data', Object.keys(r.rows[0]).join(',') === 'id,name');
ok('short code guesses refused', (await as(C, `select * from public.partner_by_code('S')`)).rows.length === 0);
ok('bad code format refused', !!(await as(S, `update public.provider_applications set code = 'x' where id = '${p3}'`)).err);

// levels (0006): optional, no sorting (owner). Sara = Arabic B2, not sworn.
ok('translator without German level allowed', !(await as(T3, `insert into public.provider_applications (user_id, kind, name, languages, plz) values ('${T3}', 'translator', 'No Level', '{ar}', '04315')`)).err);
r = await as(C, `insert into public.interpret_requests (user_id, kind, language, share_consent_at, certified) values ('${C}', 'document', 'ar', now(), true) returning id`);
const cert = r.rows[0].id;
r = await as(C, `insert into public.interpret_requests (user_id, kind, language, starts_at, place, plz, medical) values ('${C}', 'appointment', 'ar', now() + interval '3 days', 'Klinik', '04103', true) returning id`);
const med = r.rows[0].id;
r = await as(T3, `select id from public.interpret_requests where status = 'searching'`);
const seen = r.rows.map((x) => x.id);
ok('B2 non-sworn sees certified + medical too (free choice)', seen.includes(cert) && seen.includes(med));
ok('B2 may take the medical one', !(await as(T3, `select public.partner_take('${med}', '30 €', null, '')`)).err);
ok('Kurdish-only partner still does not see Arabic', (await as(T2, `select id from public.interpret_requests where id = '${cert}'`)).rows.length === 0);
// 0012: public partners (approved only, safe columns), withdraw own pending
r = await as(C, `select * from public.public_partners`);
ok('approved partners are public', !r.err && r.rows.length >= 1 && !('user_id' in r.rows[0]) && !('free_until' in r.rows[0]));
r = await as(C, `insert into public.provider_applications (user_id, kind, name, languages, plz) values ('${C}', 'doctor', 'Dr C', '{}', '04315') returning id`);
const pendC = r.rows[0].id;
ok('pending application not public', !(await as(D, `select id from public.public_partners where id = '${pendC}'`)).rows.length);
ok('applicant withdraws pending application', (await as(C, `delete from public.provider_applications where id = '${pendC}' returning id`)).rows?.length === 1);
ok('approved application cannot be deleted by the partner', (await as(D, `delete from public.provider_applications where user_id = '${D}' and status = 'approved' returning id`)).rows?.length === 0);

// 0013: push tokens
const tok = 'tok-' + 'x'.repeat(30);
ok('client saves own phone token', !(await as(C, `select public.save_push_token('${tok}', 'android')`)).err);
ok('other client cannot read it', (await as(D, `select * from public.push_tokens`)).rows.length === 0);
ok('same phone, new account takes the token over', !(await as(D, `select public.save_push_token('${tok}', 'android')`)).err
  && (await as(D, `select user_id from public.push_tokens where token = '${tok}'`)).rows[0]?.user_id === D);
ok('bad platform refused', !!(await as(C, `select public.save_push_token('${tok}y', 'web')`)).err);

// 0015: clients cannot mark their own booking as paid
ok('client cannot set paid_at', (await as(D, `update public.bookings set paid_at = now(), status = 'confirmed' where user_id = '${D}' returning id`)).rows?.length === 0);

// 0016: optional office address, public only for approved partners
ok('partner address column exists', !(await as(D, `select address from public.public_partners`)).err);
ok('address longer than 200 refused', !!(await as(D, `update public.provider_applications set address = repeat('x', 201) where user_id = '${D}'`)).err
  || (await as(D, `update public.provider_applications set address = repeat('x', 201) where user_id = '${D}' returning id`)).rows?.length === 0);

// 0017 applied, then 0018: owner turned the second step OFF again.
const staffRowsAal1 = (await as(S, `select id from public.requests`, 'aal1')).rows.length;
ok('0017: staff without code sees none', staffRowsAal1 === 0);
await db.exec('reset role;');
await db.exec(mig('0018_staff_mfa_off.sql'));
ok('0018: staff with password only sees client requests',
  (await as(S, `select id from public.requests`, 'aal1')).rows.length > 0);
ok('0018: client still not staff', (await as(C, `select public.is_staff() as s`, 'aal1')).rows[0]?.s === false);

// 0019: price offers in a request
await db.exec('reset role;');
await db.exec(mig('0019_price_offers.sql'));
ok('staff sends an offer', !(await as(S, `insert into public.request_entries (request_id, author_id, kind, body, amount_cents) values ('${req}', '${S}', 'offer', 'Antrag', 4000)`)).err);
ok('offer without amount refused', !!(await as(S, `insert into public.request_entries (request_id, author_id, kind, body) values ('${req}', '${S}', 'offer', 'x')`)).err);
ok('client cannot send an offer', !!(await as(C, `insert into public.request_entries (request_id, author_id, kind, body, amount_cents) values ('${req}', '${C}', 'offer', 'x', 100)`)).err);
ok('client answers on own request', !(await as(C, `insert into public.request_entries (request_id, author_id, kind, answer) values ('${req}', '${C}', 'answer', 'office')`)).err);
ok('bad answer refused', !!(await as(C, `insert into public.request_entries (request_id, author_id, kind, answer) values ('${req}', '${C}', 'answer', 'free')`)).err);
ok('client cannot mark paid', !!(await as(C, `insert into public.request_entries (request_id, author_id, kind, answer, paid_at) values ('${req}', '${C}', 'answer', 'online', now())`)).err);
ok('other client cannot answer', !!(await as(D, `insert into public.request_entries (request_id, author_id, kind, answer) values ('${req}', '${D}', 'answer', 'no')`)).err);
ok('client reads the offer', (await as(C, `select amount_cents from public.request_entries where request_id = '${req}' and kind = 'offer'`)).rows[0]?.amount_cents === 4000);


// 0020: partner terms, rating, push triggers (push_hook stubbed: no pg_net here)
await db.exec('reset role;');
await db.exec(`create or replace function public.push_hook() returns trigger language plpgsql as $$ begin return new; end $$;`);
await db.exec(mig('0020_terms_rating_push.sql'));
const T4 = '00000000-0000-0000-0000-0000000000f4';
await db.exec(`insert into auth.users (id) values ('${T4}'); insert into public.profiles (id, role) values ('${T4}', 'client') on conflict do nothing;`);
ok('application without terms refused', !!(await as(T4, `insert into public.provider_applications (user_id, kind, name, languages, plz, german_level) values ('${T4}', 'translator', 'No Terms', '{ar}', '04315', 'b2')`)).err);
ok('application with terms accepted', !(await as(T4, `insert into public.provider_applications (user_id, kind, name, languages, plz, german_level, terms_version, terms_accepted_at) values ('${T4}', 'translator', 'With Terms', '{ar}', '04315', 'b2', '2026-11-23', now())`)).err);
ok('rating refused before done', !!(await as(C, `select public.rate_request('${req}', 1::smallint)`)).err);
await as(S, `insert into public.request_entries (request_id, author_id, kind, status) values ('${req}', '${S}', 'status', 'done')`);
ok('client rates a done request', !(await as(C, `select public.rate_request('${req}', 1::smallint)`)).err);
ok('other client cannot rate', !!(await as(D, `select public.rate_request('${req}', -1::smallint)`)).err);
ok('bad rating value refused', !!(await as(C, `select public.rate_request('${req}', 5::smallint)`)).err);
ok('rating stored', (await as(C, `select rating from public.requests where id = '${req}'`)).rows[0]?.rating === 1);

// 0021: chat read ticks + voice wave
await db.exec('reset role;');
await db.exec(mig('0021_chat_read_wave.sql'));
ok('client message with own read_at gets none', (await as(C, `insert into public.messages (client_id, sender_id, from_client, body, read_at) values ('${C}', '${C}', true, 'hallo', now()) returning read_at`)).rows?.[0]?.read_at === null);
ok('office reply', !(await as(S, `insert into public.messages (client_id, sender_id, from_client, body) values ('${C}', '${S}', false, 'ahlan')`)).err);
ok('bad wave refused', !!(await as(C, `insert into public.messages (client_id, sender_id, from_client, body, voice_wave) values ('${C}', '${C}', true, 'x', 'abc')`)).err);
ok('client cannot set read_at by update', ((await as(C, `update public.messages set read_at = now() returning id`)).rows?.length ?? 0) === 0);
ok('other client marks nothing', (await as(D, `select public.mark_chat_read('${C}') as n`)).rows?.[0]?.n === 0);
ok('client marks office line read', (await as(C, `select public.mark_chat_read('${C}') as n`)).rows?.[0]?.n === 1);
r = await as(C, `select from_client, read_at from public.messages where client_id = '${C}'`);
ok('own client lines still unread', r.rows.filter((x) => x.from_client).every((x) => x.read_at === null) && r.rows.some((x) => !x.from_client && x.read_at));
ok('staff marks client lines read', (await as(S, `select public.mark_chat_read('${C}') as n`)).rows?.[0]?.n >= 1);
ok('second mark changes nothing', (await as(S, `select public.mark_chat_read('${C}') as n`)).rows?.[0]?.n === 0);

// 0022: office records survive (staff profile cannot be deleted)
await db.exec('reset role;');
await db.exec(mig('0022_keep_office_records.sql'));
let delErr = null;
try { await db.exec(`delete from auth.users where id = '${S}'`); } catch (e) { delErr = e.message; }
ok('staff with office lines cannot be deleted', !!delErr && delErr.includes('office records'));
ok('office reply still there', (await db.query(`select count(*)::int n from public.messages where sender_id = '${S}'`)).rows[0].n >= 1);
const X = '00000000-0000-0000-0000-0000000000a9';
await db.exec(`insert into auth.users (id) values ('${X}'); insert into public.profiles (id, role) values ('${X}', 'client') on conflict do nothing;`);
await db.exec(`insert into public.messages (client_id, sender_id, from_client, body) values ('${X}', '${X}', true, 'bye')`);
let cErr = null;
try { await db.exec(`delete from auth.users where id = '${X}'`); } catch (e) { cErr = e.message; }
ok('client account still deletes with its lines', !cErr && (await db.query(`select count(*)::int n from public.messages where client_id = '${X}'`)).rows[0].n === 0);

// 0023: in-app voice calls (office rings a client)
await db.exec('reset role;');
await db.exec(`create or replace function public.push_hook() returns trigger language plpgsql as $$ begin return null; end $$;`);
await db.exec(mig('0023_calls.sql'));
await db.exec(`grant all on public.calls to authenticated;`);
const SDP = 'v=0 o=- 1 2 IN IP4 127.0.0.1 s=- t=0 0 m=audio';
ok('client cannot start a call', !!(await as(C, `select public.call_start('${D}', '${SDP}')`)).err);
ok('client cannot insert a call row', !!(await as(C, `insert into public.calls (client_id, offer) values ('${C}', '${SDP}')`)).err);
ok('staff cannot ring staff', !!(await as(S, `select public.call_start('${S}', '${SDP}')`)).err);
r = await as(S, `select public.call_start('${C}', '${SDP}') as id`);
const call = r.rows?.[0]?.id;
ok('staff rings client', !!call);
ok('second ring to the same client refused', !!(await as(S, `select public.call_start('${C}', '${SDP}')`)).err);
ok('client sees own call', (await as(C, `select id from public.calls`)).rows.length === 1);
ok('other client sees no call', (await as(D, `select id from public.calls`)).rows.length === 0);
ok('client cannot update the row', ((await as(C, `update public.calls set status = 'ended' returning id`)).rows?.length ?? 0) === 0);
ok('other client cannot answer', !!(await as(D, `select public.call_answer('${call}', '${SDP}')`)).err);
ok('other client cannot end it', !!(await as(D, `select public.call_end('${call}', 'ended')`)).err);
ok('client answers', !(await as(C, `select public.call_answer('${call}', '${SDP}')`)).err);
r = await as(S, `select status, answer is not null as has_answer, answered_at is not null as t from public.calls where id = '${call}'`);
ok('call active with answer', r.rows[0]?.status === 'active' && r.rows[0]?.has_answer && r.rows[0]?.t);
ok('answer twice refused', !!(await as(C, `select public.call_answer('${call}', '${SDP}')`)).err);
ok('decline during a live call counts as ended', (await as(C, `select public.call_end('${call}', 'declined') as s`)).rows?.[0]?.s === 'ended');
ok('second hang-up is harmless', (await as(S, `select public.call_end('${call}', 'ended') as s`)).rows?.[0]?.s === 'ended');
r = await as(S, `select public.call_start('${C}', '${SDP}') as id`);
const call2 = r.rows?.[0]?.id;
ok('new ring after the end', !!call2);
ok('client declines a ring', (await as(C, `select public.call_end('${call2}', 'declined') as s`)).rows?.[0]?.s === 'declined');
r = await as(S, `select public.call_start('${C}', '${SDP}') as id`);
const call3 = r.rows?.[0]?.id;
ok('office hang-up while ringing = missed', (await as(S, `select public.call_end('${call3}', 'declined') as s`)).rows?.[0]?.s === 'missed');
ok('bad end word refused', !!(await as(S, `select public.call_end('${(await as(S, `select public.call_start('${C}', '${SDP}') as id`)).rows[0].id}', 'boom')`)).err);
await db.exec(`update public.calls set created_at = now() - interval '2 minutes' where status = 'ringing'`);
ok('late answer refused', !!(await as(C, `select public.call_answer((select id from public.calls where status = 'ringing'), '${SDP}')`)).err);
ok('stale ring closed by the next start', !!(await as(S, `select public.call_start('${C}', '${SDP}') as id`)).rows?.[0]?.id);
ok('stale ring is now missed', (await db.query(`select count(*)::int n from public.calls where status = 'missed'`)).rows[0].n >= 2);
ok('anon cannot start', !!(await (async () => { await db.exec('reset role; set role anon;'); try { await db.query(`select public.call_start('${C}', '${SDP}')`); return null; } catch (e) { return e.message; } finally { await db.exec('reset role;'); } })()));
await db.exec(`insert into public.calls (client_id, staff_id, status, offer, created_at) values ('${D}', '${S}', 'ended', '${SDP}', now() - interval '13 months')`);
await as(S, `select public.call_start('${D}', '${SDP}')`);
ok('call logs older than 12 months deleted', (await db.query(`select count(*)::int n from public.calls where created_at < now() - interval '12 months'`)).rows[0].n === 0);
// client rings the office only at the time of a confirmed call consultation
await db.exec(`update public.calls set status = 'ended' where status in ('ringing', 'active')`);
ok('client cannot ring without a booking', !!(await as(C, `select public.call_start('${C}', '${SDP}')`)).err);
await db.exec(`set session_replication_role = replica;
insert into public.bookings (user_id, mode, minutes, topic, starts_at, ends_at, price_euro, status, pay_method)
  values ('${C}', 'call', 10, 'x', now() - interval '2 minutes', now() + interval '8 minutes', 10, 'awaitingPayment', 'online');
insert into public.bookings (user_id, mode, minutes, topic, starts_at, ends_at, price_euro, status, pay_method)
  values ('${D}', 'call', 10, 'x', now() + interval '3 hours', now() + interval '3 hours 10 minutes', 10, 'confirmed', 'online');
set session_replication_role = origin;`);
await db.exec(`set session_replication_role = replica;
insert into auth.users (id) values ('00000000-0000-0000-0000-0000000000b1');
insert into public.profiles (id, role) values ('00000000-0000-0000-0000-0000000000b1', 'client') on conflict do nothing;
insert into public.bookings (user_id, mode, minutes, topic, starts_at, ends_at, price_euro, status, pay_method)
  values ('00000000-0000-0000-0000-0000000000b1', 'call', 10, 'x', now() - interval '1 minute', now() + interval '9 minutes', 10, 'cancelled', 'online');
set session_replication_role = origin;`);
ok('cancelled call booking gives no call', !!(await as('00000000-0000-0000-0000-0000000000b1', `select public.call_start('00000000-0000-0000-0000-0000000000b1', '${SDP}')`)).err);
ok('other client still cannot ring (booking later)', !!(await as(D, `select public.call_start('${D}', '${SDP}')`)).err);
ok('client cannot ring for someone else', !!(await as(C, `select public.call_start('${D}', '${SDP}')`)).err);
r = await as(C, `select public.call_start('${C}', '${SDP}') as id`);
const cc = r.rows?.[0]?.id;
ok('client rings the office in the booking time', !!cc);
r = await as(S, `select caller, booking_id is not null as b, staff_id from public.calls where id = '${cc}'`);
ok('client call linked to the booking, no staff yet', r.rows[0]?.caller === 'client' && r.rows[0]?.b && r.rows[0]?.staff_id === null);
ok('client cannot answer own call', !!(await as(C, `select public.call_answer('${cc}', '${SDP}')`)).err);
ok('other client cannot answer', !!(await as(D, `select public.call_answer('${cc}', '${SDP}')`)).err);
ok('office answers the client call', !(await as(S, `select public.call_answer('${cc}', '${SDP}')`)).err);
ok('answering office becomes staff_id', (await as(S, `select staff_id from public.calls where id = '${cc}'`)).rows[0]?.staff_id === S);
ok('rating refused while live', !!(await as(C, `select public.call_rate('${cc}', 1::smallint)`)).err);
await as(S, `select public.call_end('${cc}', 'ended')`);
ok('other client cannot rate', !!(await as(D, `select public.call_rate('${cc}', 1::smallint)`)).err);
ok('office cannot rate', !!(await as(S, `select public.call_rate('${cc}', 1::smallint)`)).err);
ok('client rates the call', !(await as(C, `select public.call_rate('${cc}', 1::smallint)`)).err);
ok('rating only once', !!(await as(C, `select public.call_rate('${cc}', -1::smallint)`)).err);
r = await as(C, `select public.call_start('${C}', '${SDP}') as id`);
const cd = r.rows?.[0]?.id;
ok('office declines a client ring', (await as(S, `select public.call_end('${cd}', 'declined') as s`)).rows?.[0]?.s === 'declined');
ok('missed call cannot be rated', !!(await as(C, `select public.call_rate('${cd}', 1::smallint)`)).err);
r = await as(C, `select body, call_id, from_client from public.messages where call_id = '${cc}'`);
ok('chat got the call line with its length', r.rows.length === 1 && /^📞 \d+:\d\d$/.test(r.rows[0].body) && r.rows[0].from_client === true);
r = await as(C, `select body from public.messages where call_id = '${cd}'`);
ok('declined ring logged as declined', r.rows[0]?.body === '📞 declined');
ok('other client sees none of the call lines of C', (await as(D, `select id from public.messages where call_id is not null and client_id = '${C}'`)).rows.length === 0);
ok('client cannot fake a call line', !!(await as(C, `insert into public.messages (client_id, sender_id, from_client, body, call_id) values ('${C}', '${C}', true, '📞 9:99', '${cc}')`)).err);
ok('staff cannot fake a call line', !!(await as(S, `insert into public.messages (client_id, sender_id, from_client, body, call_id) values ('${C}', '${S}', false, '📞 9:99', '${cc}')`)).err);
ok('tiny offer refused', !!(await as(S, `select public.call_start('${D}', 'x')`)).err);

// 0024: functions tightened; triggers must still fire for normal users.
await db.exec('reset role;');
await db.exec(mig('0024_tighten_functions.sql'));
r = await db.query(`select count(*)::int n from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.prokind = 'f' and (p.proconfig is null or not exists (select 1 from unnest(p.proconfig) x where x like 'search_path=%'))
    and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')`);
ok('every public function has a search_path', r.rows[0].n === 0);
r = await db.query(`select count(*)::int n from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.prorettype = 'trigger'::regtype and has_function_privilege('authenticated', p.oid, 'execute')`);
ok('no trigger function executable by users', r.rows[0].n === 0);
ok('message insert still runs its triggers', (await as(C, `insert into public.messages (client_id, sender_id, from_client, body, read_at) values ('${C}', '${C}', true, 'after 0024', now()) returning read_at`)).rows?.[0]?.read_at === null);
ok('fake call line still refused', !!(await as(C, `insert into public.messages (client_id, sender_id, from_client, body, call_id) values ('${C}', '${C}', true, 'x', '${cc}')`)).err);
await db.exec(`update public.calls set status = 'ended' where status in ('ringing', 'active')`);
r = await as(S, `select public.call_start('${C}', '${SDP}') as id`);
const c24 = r.rows?.[0]?.id;
ok('call still starts after 0024', !!c24);
ok('call end still writes the chat line', (await as(S, `select public.call_end('${c24}', 'ended') as s`)).rows?.[0]?.s === 'missed'
  && (await db.query(`select count(*)::int n from public.messages where call_id = '${c24}'`)).rows[0].n === 1);
ok('purge not executable by users', !!(await as(S, `select public.purge_interpret_files()`)).err);
await db.exec('reset role;');
await db.exec(mig('0025_busy_slots_signed_in.sql'));
ok('signed-in user still sees busy times', !(await as(C, `select * from public.busy_slots(now() - interval '1 day', now() + interval '1 day')`)).err);
ok('visitor cannot read busy times', !!(await (async () => { await db.exec('reset role; set role anon;'); try { await db.query(`select * from public.busy_slots(now(), now() + interval '1 day')`); return null; } catch (e) { return e.message; } finally { await db.exec('reset role;'); } })()));
// 0026: speed (policies read the login once per query, every foreign key indexed)
await db.exec('reset role;');
await db.exec(mig('0026_speed.sql'));
r = await db.query(`select count(*)::int n from pg_policies where schemaname='public' and (coalesce(qual,'') || coalesce(with_check,'')) like '%auth.uid()%' and (coalesce(qual,'') || coalesce(with_check,'')) not ilike '%select auth.uid()%'`);
ok('every policy reads the login once per query', r.rows[0].n === 0);
r = await db.query(`select count(*)::int n from pg_constraint c join pg_class t on t.oid=c.conrelid join pg_namespace n on n.oid=t.relnamespace where c.contype='f' and n.nspname='public' and not exists (select 1 from pg_index i where i.indrelid=c.conrelid and array_to_string((i.indkey::int2[])[0:array_length(c.conkey,1)-1], ',') = array_to_string(c.conkey, ','))`);
ok('every foreign key has an index', r.rows[0].n === 0);
ok('client still reads own messages after 0026', (await as(C, `select id from public.messages`)).rows.length > 0);
ok('other client still reads nothing of C after 0026', (await as(D, `select id from public.messages where client_id = '${C}'`)).rows.length === 0);
ok('staff still reads all after 0026', (await as(S, `select id from public.messages where client_id = '${C}'`)).rows.length > 0);
// 0027: inactive accounts (privacy 7: deleted after 3 years, after notice)
await db.exec('reset role;');
await db.exec(`alter table auth.users add column if not exists created_at timestamptz not null default now(), add column if not exists last_sign_in_at timestamptz;
create table if not exists auth.sessions (id uuid primary key default gen_random_uuid(), user_id uuid, updated_at timestamptz, refreshed_at timestamp);`);
await db.exec(mig('0027_inactive_accounts.sql'));
const AD = '00000000-0000-0000-0000-0000000270ad', IX = '00000000-0000-0000-0000-0000000270a1', IY = '00000000-0000-0000-0000-0000000270a2';
await db.exec(`insert into auth.users (id, created_at, last_sign_in_at) values ('${AD}', now(), now()),
  ('${IX}', now() - interval '40 months', now() - interval '40 months'), ('${IY}', now() - interval '40 months', now() - interval '40 months');
set session_replication_role = replica; update public.profiles set role = 'admin' where id = '${AD}'; set session_replication_role = origin;
insert into auth.sessions (user_id, updated_at, refreshed_at) values ('${IY}', now() - interval '2 days', (now() - interval '1 day')::timestamp);`);
r = await db.query(`select public.inactive_warn() n`);
ok('3 years without activity -> one notice', r.rows[0].n === 1);
ok('notice is an office line in the inactive chat', (await db.query(`select 1 from public.messages where client_id = '${IX}' and not from_client and sender_id = '${AD}'`)).rows.length === 1);
ok('app that stays signed in (session refresh) counts as active', (await db.query(`select 1 from public.messages where client_id = '${IY}'`)).rows.length === 0);
ok('no second notice', (await db.query(`select public.inactive_warn() n`)).rows[0].n === 0);
ok('not deleted right after the notice', (await db.query(`select * from public.inactive_due()`)).rows.length === 0);
r = await db.query(`select * from public.inactive_due(now() + interval '29 days')`);
ok('deleted 28+ days after the notice', r.rows.length === 1 && Object.values(r.rows[0])[0] === IX);
await db.exec(`insert into auth.sessions (user_id, updated_at) values ('${IX}', now() + interval '1 day')`);
ok('opening the app after the notice cancels the delete', (await db.query(`select * from public.inactive_due(now() + interval '29 days')`)).rows.length === 0);
ok('office accounts are never due', (await db.query(`select * from public.inactive_due(now() + interval '20 years')`)).rows.every((x) => ![AD, S].includes(Object.values(x)[0])));
ok('client cannot run the delete list', !!(await as(C, `select * from public.inactive_due()`)).err);
ok('client cannot write notices', !!(await as(C, `select public.inactive_warn()`)).err);
console.log(fails ? `${fails} FAILED` : 'ALL OK');
