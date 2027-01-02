// Dad, Jan 2, 2027 (the test kid on production, Simpler view): Graphs had only Total worth and Mix.
// The switch at the bottom of Home is about Home; Graphs shows everything to every kid.
import { act, render, screen } from '@testing-library/react';
import { MemoryRouter, Outlet, Route, Routes } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.fn();
vi.mock('../../lib/supabase', () => ({
  supabase: {
    rpc: (...a: unknown[]) => rpc(...a),
    from: () => ({
      select: () => ({
        order: () =>
          Promise.resolve({
            data: [{ id: 'dow', name: 'Dow Jones', colour: '#1F77B4', sort_order: 1 }],
            error: null,
          }),
      }),
    }),
  },
}));

import { KidViewContext } from '../kidView';
import Graphs from './Graphs';
import * as T from './graphText';

const RANGES = {
  today: '2027-01-02',
  first_day: '2026-10-10',
  worth: { '1M': '2026-12-02', '3M': '2026-10-10', '1Y': '2026-10-10', All: '2026-10-10' },
  fund: { '1M': '2026-12-02', '3M': '2026-10-02', '6M': '2026-07-02' },
  first_purchase: { dow: '2026-10-19' },
  ladder_until: '2027-06-01',
};

async function open(viewMode: 'basic' | 'detailed', path: string, markets = true) {
  const view = { accountId: 'a', name: 'Test kid', viewing: false, base: '/kid' };
  const summary = { viewMode, updating: false, features: { markets, viewmodes: true } };
  render(
    <KidViewContext.Provider value={view}>
      <MemoryRouter initialEntries={[path]}>
        <Routes>
          <Route element={<Outlet context={{ view, summary }} />}>
            <Route path="/kid/graphs" element={<Graphs />} />
          </Route>
        </Routes>
      </MemoryRouter>
    </KidViewContext.Provider>,
  );
  await act(async () => {});
}
const tabs = () => screen.getAllByRole('tab').map((t) => t.textContent);
const cards = () => screen.getAllByRole('heading', { level: 2 }).map((h) => h.textContent);

beforeEach(() => {
  rpc.mockReset();
  // The cards are what's tested here, so each graph's own figures never arrive.
  rpc.mockImplementation((fn: string) =>
    fn === 'graph_ranges'
      ? Promise.resolve({ data: RANGES, error: null })
      : new Promise(() => undefined),
  );
});

describe.each(['basic', 'detailed'] as const)('Graphs with Home in the %s view', (mode) => {
  it('has all four tabs', async () => {
    await open(mode, '/kid/graphs');
    expect(tabs()).toEqual(['Total worth', 'Mix', 'GICs', 'Funds']);
  });

  it('Total worth also has "How each option grew"', async () => {
    await open(mode, '/kid/graphs');
    expect(cards()).toEqual([T.HEADING.worth, T.HEADING.growth]);
  });

  it('a link to GICs opens GICs', async () => {
    await open(mode, '/kid/graphs?g=gics');
    expect(screen.getByRole('tab', { selected: true }).textContent).toBe('GICs');
    expect(cards()).toEqual([T.HEADING.gics]);
  });

  it('a link to Compare the markets opens Funds, with the markets under her funds', async () => {
    await open(mode, '/kid/graphs?g=markets');
    expect(screen.getByRole('tab', { selected: true }).textContent).toBe('Funds');
    expect(cards()).toEqual([T.HEADING.funds, T.HEADING.markets]);
  });

  it('Compare the markets still waits for its own switch', async () => {
    await open(mode, '/kid/graphs?g=funds', false);
    expect(cards()).toEqual([T.HEADING.funds]);
  });
});
