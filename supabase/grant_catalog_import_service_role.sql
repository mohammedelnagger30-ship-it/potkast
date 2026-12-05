-- Grants only the permissions required by the local catalog --append importer.
-- Run once in the Supabase SQL Editor as the project owner.
-- These grants are limited to service_role; they do not enable anon writes.

GRANT SELECT ON TABLE public.categories TO service_role;
GRANT SELECT, INSERT ON TABLE public.hosts, public.episodes TO service_role;
GRANT SELECT, INSERT, UPDATE ON TABLE public.podcasts TO service_role;
