// The restore drill (Stage 5): proves a backup really rebuilds Big Bucks.
//
//   npm run restore:drill -- <backup folder>
//
// <backup folder> is the backup/ folder of a backup: your clone of the
// big-bucks-backups repo (C:\BigBucksBackup\big-bucks-backups\backup), or one made on
// this computer by npm run backup:local.
//
// It never connects to production: it reads only the backup's files. It:
//   1. starts a separate, throwaway local Supabase (scripts/local/restore-drill:
//      its own name and ports, so the normal local copy isn't touched);
//   2. loads the backup's schema.sql, auth.sql and data.sql into it, then the photos
//      from their own CSV (OWN_FILE_TABLES), the way a restore into a new project
//      does (RUNBOOK, "Rebuilding production");
//   3. runs after_restore(), which puts back what a dump leaves out;
//   4. checks nothing is open that must not be (ops/restore/check-permissions.sql, inside the
//      restore's own transaction), and that every permission is exactly the backup's;
//   5. compares every table (rows and a checksum of every row), the logins, and
//      every account's balances with what the backup recorded at the time;
//   6. removes the throwaway copy again.
// The first and last SQL files (ops/restore/) are the ones a real rebuild uses too.
// It prints PASS or FAIL for each table group and each account, and exits 1 on any FAIL.
//
// --keep leaves the throwaway copy running (port 55322) to look around.
// --tamper changes one ledger row after the restore, to prove the drill notices (it must FAIL).
// --tamper-permissions lets signed-in kids run one owner-only function after the restore (it must FAIL).
// --open-defaults restores the old way, with Supabase's default access left on (it must FAIL).

import { execSync, spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  compareRestore,
  OWN_FILE_TABLES,
  parseCsv,
  restorableSchema,
  type BalanceLine,
  type Summary,
} from '../../ops/backup-repo/scripts/guards.ts';
import {
  balances,
  closeSnapshot,
  openSnapshot,
  summarise,
} from '../../ops/backup-repo/scripts/snapshot.ts';

const here = dirname(fileURLToPath(import.meta.url));
const WORKDIR = join(here, 'restore-drill');
const CONTAINER = 'supabase_db_big-bucks-drill';
export const DRILL_DB_URL = 'postgresql://postgres:postgres@127.0.0.1:55322/postgres';

const FILES = ['schema.sql', 'auth.sql', 'data.sql', 'counts.json', 'balances.csv'];

/** Why this folder can't be drilled, or null when it can. */
export function folderProblem(dir: string): string | null {
  const missing = FILES.filter((f) => !existsSync(join(dir, f)));
  if (missing.length)
    return `${dir} isn't a backup folder: it has no ${missing.join(', ')}. Give the backup/ folder of a backup.`;
  const counts = JSON.parse(readFileSync(join(dir, 'counts.json'), 'utf8')) as Summary;
  const noCsv = ownFileTables(counts).filter((t) => !existsSync(join(dir, 'csv', `${t}.csv`)));
  if (noCsv.length)
    return `${dir} has no ${noCsv.map((t) => `csv/${t}.csv`).join(', ')}, which holds rows data.sql leaves out. Stop and ask.`;
  if (readFileSync(join(dir, 'data.sql'), 'utf8').includes('\r\n'))
    return 'data.sql has Windows line endings, so git changed it on the way (the repo needs its .gitattributes). Stop and ask.';
  return null;
}

/** The tables this backup keeps in their own CSV (a backup from before Stage 9 has none). */
export function ownFileTables(backup: Summary): string[] {
  return OWN_FILE_TABLES.filter((t) => t in backup.tables);
}

/** psql's \copy that loads one of those CSVs (as toCsv writes it: a header line, empty for null). */
export function copyCommand(table: string, columns: string[]): string {
  const q = (n: string) => `"${n.replaceAll('"', '""')}"`;
  const [schema, name] = table.split('.');
  return `\\copy ${q(schema)}.${q(name)} (${columns.map(q).join(', ')}) from '/tmp/drill/${table}.csv' with (format csv, header true)`;
}

/** The useful part of a command's error: from psql's "ERROR:" on, without the SQL it repeats. */
export function errorText(text: string): string {
  const at = text.search(/\bERROR: /);
  const useful =
    at < 0 ? text.trim().slice(-1500) : text.slice(at).split(/\r?\nCONTEXT:|\r?\nLINE /)[0];
  return useful.trim().slice(0, 1500);
}

function run(cmd: string, args: string[], what: string, input?: string): string {
  const r = spawnSync(cmd, args, { encoding: 'utf8', input, maxBuffer: 1024 * 1024 * 1024 });
  if (r.status !== 0)
    throw new Error(
      `${what} failed:\n${errorText(r.stderr || r.stdout || r.error?.message || '')}`,
    );
  return r.stdout;
}

