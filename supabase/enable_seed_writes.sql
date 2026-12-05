-- Deprecated. Do not run this file: it used to grant unrestricted writes to
-- the public anon role. Catalog imports now require the local-only
-- SUPABASE_SERVICE_ROLE_KEY used by scripts/import-real-catalog.mjs.
select 'Anonymous catalog writes are disabled; use the local service-role importer.' as status;
