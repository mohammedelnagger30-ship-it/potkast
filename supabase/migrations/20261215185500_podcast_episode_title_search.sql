-- Topic rails use case-insensitive substring searches on episode titles.
-- A trigram index avoids scanning the full episode catalog for each rail.
create extension if not exists pg_trgm;

create index if not exists episodes_title_trgm_idx
  on public.episodes using gin (title gin_trgm_ops);
