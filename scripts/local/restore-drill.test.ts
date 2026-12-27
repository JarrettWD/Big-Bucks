import { mkdtempSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { OWN_FILE_TABLES } from '../../ops/backup-repo/scripts/guards.ts';
import {
  comparePermissions,
  copyCommand,
  folderProblem,
  ownFileTables,
  permissionLines,
} from './restore-drill.ts';

function backupFolder(tables: string[], withCsv: boolean): string {
  const dir = mkdtempSync(join(tmpdir(), 'bb-drill-'));
  for (const f of ['schema.sql', 'auth.sql', 'data.sql', 'balances.csv'])
    writeFileSync(join(dir, f), 'x\n');
  writeFileSync(
    join(dir, 'counts.json'),
    JSON.stringify({
      tables: Object.fromEntries(tables.map((t) => [t, { rows: 1, md5: '', columns: ['a'] }])),
    }),
  );
  if (withCsv) {
    mkdirSync(join(dir, 'csv'));
    for (const t of tables) writeFileSync(join(dir, 'csv', `${t}.csv`), 'a\n1\n');
  }
  return dir;
}

describe('photos have their own backup file (stage 9)', () => {
  it('keeps the wish photos out of data.sql', () => {
    expect(OWN_FILE_TABLES).toEqual(['public.wishlist_photos']);
  });

  it('loads them back with \\copy, every column named', () => {
    expect(copyCommand('public.wishlist_photos', ['wishlist_item_id', 'account_id', 'photo'])).toBe(
      `\\copy "public"."wishlist_photos" ("wishlist_item_id", "account_id", "photo") from '/tmp/drill/public.wishlist_photos.csv' with (format csv, header true)`,
    );
  });

  it('a backup from before Stage 9 has no photo file, and needs none', () => {
    const dir = backupFolder(['public.transactions'], false);
    expect(ownFileTables({ tables: { 'public.transactions': {} } } as never)).toEqual([]);
    expect(folderProblem(dir)).toBeNull();
  });

  it('refuses a backup whose photo file is missing', () => {
    const dir = backupFolder(['public.transactions', 'public.wishlist_photos'], false);
    expect(folderProblem(dir)).toMatch(/has no csv\/public\.wishlist_photos\.csv/);
    expect(folderProblem(backupFolder(['public.wishlist_photos'], true))).toBeNull();
  });
});

describe('permissions after a restore (Dec 26, 2026: a new project opened everything)', () => {
  const revoke = 'REVOKE ALL ON FUNCTION "public"."create_kid_account"() FROM PUBLIC;';
  const ping = 'GRANT ALL ON FUNCTION "public"."ping"() TO "anon";';
  const table = 'GRANT SELECT ON TABLE "public"."funds" TO "authenticated";';
  const backup = `CREATE TABLE x ();\n-- GRANT ALL ON y TO "anon";\n${revoke}\r\n${ping}\n${table}\n`;

  it('reads only real permission lines, in any order, whatever the line endings', () => {
    expect(permissionLines(backup)).toEqual([ping, table, revoke]);
    expect(comparePermissions(backup, `${table}\n${revoke}\n${ping}\n`)).toEqual({
      ok: true,
      lines: ["PASS  permissions: all 3 match the backup's"],
    });
  });

  it('fails on one the backup never had, and names it', () => {
    const opened = 'GRANT ALL ON FUNCTION "public"."create_kid_account"() TO "authenticated";';
    const r = comparePermissions(backup, `${backup}${opened}\n`);
    expect(r.ok).toBe(false);
    expect(r.lines[0]).toBe('FAIL  permissions: 1 not in the backup, 0 missing');
    expect(r.lines[1]).toContain(opened);
  });

  it('fails on one that is missing, and on a backup with none at all', () => {
    expect(comparePermissions(backup, `${ping}\n${table}\n`).lines[0]).toBe(
      'FAIL  permissions: 0 not in the backup, 1 missing',
    );
    expect(comparePermissions('CREATE TABLE x ();', '').ok).toBe(false);
  });

  it("the prelude switches Supabase's default access off for all three kinds", () => {
    const sql = readFileSync('ops/restore/prelude.sql', 'utf8');
    for (const kind of ['tables', 'sequences', 'functions'])
      expect(sql).toContain(
        `alter default privileges for role postgres in schema public revoke all on ${kind} from anon, authenticated, service_role;`,
      );
  });
});
