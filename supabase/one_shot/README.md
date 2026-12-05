# One-shot migrations

Generated from `supabase/migrations/*.sql` in filename order on 2026-12-05T06:33:40.056Z.

## Why parts?

The Supabase SQL Editor rejects large queries with:

> Query is too large to be run via the SQL Editor

The full bundle is 3.27 MB, which is far above the editor limit.
So it is split into 5 parts at migration boundaries. No statement is cut in half.

## Run in the Supabase SQL Editor (manual)

Use this path **or** the Supabase CLI path below, not both. The SQL Editor does
not record applied migrations in `supabase_migrations.schema_migrations`.

1. Open `part_01.sql` in this folder, copy **all** of it.
2. Paste it into the Supabase SQL Editor and click **Run**.
3. Then do the same for `part_02.sql`, `part_03.sql`, `part_04.sql`, `part_05.sql`, **in this order**.
4. If any part fails, stop and inspect which statements were applied before
   retrying. Do not blindly re-run a part or continue with the next one.

Each part is < 781 KB.

## Existing or partially migrated database

Do not replay all five parts on a database where the earlier migrations have
already been applied. The generated `supplemental_resume.sql` contains only
the seven supplemental migrations for an already-migrated database.
If an earlier part stopped on an error, use the matching `part_*_resume.sql`
instead and confirm which statements were committed before retrying.
If Part 5 stopped with `relation "sada_episode_dupe_map" does not exist`, run
`part_05_catalog_integrity_resume.sql` to retry the fixed migration and
continue with the remaining migrations.

## Large catalog import

This bundle contains the SQL migrations and the 48-entry Positive Addiction
RSS supplement, but not the full dynamic catalog. The larger host/podcast/
episode catalog is loaded separately by `scripts/import-real-catalog.mjs`.
The importer has 96 configured host profiles and discovers current shows and
episodes from public Apple Podcasts/RSS sources; the actual totals vary by
source availability. Run `--dry` first and review missing-source warnings.
Use `--append` to idempotently add missing hosts, shows, and episodes without
deleting existing data. `--replace` is destructive and refuses to run if any
source warnings remain unless `--allow-partial` is also specified.

The local catalog importer uses `SUPABASE_SERVICE_ROLE_KEY` from `.env` for
database writes. Never put this service key in a `VITE_*` variable or expose
it to the browser. If legacy public-write policies were enabled before, run
`supabase/disable_seed_writes.sql` to revoke them.
Before the first append import, run
`supabase/grant_catalog_import_service_role.sql` once in the Supabase SQL Editor.

Do not run the older root-level `RUN_THIS_IN_SUPABASE__*.sql` files after
these migrations; their unique supported changes are included in the bundle,
and several older copies are superseded.

## Viewer (all parts in one page, in order)

Open `viewer.html` in the browser. It shows every part in order with a copy
button, so you can copy each part and paste it into the SQL Editor without
opening the .sql files one by one.

## Even less typing (Windows helper)

```powershell
powershell -ExecutionPolicy Bypass -File scripts\copy-migration-parts.ps1
```

It copies each part to the clipboard in order and waits for you to press Enter
after you run it in the SQL Editor.

## Run the whole thing with one command (truly one run)

```bash
# Supabase CLI (records migration history too)
supabase link --project-ref <your-project-ref>
supabase db push

# or with psql
psql "$DATABASE_URL" -f supabase/one_shot/ALL_MIGRATIONS_ONE_SHOT.sql
```

Use this path for a fresh database. It records migration history. The web
editor path above is for when you cannot get a direct database connection
string; it does not record migration history. Do not switch between the two
paths unless you have reconciled the database migration history.

## Supabase project configuration

The app and source migrations use the project URL and publishable key configured
for this repository. When targeting another project, rebuild the generated
bundle with its URL and publishable key:

```bash
node scripts/build-one-shot-migrations.mjs --url=https://NEW.supabase.co --anon-key=NEW_KEY
```

The replacement flags affect only the generated bundle; they do not rewrite
the source migrations used by `supabase db push`. Update those source values
separately if using the CLI path. For a fresh project, use `viewer.html` after
rebuilding and run its parts in order.

## Regenerate

```bash
node scripts/build-one-shot-migrations.mjs          # 800 KB parts
node scripts/build-one-shot-migrations.mjs 600000   # smaller parts
```
