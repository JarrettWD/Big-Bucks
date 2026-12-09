// kid-login's logic, apart from Supabase itself, so Vitest can test every answer it gives
// (R6, T2). The Edge Function (kid-login/index.ts) only connects these steps to the
// database and to Supabase Auth.
//
// 1. Look up the username (server-only database function): is it a kid, her
//    login id and hidden email, and is it locked for this device?
// 2. If it's a kid and not locked, turn the PIN into her Supabase Auth password
//    (kid_auth_password, a keyed hash only the server can work out) and sign in.
// 3. Record the attempt. 5 wrong PINs in a row lock this device out of the
//    username; 20 in a day from any devices lock it for everyone. A lock lasts 15
//    minutes; another within 24 hours lasts an hour, never longer, and a right PIN
//    starts that over. Dad is alerted and can unlock her (all decided in the database).
// 3b. If Dad reset her PIN, what she types is his one-time code: with the right
//    code she chooses a new PIN (new_pin) and is signed in with it.
// 4. On success, hand back a normal Supabase session.
//
// Unknown usernames and the parent's username get the same answer as a wrong
// PIN, and every failure takes the same time, so this door never reveals which
// usernames exist.

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

/** Every failure answers no sooner than this after the request arrived. */
export const FAILURE_MS = 1500;

export function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

/**
 * The caller's IP address, from the headers the platform sets itself. A caller can
 * write its own X-Forwarded-For, but proxies only ever add to its end, so its last
 * entry is the one our side saw; cf-connecting-ip and x-real-ip are set by the
 * platform when present (second audit, 2026-10-08; checked on production: RUNBOOK).
 */
export function clientAddress(req: Request): string {
  const set = req.headers.get('cf-connecting-ip') ?? req.headers.get('x-real-ip');
  if (set) return set.trim().slice(0, 100);
  const forwarded = (req.headers.get('x-forwarded-for') ?? '').split(',');
  return (forwarded[forwarded.length - 1] ?? '').trim().slice(0, 100);
}

/** A PIN is exactly 6 digits. */
export function looksLikePin(s: string): boolean {
  return /^\d{6}$/.test(s);
}

export interface Precheck {
  is_kid: boolean;
  user_id: string | null;
  email: string | null;
  reset_pending: boolean;
  locked_until: string | null;
}

export interface Session {
  access_token: string;
  refresh_token: string;
}

/** What signing in with Supabase Auth gave: a session, a wrong password (400), or something else. */
export type SignInResult = { session: Session } | { session: null; errorStatus: number | null };

/** The outside calls kid-login makes. Each returns null (or throws) when the call itself failed. */
export interface KidLoginDeps {
  precheck(username: string, client: string): Promise<Precheck | null>;
  checkResetCode(userId: string, code: string): Promise<boolean | null>;
  finishReset(userId: string, code: string, newPin: string): Promise<boolean>;
  authPassword(userId: string, pin: string): Promise<string | null>;
  signIn(email: string, password: string): Promise<SignInResult>;
  recordAttempt(
    username: string,
    succeeded: boolean,
    client: string,
  ): Promise<{ locked_until: string | null; tries_left: number } | null>;
  /** Waits; the tests pass one that doesn't. */
  sleep(ms: number): Promise<void>;
  now(): number;
}

export async function handleKidLogin(req: Request, deps: KidLoginDeps): Promise<Response> {
  const started = deps.now();
  const fail = async (status: number, body: Record<string, unknown>) => {
    const wait = FAILURE_MS - (deps.now() - started);
    if (wait > 0) await deps.sleep(wait);
    return reply(status, body);
  };

  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return reply(405, { error: 'method' });

  let username = '';
  let pin = '';
  let newPin: string | null = null;
  try {
    const body = await req.json();
    username = String(body?.username ?? '').slice(0, 100);
    pin = String(body?.pin ?? '');
    newPin = body?.new_pin == null ? null : String(body.new_pin);
  } catch {
    return fail(400, { error: 'bad_request' });
  }
  if (username.trim() === '') return fail(400, { error: 'bad_request' });

  const client = clientAddress(req);
  const check = await deps.precheck(username, client);
  if (!check) return fail(500, { error: 'server' });
  if (check.locked_until) return fail(423, { error: 'locked', locked_until: check.locked_until });

  // Try the PIN only for a kid, and only if it looks like a PIN.
  let session: Session | null = null;
  if (check.is_kid && check.email && check.user_id && looksLikePin(pin)) {
    let signInPin: string | null = pin;
    let pinJustSet = false;
    if (check.reset_pending) {
      // Dad reset her PIN: what she typed must be his one-time code. A wrong code
      // counts as a wrong PIN. With the right code she chooses a new PIN.
      const ok = await deps.checkResetCode(check.user_id, pin);
      if (ok === null) return fail(500, { error: 'server' });
      signInPin = null;
      if (ok) {
        // These two answers come back quickly and aren't recorded as attempts: they only
        // happen with Dad's right code, so they reveal nothing a guesser could use.
        if (newPin === null) return reply(409, { error: 'new_pin_needed' });
        if (!looksLikePin(newPin) || newPin === pin) return reply(400, { error: 'bad_new_pin' });
        if (!(await deps.finishReset(check.user_id, pin, newPin)))
          return fail(500, { error: 'server' });
        signInPin = newPin;
        pinJustSet = true;
      }
    }
    if (signInPin !== null) {
      const pw = await deps.authPassword(check.user_id, signInPin);
      if (typeof pw !== 'string') return fail(500, { error: 'server' });
      const signed = await deps.signIn(check.email, pw);
      if (signed.session) {
        session = signed.session;
      } else if (signed.errorStatus !== null && signed.errorStatus !== 400) {
        // Not a wrong PIN (Auth is down, rate limited…): don't count it against her. If her
        // new PIN was just saved, say so: next time she signs in with it.
        return fail(503, { error: pinJustSet ? 'pin_set_try_again' : 'try_later' });
      }
    }
  }

  const result = await deps.recordAttempt(username, session !== null, client);
  if (!result) return fail(500, { error: 'server' });

  if (result.locked_until) return fail(423, { error: 'locked', locked_until: result.locked_until });
  if (!session) return fail(401, { error: 'wrong', tries_left: result.tries_left });
  return reply(200, { session });
}