/** The Supabase CLI for the drill copy only (always its own --workdir). */
function supabase(args: string, what: string): void {
  try {
    execSync(`npx supabase ${args} --workdir "${WORKDIR}"`, {
      stdio: ['ignore', 'pipe', 'pipe'],
      encoding: 'utf8',
    });
  } catch (e) {
    const err = e as { stderr?: string; stdout?: string };
    throw new Error(`${what} failed:\n${(err.stderr || err.stdout || '').trim().slice(-1500)}`, {
      cause: e,
    });
  }
}

function psql(args: string[], what: string): string {
  return run(
    'docker',
    [
      'exec',
      CONTAINER,
      'psql',
      '-U',
      'postgres',
      '-d',
      'postgres',
      '-v',
      'ON_ERROR_STOP=1',
      ...args,
    ],
    what,
  );
}

function readBalances(file: string): BalanceLine[] {
  const [header, ...rows] = parseCsv(readFileSync(file, 'utf8'));
  return rows.map(
    (r) => Object.fromEntries(header.map((h, i) => [h, r[i]])) as unknown as BalanceLine,
  );
}

/** The files every restore uses, first and last: the drill and a real rebuild alike. */
const RESTORE = join(here, '..', '..', 'ops', 'restore');

/**
 * What a new Supabase project gives everyone by itself (on hosted projects, tables until
 * Oct 30, 2026). --open-defaults puts it back on, whatever the local Supabase version does.
 */
const OPEN_DEFAULTS = ['tables', 'sequences', 'functions']
  .map(
    (k) =>
      `alter default privileges for role postgres in schema public grant all on ${k} to anon, authenticated, service_role;`,
  )
  .join(' ');

/** Every permission a pg_dump schema sets, one per line, sorted (comments left out). */
export function permissionLines(schemaSql: string): string[] {
  return schemaSql
    .split(/\r?\n/)
    .filter((l) => /^(GRANT|REVOKE|ALTER DEFAULT PRIVILEGES) /.test(l))
    .sort();
}

/** Is every permission in the restored copy exactly the backup's? */
export function comparePermissions(
  backupSchema: string,
  restoredSchema: string,
): { ok: boolean; lines: string[] } {
  const want = permissionLines(backupSchema);
  const got = permissionLines(restoredSchema);
  if (want.length === 0)
    return { ok: false, lines: ["FAIL  permissions: the backup's schema.sql has none to compare"] };
  const wanted = new Set(want);
  const have = new Set(got);
  const extra = got.filter((l) => !wanted.has(l));
  const missing = want.filter((l) => !have.has(l));
  if (extra.length === 0 && missing.length === 0)
    return { ok: true, lines: [`PASS  permissions: all ${want.length} match the backup's`] };
  const some = (what: string, ls: string[]) => [
    ...ls.slice(0, 10).map((l) => `      ${what}: ${l}`),
    ...(ls.length > 10 ? [`      ${what}: and ${ls.length - 10} more`] : []),
  ];
  return {
    ok: false,
    lines: [
      `FAIL  permissions: ${extra.length} not in the backup, ${missing.length} missing`,
      ...some('not in the backup', extra),
      ...some('missing', missing),
    ],
  };
}

/** As the daily backup dumps the schema (ops/backup-repo/scripts/backup.ts). */
const SCHEMA_DUMP_ARGS = '--quote-all-identifiers --schema-only -n public -n private'.split(' ');

