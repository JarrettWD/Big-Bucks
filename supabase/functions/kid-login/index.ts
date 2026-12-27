// kid-login: a kid signs in with her username and 6-digit PIN.
//
// What it decides, and why, is in ../_shared/kid_login.ts, with a Vitest test for every
// answer it gives (R6, T2). This file only connects those steps to the database and to
// Supabase Auth.
//
// Her Auth password is never her PIN, so guessing PINs straight against
// Supabase Auth (skipping this door and its lockout) can't work (pre-launch
// audit, 2026-10-08).
//
// Nothing here is personal: usernames and emails live only in the database, and the
// device's IP address is only ever stored as a keyed hash.
//
// Runs with verify_jwt = false (see supabase/config.toml): it's the way in, so
// callers aren't signed in yet. It only ever uses the service role inside.

import { createClient } from 'npm:@supabase/supabase-js@2';
import { handleKidLogin, type Precheck } from '../_shared/kid_login.ts';

Deno.serve((req) => {
  const url = Deno.env.get('SUPABASE_URL')!;
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
  const server = createClient(url, serviceKey, { auth: { persistSession: false } });

  return handleKidLogin(req, {
    async precheck(username, client) {
      const pre = await server.rpc('login_precheck', { p_username: username, p_client: client });
      return pre.error ? null : (pre.data as Precheck);
    },
    async checkResetCode(userId, code) {
      const ok = await server.rpc('check_pin_reset_code', { p_user_id: userId, p_code: code });
      return ok.error ? null : ok.data === true;
    },
    async finishReset(userId, code, newPin) {
      const done = await server.rpc('finish_pin_reset', {
        p_user_id: userId,
        p_code: code,
        p_new_pin: newPin,
      });
      return !done.error;
    },
    async authPassword(userId, pin) {
      const pw = await server.rpc('kid_auth_password', { p_user_id: userId, p_pin: pin });
      return !pw.error && typeof pw.data === 'string' ? pw.data : null;
    },
    async signIn(email, password) {
      const signer = createClient(url, anonKey, { auth: { persistSession: false } });
      const { data, error } = await signer.auth.signInWithPassword({ email, password });
      if (!error && data.session) {
        return {
          session: {
            access_token: data.session.access_token,
            refresh_token: data.session.refresh_token,
          },
        };
      }
      // A wrong password is a 400; anything else (Auth down, rate limited…) isn't her fault.
      return { session: null, errorStatus: error ? (error.status ?? 0) : null };
    },
    async recordAttempt(username, succeeded, client) {
      const rec = await server.rpc('record_login_attempt', {
        p_username: username,
        p_succeeded: succeeded,
        p_client: client,
      });
      return rec.error ? null : (rec.data as { locked_until: string | null; tries_left: number });
    },
    sleep: (ms) => new Promise((r) => setTimeout(r, ms)),
    now: () => Date.now(),
  });
});
