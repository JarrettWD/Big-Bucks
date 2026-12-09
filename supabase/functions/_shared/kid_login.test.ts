// kid-login's answers, one test per branch (R6, T2). The database and Supabase Auth are
// replaced by fakes; the real ones are covered by the end-to-end sign-in tests.
import { describe, expect, it } from 'vitest';
import {
  clientAddress,
  FAILURE_MS,
  handleKidLogin,
  looksLikePin,
  type KidLoginDeps,
  type Precheck,
} from './kid_login.ts';

const KID: Precheck = {
  is_kid: true,
  user_id: 'u1',
  email: 'kid@test.invalid',
  reset_pending: false,
  locked_until: null,
};
const SESSION = { access_token: 'a', refresh_token: 'r' };

/** Fakes for every outside call: by default a kid whose PIN is 123456. Records what was called. */
function fakes(over: Partial<KidLoginDeps> = {}, pre: Partial<Precheck> = {}) {
  const calls: string[] = [];
  const slept: number[] = [];
  let clock = 1000;
  const deps: KidLoginDeps = {
    precheck: async () => {
      calls.push('precheck');
      return { ...KID, ...pre };
    },
    checkResetCode: async (_u, code) => {
      calls.push('checkResetCode');
      return code === '999999';
    },
    finishReset: async () => {
      calls.push('finishReset');
      return true;
    },
    authPassword: async (_u, pin) => {
      calls.push('authPassword:' + pin);
      return 'pw-' + pin;
    },
    signIn: async (_e, pw) => {
      calls.push('signIn');
      return pw === 'pw-123456' || pw === 'pw-654321'
        ? { session: SESSION }
        : { session: null, errorStatus: 400 };
    },
    recordAttempt: async (_u, ok) => {
      calls.push('record:' + ok);
      return { locked_until: null, tries_left: ok ? 5 : 4 };
    },
    sleep: async (ms) => {
      slept.push(ms);
    },
    now: () => (clock += 10),
    ...over,
  };
  return { deps, calls, slept };
}

function post(body: unknown, headers: Record<string, string> = {}): Request {
  return new Request('http://local/kid-login', {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });
}

async function answer(res: Response) {
  return { status: res.status, body: await res.json() };
}

