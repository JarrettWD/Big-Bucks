// The ? explanation's cards (block 2, S2): "Why save? Why invest? →" under Total worth opens four
// cards, one at a time, with Next and Done; each card's title takes the focus; the last card's
// blank line starts a new paragraph; and the link hides if a card is missing from the glossary.
import { act, fireEvent, render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { WHY_CARDS } from '../kid/home/whyCards';

let rows: { term: string; kid_text: string }[] = [];
vi.mock('../auth/AuthProvider', () => ({ useAuth: () => ({ session: { user: { id: 'u1' } } }) }));
vi.mock('../lib/supabase', () => ({
  supabase: { from: () => ({ select: () => Promise.resolve({ data: rows, error: null }) }) },
}));

import { Explain, GlossaryProvider } from './Glossary';
import { paragraphs } from './paragraphs';

const CARDS = [
  ['Why save?', 'Saving means keeping some of your money for later.'],
  ['Why does interest help?', 'That’s interest: your money earning money.'],
  ['Why do rising prices matter?', 'That’s called inflation.'],
  [
    'Why do funds go up and down?',
    'Fund money is money you can leave alone.\n\nYou choose your mix. There’s no single right answer, just trade-offs.',
  ],
];

async function show() {
  render(
    <GlossaryProvider>
      <Explain term="Total worth" cards={WHY_CARDS} />
    </GlossaryProvider>,
  );
  await act(async () => {});
  fireEvent.click(screen.getByRole('button', { name: 'What does "Total worth" mean?' }));
}

beforeEach(() => {
  rows = [
    { term: 'Total worth', kid_text: 'Everything you have in Big Bucks added up.' },
    ...CARDS.map(([term, kid_text]) => ({ term, kid_text })),
  ];
});

describe('"Why save? Why invest?" cards', () => {
  it('splits a card into paragraphs at a blank line', () => {
    expect(paragraphs('One.\n\nTwo.')).toEqual(['One.', 'Two.']);
    expect(paragraphs('One line.\nStill one.')).toEqual(['One line.\nStill one.']);
    expect(paragraphs('  Only one.  ')).toEqual(['Only one.']);
  });

  it('opens the four cards one at a time from Total worth, then Done closes them', async () => {
    await show();
    expect(screen.getByText('Everything you have in Big Bucks added up.')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: 'Why save? Why invest? →' }));

    for (let i = 0; i < 3; i++) {
      const title = screen.getByRole('heading', { name: CARDS[i][0] });
      expect(document.activeElement).toBe(title);
      expect(screen.getByText(CARDS[i][1])).toBeTruthy();
      expect(screen.queryByRole('button', { name: 'Done' })).toBeNull();
      fireEvent.click(screen.getByRole('button', { name: 'Next' }));
    }

    expect(document.activeElement).toBe(screen.getByRole('heading', { name: CARDS[3][0] }));
    expect(screen.getByText('Fund money is money you can leave alone.')).toBeTruthy();
    expect(
      screen.getByText('You choose your mix. There’s no single right answer, just trade-offs.'),
    ).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Next' })).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Done' }));
    expect(screen.queryByRole('dialog')).toBeNull();

    // Opened again, it starts from the explanation, not the last card.
    fireEvent.click(screen.getByRole('button', { name: 'What does "Total worth" mean?' }));
    expect(screen.getByRole('heading', { name: 'Total worth' })).toBeTruthy();
  });

  it('Escape closes the cards', async () => {
    await show();
    fireEvent.click(screen.getByRole('button', { name: 'Why save? Why invest? →' }));
    fireEvent.keyDown(window, { key: 'Escape' });
    expect(screen.queryByRole('dialog')).toBeNull();
  });

  it('hides the link if a card is missing from the glossary', async () => {
    rows = rows.filter((r) => r.term !== 'Why save?');
    await show();
    expect(screen.getByText('Everything you have in Big Bucks added up.')).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Why save? Why invest? →' })).toBeNull();
  });
});

it('a ? can go by the name the screen uses, with the same explanation', async () => {
  rows = [{ term: 'Net deposits', kid_text: 'All the money you’ve put in.' }];
  render(
    <GlossaryProvider>
      <Explain term="Net deposits" label="You put in" />
    </GlossaryProvider>,
  );
  await act(async () => {});
  fireEvent.click(screen.getByRole('button', { name: 'What does "You put in" mean?' }));
  expect(screen.getByRole('heading', { name: 'You put in' })).toBeTruthy();
  expect(screen.getByText('All the money you’ve put in.')).toBeTruthy();
  expect(screen.queryByText('Net deposits')).toBeNull();
});