export async function drill(
  dir: string,
  opts: { keep: boolean; tamper: boolean; tamperPermissions: boolean; openDefaults: boolean },
): Promise<boolean> {
  const bad = folderProblem(dir);
  if (bad) throw new Error(bad);
  const backup = JSON.parse(readFileSync(join(dir, 'counts.json'), 'utf8')) as Summary;
  const backupBalances = readBalances(join(dir, 'balances.csv'));

  console.log(
    `Backup taken ${backup.taken_at}. Starting a throwaway local Supabase for the drill…`,
  );
  // Always from empty: any copy left over from an earlier drill is removed first.
  try {
    supabase('stop --no-backup', 'Clearing an earlier drill copy');
  } catch {
    // Nothing was running.
  }
  supabase('start', 'Starting the drill copy');

  try {
    run('docker', ['exec', CONTAINER, 'mkdir', '-p', '/tmp/drill'], 'Preparing the drill copy');
    for (const f of ['schema.sql', 'auth.sql', 'data.sql'])
      run('docker', ['cp', resolve(dir, f), `${CONTAINER}:/tmp/drill/${f}`], `Copying ${f}`);
    const own = ownFileTables(backup);
    for (const t of own)
      run(
        'docker',
        ['cp', resolve(dir, 'csv', `${t}.csv`), `${CONTAINER}:/tmp/drill/${t}.csv`],
        `Copying csv/${t}.csv`,
      );
    for (const f of ['prelude.sql', 'check-permissions.sql'])
      run('docker', ['cp', join(RESTORE, f), `${CONTAINER}:/tmp/drill/${f}`], `Copying ${f}`);

    const ownFiles = own.map((t) => `csv/${t}.csv`).join(', ');
    console.log(
      `Restoring schema.sql, auth.sql and data.sql${own.length ? `, then ${ownFiles}` : ''} (one transaction)…`,
    );
    psql(
      [
        '-q',
        '-1',
        '-f',
        '/tmp/drill/prelude.sql',
        ...(opts.openDefaults ? ['-c', OPEN_DEFAULTS] : []),
        '-f',
        '/tmp/drill/schema.sql',
        '-c',
        'set session_replication_role = replica',
        '-f',
        '/tmp/drill/auth.sql',
        '-f',
        '/tmp/drill/data.sql',
        ...own.flatMap((t) => ['-c', copyCommand(t, backup.tables[t].columns)]),
        '-f',
        '/tmp/drill/check-permissions.sql',
      ],
      'The restore',
    );
    const after = psql(
      ['-At', '-F', ': ', '-c', 'select step, result from public.after_restore()'],
      'after_restore()',
    );
    console.log('after_restore():');
    for (const line of after.trim().split('\n')) console.log(`  ${line}`);

    if (opts.tamper) {
      psql(
        [
          '-c',
          `set session_replication_role = replica;
                   update public.transactions set amount_cents = amount_cents + 1
                    where id = (select min(id) from public.transactions)`,
        ],
        'Tampering',
      );
      console.log(
        '(--tamper: one ledger row was changed by 1 cent after the restore. The drill must FAIL.)',
      );
    }

    if (opts.tamperPermissions) {
      psql(
        ['-c', 'grant execute on function public.create_kid_account to authenticated'],
        'Tampering with a permission',
      );
      console.log(
        '(--tamper-permissions: signed-in kids were let into one owner-only function after the restore. The drill must FAIL.)',
      );
    }

    // The same dump the backup takes, so the two lists of permissions are like for like.
    const restoredSchema = run(
      'docker',
      ['exec', CONTAINER, 'pg_dump', '-U', 'postgres', '-d', 'postgres', ...SCHEMA_DUMP_ARGS],
      "Reading the restored copy's permissions",
    );
    const permissions = comparePermissions(
      readFileSync(join(dir, 'schema.sql'), 'utf8'),
      restorableSchema(restoredSchema),
    );

    const snap = await openSnapshot(DRILL_DB_URL);
    let restored: Summary;
    let restoredBalances: BalanceLine[];
    try {
      restored = (await summarise(snap.client, backup)).summary;
      restoredBalances = await balances(snap.client);
    } finally {
      await closeSnapshot(snap);
    }

    const result = compareRestore(backup, restored, backupBalances, restoredBalances);
    console.log('');
    for (const line of [...permissions.lines, ...result.lines]) console.log(line);
    const ok = permissions.ok && result.ok;
    console.log('');
    console.log(ok ? 'RESTORE DRILL: PASS' : 'RESTORE DRILL: FAIL');
    return ok;
  } catch (e) {
    console.log('RESTORE DRILL: FAIL');
    throw e;
  } finally {
    if (opts.keep)
      console.log(
        '--keep: the drill copy is still running at 127.0.0.1:55322 (npx supabase stop --no-backup --workdir scripts/local/restore-drill).',
      );
    else {
      supabase('stop --no-backup', 'Removing the drill copy');
      console.log('The drill copy is removed.');
    }
  }
}

async function main(): Promise<void> {
  const args = process.argv.slice(2);
  const dir = args.find((a) => !a.startsWith('--'));
  if (!dir)
    throw new Error(
      'Usage: npm run restore:drill -- <backup folder> [--keep] [--tamper] [--tamper-permissions] [--open-defaults]',
    );
  const ok = await drill(resolve(dir), {
    keep: args.includes('--keep'),
    tamper: args.includes('--tamper'),
    tamperPermissions: args.includes('--tamper-permissions'),
    openDefaults: args.includes('--open-defaults'),
  });
  process.exit(ok ? 0 : 1);
}

if (process.argv[1]?.endsWith('restore-drill.ts')) {
  main().catch((e: Error) => {
    console.error(e.message);
    process.exit(1);
  });
}
