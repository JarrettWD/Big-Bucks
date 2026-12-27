// Block 2, M2: the maturity notice says "matured", with the ? for "Matures" beside it; other
// notices (and an old "finished" one) get no ?.
import { act, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { describe, expect, it, vi } from 'vitest';

const NOTICES = [
  {
    id: 3,
    type: 'gic_maturity',
    title: 'Your GIC is ready!',
    body: 'Your 3-month GIC matured and earned $0.15, so you now have $20.15. Choose what happens next by Jan 16: renew it, pick a new term, or move it to savings. Until you choose, it earns the savings rate.',
    on_day: '2027-01-10',
    is_new: false,
  },
  {
    id: 2,
    type: 'gic_maturity',
    title: 'Your GIC is ready!',
    body: 'Your 1-month GIC finished and earned $0.06, so you now have $30.06.',
    on_day: '2026-11-15',
    is_new: false,
  },
  {
    id: 1,
    type: 'request',
    title: 'Dad said yes!',
    body: 'Your $10.00 is in.',
    on_day: '2026-11-14',
    is_new: false,
  },
];

vi.mock('../KidShell', () => ({
  useKid: () => ({
    view: { viewing: false, accountId: 'a1', base: '/kid' },
    summary: { reload: () => undefined },
  }),
}));
vi.mock('../kidView', () => ({
  kidMarkRead: async () => undefined,
  kidRpc: async (_view: unknown, fn: string) =>
    fn === 'app_today' ? { data: '2027-01-10', error: null } : { data: NOTICES, error: null },
}));
vi.mock('../../components/Glossary', () => ({
  Explain: ({ term }: { term: string }) => <button type="button">{`? ${term}`}</button>,
}));

import Notices from './Notices';

describe('the maturity notice (block 2, M2)', () => {
  it('has the Matures ? on "matured", and only there', async () => {
    render(
      <MemoryRouter>
        <Notices />
      </MemoryRouter>,
    );
    await act(async () => {});
    expect(screen.getByText(/GIC matured and earned \$0\.15/)).toBeTruthy();
    expect(screen.getAllByRole('button', { name: '? Matures' })).toHaveLength(1);
  });
});