describe('kid-login: the door', () => {
  it('answers OPTIONS for the browser, without calling anything', async () => {
    const f = fakes();
    const res = await handleKidLogin(new Request('http://local', { method: 'OPTIONS' }), f.deps);
    expect(res.status).toBe(200);
    expect(res.headers.get('Access-Control-Allow-Origin')).toBe('*');
    expect(f.calls).toEqual([]);
  });

  it('refuses anything but POST', async () => {
    const f = fakes();
    const res = await handleKidLogin(new Request('http://local', { method: 'GET' }), f.deps);
    expect(await answer(res)).toEqual({ status: 405, body: { error: 'method' } });
  });

  it('400 for a body that isn’t JSON, after the usual wait', async () => {
    const f = fakes();
    const res = await handleKidLogin(post('not json'), f.deps);
    expect(await answer(res)).toEqual({ status: 400, body: { error: 'bad_request' } });
    expect(f.calls).toEqual([]);
    expect(f.slept.length).toBe(1);
  });

  it('400 for a blank username', async () => {
    const f = fakes();
    const res = await handleKidLogin(post({ username: '   ', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({ status: 400, body: { error: 'bad_request' } });
    expect(f.calls).toEqual([]);
  });
});

describe('kid-login: signing in', () => {
  it('200 with a session for the right PIN, and records a success', async () => {
    const f = fakes();
    const res = await handleKidLogin(post({ username: 'kid', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({ status: 200, body: { session: SESSION } });
    expect(f.calls).toEqual(['precheck', 'authPassword:123456', 'signIn', 'record:true']);
    expect(f.slept).toEqual([]);
  });

  it('401 with tries left for a wrong PIN, and records a failure', async () => {
    const f = fakes();
    const res = await handleKidLogin(post({ username: 'kid', pin: '000000' }), f.deps);
    expect(await answer(res)).toEqual({ status: 401, body: { error: 'wrong', tries_left: 4 } });
    expect(f.calls).toEqual(['precheck', 'authPassword:000000', 'signIn', 'record:false']);
  });

  it('a PIN that isn’t 6 digits is never tried, but still counts as wrong', async () => {
    const f = fakes();
    const res = await handleKidLogin(post({ username: 'kid', pin: '12345' }), f.deps);
    expect((await answer(res)).status).toBe(401);
    expect(f.calls).toEqual(['precheck', 'record:false']);
  });

  it('an unknown username or the parent’s gets the same answer as a wrong PIN', async () => {
    const f = fakes({
      precheck: async () => ({ ...KID, is_kid: false, user_id: null, email: null }),
    });
    const res = await handleKidLogin(post({ username: 'nobody', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({ status: 401, body: { error: 'wrong', tries_left: 4 } });
  });

  it('every failure waits until FAILURE_MS after the request arrived', async () => {
    const f = fakes();
    await handleKidLogin(post({ username: 'kid', pin: '000000' }), f.deps);
    expect(f.slept.length).toBe(1);
    expect(f.slept[0]).toBeGreaterThan(0);
    expect(f.slept[0]).toBeLessThan(FAILURE_MS);
  });
});

describe('kid-login: locks', () => {
  it('423 before trying the PIN when this device is already locked out', async () => {
    const f = fakes({}, { locked_until: '2029-01-01T10:15:00Z' });
    const res = await handleKidLogin(post({ username: 'kid', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({
      status: 423,
      body: { error: 'locked', locked_until: '2029-01-01T10:15:00Z' },
    });
    expect(f.calls).toEqual(['precheck']);
  });

  it('423 when this wrong PIN is the one that locks it', async () => {
    const f = fakes({
      recordAttempt: async () => ({ locked_until: '2029-01-01T10:15:00Z', tries_left: 0 }),
    });
    const res = await handleKidLogin(post({ username: 'kid', pin: '000000' }), f.deps);
    expect(await answer(res)).toEqual({
      status: 423,
      body: { error: 'locked', locked_until: '2029-01-01T10:15:00Z' },
    });
  });
});

describe('kid-login: after Dad resets her PIN', () => {
  const RESET = { reset_pending: true };

  it('409 asks for a new PIN when Dad’s code is right; nothing is recorded', async () => {
    const f = fakes({}, RESET);
    const res = await handleKidLogin(post({ username: 'kid', pin: '999999' }), f.deps);
    expect(await answer(res)).toEqual({ status: 409, body: { error: 'new_pin_needed' } });
    expect(f.calls).toEqual(['precheck', 'checkResetCode']);
    expect(f.slept).toEqual([]);
  });

  it('400 for a new PIN that isn’t 6 digits, or is the same as the code', async () => {
    for (const newPin of ['12345', '999999']) {
      const f = fakes({}, RESET);
      const res = await handleKidLogin(
        post({ username: 'kid', pin: '999999', new_pin: newPin }),
        f.deps,
      );
      expect(await answer(res)).toEqual({ status: 400, body: { error: 'bad_new_pin' } });
      expect(f.calls).toEqual(['precheck', 'checkResetCode']);
    }
  });

  it('200: the right code and a good new PIN save it and sign her in with it', async () => {
    const f = fakes({}, RESET);
    const res = await handleKidLogin(
      post({ username: 'kid', pin: '999999', new_pin: '654321' }),
      f.deps,
    );
    expect(await answer(res)).toEqual({ status: 200, body: { session: SESSION } });
    expect(f.calls).toEqual([
      'precheck',
      'checkResetCode',
      'finishReset',
      'authPassword:654321',
      'signIn',
      'record:true',
    ]);
  });

  it('a wrong code counts as a wrong PIN, and her old PIN isn’t tried', async () => {
    const f = fakes({}, RESET);
    const res = await handleKidLogin(post({ username: 'kid', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({ status: 401, body: { error: 'wrong', tries_left: 4 } });
    expect(f.calls).toEqual(['precheck', 'checkResetCode', 'record:false']);
  });
});

describe('kid-login: when something else goes wrong', () => {
  it('503 "try later" when Auth fails for a reason that isn’t a wrong PIN; nothing is recorded', async () => {
    const f = fakes({ signIn: async () => ({ session: null, errorStatus: 429 }) });
    const res = await handleKidLogin(post({ username: 'kid', pin: '123456' }), f.deps);
    expect(await answer(res)).toEqual({ status: 503, body: { error: 'try_later' } });
    expect(f.calls).toEqual(['precheck', 'authPassword:123456']);
  });

  it('503 "PIN set, try again" when her new PIN was saved but Auth then failed', async () => {
    const f = fakes({
      precheck: async () => ({ ...KID, reset_pending: true }),
      signIn: async () => ({ session: null, errorStatus: 0 }),
    });
    const res = await handleKidLogin(
      post({ username: 'kid', pin: '999999', new_pin: '654321' }),
      f.deps,
    );
    expect(await answer(res)).toEqual({ status: 503, body: { error: 'pin_set_try_again' } });
  });

  it('500 when any database call fails', async () => {
    const cases: Partial<KidLoginDeps>[] = [
      { precheck: async () => null },
      { authPassword: async () => null },
      { recordAttempt: async () => null },
      { precheck: async () => ({ ...KID, reset_pending: true }), checkResetCode: async () => null },
      { precheck: async () => ({ ...KID, reset_pending: true }), finishReset: async () => false },
    ];
    for (const over of cases) {
      const f = fakes(over);
      const res = await handleKidLogin(
        post({ username: 'kid', pin: '999999', new_pin: '654321' }),
        f.deps,
      );
      expect(await answer(res)).toEqual({ status: 500, body: { error: 'server' } });
    }
  });
});

describe('kid-login: helpers', () => {
  it('a PIN is exactly 6 digits', () => {
    expect(looksLikePin('012345')).toBe(true);
    expect(looksLikePin('12345')).toBe(false);
    expect(looksLikePin('1234567')).toBe(false);
    expect(looksLikePin('12345a')).toBe(false);
  });

  it('the caller’s address: the platform’s header first, else the last X-Forwarded-For entry', () => {
    const req = (h: Record<string, string>) => new Request('http://local', { headers: h });
    expect(clientAddress(req({ 'cf-connecting-ip': ' 1.1.1.1 ', 'x-real-ip': '2.2.2.2' }))).toBe(
      '1.1.1.1',
    );
    expect(clientAddress(req({ 'x-real-ip': '2.2.2.2', 'x-forwarded-for': '3.3.3.3' }))).toBe(
      '2.2.2.2',
    );
    expect(clientAddress(req({ 'x-forwarded-for': '9.9.9.9, 4.4.4.4' }))).toBe('4.4.4.4');
    expect(clientAddress(req({}))).toBe('');
  });
});
