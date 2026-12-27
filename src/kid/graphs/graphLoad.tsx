// Loading one read for a kid's graph screen: the read itself, and what shows while it loads, when
// it fails and when it's empty. Shared by Graphs and What if?, and free of Recharts, so What if?
// opens without loading the chart library.

/* eslint-disable react-refresh/only-export-components -- the hook and its messages go together. */
import { useCallback, useEffect, useState, type ReactNode } from 'react';
import { kidRpc, useKidView } from '../kidView';
import * as T from './graphText';

/** Calls a read function (through parent_view when Dad is viewing); reloads when its arguments change. */
export function useRpc<R>(fn: string, args: Record<string, unknown> | null) {
  const view = useKidView();
  const [state, setState] = useState<{ key: string; data: R | null; error: boolean }>({
    key: '',
    data: null,
    error: false,
  });
  const [tick, setTick] = useState(0);
  const key = args ? `${fn}|${JSON.stringify(args)}|${tick}` : '';
  useEffect(() => {
    if (!args) return;
    let alive = true;
    kidRpc<R>(view, fn, args).then(({ data, error }) => {
      if (alive) setState({ key, data: error ? null : (data as R), error: !!error });
    });
    return () => {
      alive = false;
    };
    // `key` covers fn and args.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);
  const retry = useCallback(() => setTick((t) => t + 1), []);
  const current = state.key === key;
  return {
    data: current ? state.data : null,
    error: current && state.error,
    loading: !current,
    retry,
  };
}

export function Failed({ retry }: { retry: () => void }) {
  return (
    <div className="graph__msg">
      <p>{T.LOAD_FAILED}</p>
      <button type="button" className="btn btn--soft" onClick={retry}>
        {T.TRY_AGAIN}
      </button>
    </div>
  );
}

/** Loading, failed or empty; otherwise the graph. */
export function Loaded<R>({
  q,
  empty,
  children,
}: {
  q: { data: R | null; error: boolean; loading: boolean; retry: () => void };
  empty: (d: R) => boolean;
  children: (d: R) => ReactNode;
}) {
  if (q.error) return <Failed retry={q.retry} />;
  if (q.loading || q.data === null) return <p className="muted graph__loading">{T.LOADING}</p>;
  if (empty(q.data)) return <p className="graph__msg">{T.NOTHING_YET}</p>;
  return <>{children(q.data)}</>;
}
