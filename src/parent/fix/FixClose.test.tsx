// Dad, 2026-11-21 (applying the 23 fixes): "The official close" box lost focus after every
// keystroke, on his phone and PC. Each keystroke asked for a new preview, the card waited for it
// and vanished in between. This types a full price one key at a time, with previews landing
// mid-typing and one failing, and checks the box is the same one, still focused, every time.
import { act, fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.fn();
vi.mock('../../lib/supabase', () => ({ supabase: { rpc: (...a: unknown[]) => rpc(...a) } }));

import FixClose from './FixClose';
import { TEXT } from './fixCloseText';

/** What close_fix_preview answers: the stored Dow close for Nov 20 (as fmt_money4 writes it). */
function preview(close: string | null) {
  return {
    fund_id: 'dow',
    fund_name: 'Dow Jones',
    date: '2026-11-20',
    day_words: 'Nov 20',
    old_close_words: '$480.8600',
    fetched_words: 'Nov 20 at 9:00 pm',
    final: true,
    new_close_words:
      close === null ? null : `$${close}${'0'.repeat(4 - (close.split('.')[1] ?? '').length)}`,
    adjustments: [],
  };
}

const settle = (ms: number) =>
  act(async () => {
    await vi.advanceTimersByTimeAsync(ms);
  });

beforeEach(() => {
  vi.useFakeTimers();
  rpc.mockReset();
});
afterEach(() => {
  vi.useRealTimers();
});

describe('Fix a close: typing the official close', () => {
  it('keeps the same box, focused, while a full price is typed digit by digit', async () => {
    let calls = 0;
    rpc.mockImplementation(async (_fn: string, a: { p_close: string | null }) => {
      calls += 1;
      // One preview fails part-way through: the box must stay put even then.
      if (calls === 3) return { data: null, error: { message: 'Something went wrong.' } };
      return { data: preview(a.p_close), error: null };
    });
    render(
      <MemoryRouter initialEntries={['/parent/fix-close?fund=dow&date=2026-11-20']}>
        <FixClose />
      </MemoryRouter>,
    );
    await settle(500);
    expect(screen.getByText(/^Stored close for Nov 20: \$480\.86 \(/)).toBeTruthy();

    const box = screen.getByLabelText(TEXT.official) as HTMLInputElement;
    box.focus();
    const price = '481.08';
    for (let i = 1; i <= price.length; i++) {
      fireEvent.change(box, { target: { value: price.slice(0, i) } });
      // Some keys come quicker than the 400 ms wait, some slower, so previews land mid-typing.
      await settle(i % 2 === 0 ? 450 : 100);
      const now = screen.getByLabelText(TEXT.official);
      expect(now).toBe(box);
      expect(document.activeElement).toBe(box);
      expect(box.value).toBe(price.slice(0, i));
      // The stored close stays on screen too, never "Checking…" between keys.
      expect(screen.getByText(/^Stored close for Nov 20: \$480\.86 \(/)).toBeTruthy();
    }

    fireEvent.change(screen.getByLabelText(TEXT.source), {
      target: { value: 'Yahoo Finance daily history' },
    });
    await settle(500);
    expect(screen.getByText('Dow Jones, Nov 20: $480.86 → $481.08')).toBeTruthy();
    // R2: Yes waits for the close typed again.
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', true);
    fireEvent.change(screen.getByLabelText(TEXT.again), { target: { value: '481.08' } });
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', false);
  });

  it('asks the database about a price only once it has at most 2 decimals', async () => {
    rpc.mockImplementation(async (_fn: string, a: { p_close: string | null }) => ({
      data: preview(a.p_close),
      error: null,
    }));
    render(
      <MemoryRouter initialEntries={['/parent/fix-close?fund=dow&date=2026-11-20']}>
        <FixClose />
      </MemoryRouter>,
    );
    await settle(500);
    const box = screen.getByLabelText(TEXT.official);
    fireEvent.change(box, { target: { value: '481.085' } });
    await settle(500);
    expect(screen.getByText(TEXT.officialBad)).toBeTruthy();
    expect(rpc).toHaveBeenLastCalledWith('close_fix_preview', {
      p_fund_id: 'dow',
      p_date: '2026-11-20',
      p_close: null,
    });
  });
});

// R2, Half A (Dad and Moose, Dec 11): the close is typed twice; the screen and the database both check they match.
describe('Fix a close: typing the close twice', () => {
  async function fill(again: string) {
    render(
      <MemoryRouter initialEntries={['/parent/fix-close?fund=dow&date=2026-11-20']}>
        <FixClose />
      </MemoryRouter>,
    );
    await settle(500);
    fireEvent.change(screen.getByLabelText(TEXT.official), { target: { value: '$481.08' } });
    fireEvent.change(screen.getByLabelText(TEXT.source), { target: { value: 'Yahoo' } });
    await settle(500);
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', true);
    fireEvent.change(screen.getByLabelText(TEXT.again), { target: { value: again } });
  }

  it('sends both closes as the typed text, never as numbers', async () => {
    rpc.mockImplementation(async (fn: string, a: { p_close: string | null }) =>
      fn === 'close_fix_preview'
        ? { data: preview(a.p_close), error: null }
        : { data: null, error: null },
    );
    await fill('481.08');
    fireEvent.click(screen.getByRole('button', { name: TEXT.yes }));
    await settle(10);
    expect(rpc).toHaveBeenCalledWith('correct_fund_price', {
      p_fund_id: 'dow',
      p_date: '2026-11-20',
      p_close: '481.08',
      p_close_again: '481.08',
      p_note: 'Yahoo',
    });
    expect(
      screen.getByText(/^Done\. The Dow Jones close for Nov 20 is now \$481\.08/),
    ).toBeTruthy();
    expect((screen.getByLabelText(TEXT.again) as HTMLInputElement).value).toBe('');
  });

  // Dad, Jan 2, 2027 (on production): with 700 and 710 typed, Yes was on and nothing said they
  // differed. The database refuses the pair, but the screen must catch the slip first.
  const noMatch = 'The two closes don’t match. Check both, and type them again.';
  const yes = () => screen.getByRole('button', { name: TEXT.yes });
  const previewOnly = () =>
    rpc.mockImplementation(async (fn: string, a: { p_close: string | null }) =>
      fn === 'close_fix_preview'
        ? { data: preview(a.p_close), error: null }
        : { data: null, error: null },
    );

  it('two different closes: says so, and Yes stays off and sends nothing', async () => {
    previewOnly();
    await fill('491.08');
    expect(yes()).toHaveProperty('disabled', true);
    expect(screen.getByText(noMatch)).toBeTruthy();
    expect(screen.getByLabelText(TEXT.again).getAttribute('aria-invalid')).toBe('true');
    fireEvent.click(yes());
    await settle(500);
    expect(rpc.mock.calls.filter(([fn]) => fn === 'correct_fund_price')).toEqual([]);
    expect(screen.queryByText(/^Done\./)).toBeNull();
  });

  it('the message goes and Yes comes on once they match, and back if either box changes', async () => {
    previewOnly();
    await fill('481.0');
    expect(screen.getByText(noMatch)).toBeTruthy();
    fireEvent.change(screen.getByLabelText(TEXT.again), { target: { value: '481.08' } });
    expect(screen.queryByText(noMatch)).toBeNull();
    expect(screen.getByLabelText(TEXT.again).getAttribute('aria-invalid')).toBe('false');
    expect(yes()).toHaveProperty('disabled', false);
    // The first box changes after they matched.
    fireEvent.change(screen.getByLabelText(TEXT.official), { target: { value: '481.09' } });
    await settle(500);
    expect(screen.getByText(noMatch)).toBeTruthy();
    expect(yes()).toHaveProperty('disabled', true);
  });

  it('says nothing about a match before the second box is used', async () => {
    previewOnly();
    await fill('');
    expect(screen.queryByText(noMatch)).toBeNull();
    expect(screen.getByText(TEXT.againHelp)).toBeTruthy();
    expect(yes()).toHaveProperty('disabled', true);
  });

  it('a refusal from the database still shows its own plain sentence, and nothing is done', async () => {
    const words = 'The two closes don’t match, so nothing was saved. Type it again carefully.';
    rpc.mockImplementation(async (fn: string, a: { p_close: string | null }) =>
      fn === 'close_fix_preview'
        ? { data: preview(a.p_close), error: null }
        : { data: null, error: { message: words } },
    );
    await fill('481.08');
    fireEvent.click(yes());
    await settle(10);
    expect(screen.getByRole('alert').textContent).toBe(words);
    expect(screen.queryByText(/^Done\./)).toBeNull();
  });

  it('a second fix says so, and Yes stays on', async () => {
    const revision =
      'This is the second fix of this close: it adds only what earlier fixes didn’t.';
    rpc.mockImplementation(async (_fn: string, a: { p_close: string | null }) => ({
      data: {
        ...preview(a.p_close),
        ...(a.p_close === null ? {} : { revision: 2, revision_words: revision }),
      },
      error: null,
    }));
    await fill('481.08');
    expect(screen.getByText(revision)).toBeTruthy();
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', false);
  });

  it('a fix that adds nothing says why, and Yes still stores the close (Dad, Dec 11)', async () => {
    const nothing =
      'An earlier fix already gave her more than this one would. A fix can only add, so nothing changes. If the earlier fix was a mistake, ask Buck.';
    rpc.mockImplementation(async (_fn: string, a: { p_close: string | null }) => ({
      data: {
        ...preview(a.p_close),
        ...(a.p_close === null
          ? {}
          : {
              revision: 3,
              revision_words: 'This is the third fix of this close.',
              nothing_words: nothing,
            }),
      },
      error: null,
    }));
    await fill('481.08');
    expect(screen.getByText(nothing)).toBeTruthy();
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByRole('button', { name: TEXT.yes })).toHaveProperty('disabled', false);
  });
});
