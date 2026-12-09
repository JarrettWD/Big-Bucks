// Record a market closure (Stage 12 block 1, item 6): the preview's words, the button only once
// the preview matches what's chosen, the real call's arguments, and the note box keeping focus
// while previews land (the Fix a close focus bug, 2026-11-21, must not come back here).
import { act, fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.fn();
vi.mock('../../lib/supabase', () => ({ supabase: { rpc: (...a: unknown[]) => rpc(...a) } }));

import RecordClosure from './RecordClosure';
import { TEXT, clockWords, closureArgs, tradeLine, type ClosureTrade } from './closureText';

const BUY: ClosureTrade = {
  request_id: 51,
  kid: 'Robin',
  is_test: false,
  fund: 'Dow Jones',
  side: 'buy',
  amount_cents: 1000,
  sell_all: false,
  title: 'The market was closed',
  body: 'The New York Stock Exchange was closed on Dec 7, so your Dow Jones buy will happen at the next close, on Dec 8.',
};

const settle = (ms: number) =>
  act(async () => {
    await vi.advanceTimersByTimeAsync(ms);
  });

function fill(kind: 'closed' | 'early') {
  fireEvent.change(screen.getByLabelText(TEXT.market), { target: { value: 'nyse' } });
  fireEvent.change(screen.getByLabelText(TEXT.day), { target: { value: '2026-12-07' } });
  if (kind === 'early') {
    fireEvent.click(screen.getByLabelText(TEXT.closedEarly));
    fireEvent.change(screen.getByLabelText(TEXT.time), { target: { value: '13:00' } });
  }
  fireEvent.change(screen.getByLabelText(TEXT.note), { target: { value: 'Snow day' } });
}

function show() {
  render(
    <MemoryRouter>
      <RecordClosure />
    </MemoryRouter>,
  );
}

beforeEach(() => {
  vi.useFakeTimers();
  rpc.mockReset();
});
afterEach(() => {
  vi.useRealTimers();
});

describe('Record a market closure: wording', () => {
  it('names each trade', () => {
    expect(tradeLine(BUY)).toBe('Dow Jones buy of $10.00');
    expect(
      tradeLine({ ...BUY, fund: 'TSX', side: 'sell', amount_cents: null, sell_all: true }),
    ).toBe('TSX sale of everything');
    expect(tradeLine({ ...BUY, side: 'sell', amount_cents: '2550' })).toBe(
      'Dow Jones sale of $25.50',
    );
  });
  it('writes the early-close time the way the log line does', () => {
    expect(clockWords('13:00')).toBe('1:00 pm');
    expect(clockWords('09:45')).toBe('9:45 am');
    expect(clockWords('12:30')).toBe('12:30 pm');
  });
  it('asks the database only once the market, day, kind (and time) and a reason are chosen', () => {
    const f = { market: 'nyse', day: '2026-12-07', kind: 'closed' as const, time: '', note: 'x' };
    expect(closureArgs(f)).toEqual({ market: 'nyse', date: '2026-12-07', note: 'x' });
    expect(closureArgs({ ...f, note: '  ' })).toBeNull();
    expect(closureArgs({ ...f, market: '' })).toBeNull();
    expect(closureArgs({ ...f, kind: 'early' })).toBeNull();
    expect(closureArgs({ ...f, kind: 'early', time: '13:00' })).toEqual({
      market: 'nyse',
      date: '2026-12-07',
      closes_at: '13:00',
      note: 'x',
    });
  });
});

describe('Record a market closure: the screen', () => {
  it('shows each moving trade with her notice and the log line, then records it', async () => {
    rpc.mockImplementation(async (fn: string) =>
      fn === 'parent_change_preview'
        ? {
            data: {
              problem: null,
              summary: 'Recorded that the New York Stock Exchange was closed on Dec 7: Snow day.',
              notices: [{ title: BUY.title, body: BUY.body, kids: 1, on: null }],
              facts: { moving: [BUY, { ...BUY, request_id: 52, kid: 'Test Kid', is_test: true }] },
            },
            error: null,
          }
        : { data: null, error: null },
    );
    show();
    const yes = screen.getByRole('button', { name: TEXT.yes });
    expect(yes).toHaveProperty('disabled', true);
    expect(screen.getByText(TEXT.waiting)).toBeTruthy();

    fill('closed');
    await settle(500);
    expect(rpc).toHaveBeenLastCalledWith('parent_change_preview', {
      p_action: 'record_market_closure',
      p_args: { market: 'nyse', date: '2026-12-07', note: 'Snow day', version: 0 },
    });
    expect(screen.getByText(TEXT.moving)).toBeTruthy();
    expect(screen.getAllByText(BUY.body!)).toHaveLength(2);
    expect(screen.getByText(TEXT.sees('Robin'))).toBeTruthy();
    expect(screen.getByText(TEXT.testTag)).toBeTruthy();
    expect(
      screen.getByText('Recorded that the New York Stock Exchange was closed on Dec 7: Snow day.'),
    ).toBeTruthy();
    expect(yes).toHaveProperty('disabled', false);

    fireEvent.click(yes);
    await settle(0);
    expect(rpc).toHaveBeenCalledWith('record_market_closure', {
      p_market: 'nyse',
      p_date: '2026-12-07',
      p_note: 'Snow day',
    });
    expect(
      screen.getByText(
        TEXT.done('Recorded that the New York Stock Exchange was closed on Dec 7: Snow day.'),
      ),
    ).toBeTruthy();
  });

  it('an early close lists the trades that still happen, and sends the time', async () => {
    rpc.mockImplementation(async (fn: string) =>
      fn === 'parent_change_preview'
        ? {
            data: {
              problem: null,
              summary:
                'Recorded that the New York Stock Exchange closed early on Dec 7 at 1:00 pm Toronto time: Snow day.',
              notices: [],
              facts: { moving: [], staying: [{ ...BUY, fund: 'Nasdaq-100' }] },
            },
            error: null,
          }
        : { data: null, error: null },
    );
    show();
    fill('early');
    await settle(500);
    expect(screen.getByText(TEXT.noMovingEarly)).toBeTruthy();
    expect(screen.getByText(TEXT.staying('1:00 pm'))).toBeTruthy();
    expect(screen.getByText('Nasdaq-100 buy of $10.00', { exact: false })).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: TEXT.yes }));
    await settle(0);
    expect(rpc).toHaveBeenCalledWith('record_early_close', {
      p_market: 'nyse',
      p_date: '2026-12-07',
      p_closes_at: '13:00',
      p_note: 'Snow day',
    });
  });

  it('shows the database’s refusal as written, and the button stays off', async () => {
    rpc.mockResolvedValue({
      data: {
        problem:
          'There’s already a close for New York Stock Exchange on Dec 7, so the market was open that day.',
        summary: null,
        notices: [],
        facts: null,
      },
      error: null,
    });
    show();
    fill('closed');
    await settle(500);
    expect(screen.getByRole('alert').textContent).toBe(
      'There’s already a close for New York Stock Exchange on Dec 7, so the market was open that day.',
    );
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', true);
  });

  it('keeps the same reason box, focused, while previews land between keystrokes', async () => {
    rpc.mockResolvedValue({
      data: { problem: null, summary: 'Recorded.', notices: [], facts: { moving: [] } },
      error: null,
    });
    show();
    fill('closed');
    const box = screen.getByLabelText(TEXT.note) as HTMLInputElement;
    box.focus();
    const words = 'National day of mourning';
    for (let i = 1; i <= words.length; i++) {
      fireEvent.change(box, { target: { value: words.slice(0, i) } });
      await settle(i % 3 === 0 ? 450 : 100);
      expect(screen.getByLabelText(TEXT.note)).toBe(box);
      expect(document.activeElement).toBe(box);
    }
    expect(box.value).toBe(words);
  });
});

describe('Record a market closure: who can see the reason', () => {
  it('says the girls can see it (R5: market_holidays.name stays readable to them)', () => {
    rpc.mockResolvedValue({ data: null, error: null });
    show();
    const help = document.getElementById(
      screen.getByLabelText(TEXT.note).getAttribute('aria-describedby') ?? '',
    );
    expect(help?.textContent).toContain('The girls can see this.');
  });
});
