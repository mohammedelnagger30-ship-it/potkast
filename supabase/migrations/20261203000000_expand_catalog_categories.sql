BEGIN;

INSERT INTO public.categories (id, name_ar, icon, color)
SELECT gen_random_uuid(), requested.name_ar, requested.icon, requested.color
FROM (
  VALUES
    ('الرياضة', 'Trophy', '#F97316'),
    ('الأطفال والقصص', 'Baby', '#EC4899'),
    ('الكوميديا', 'Laugh', '#F59E0B'),
    ('التاريخ', 'Landmark', '#8B5CF6'),
    ('الفلسفة والفكر', 'Lightbulb', '#6366F1'),
    ('الأخبار والسياسة', 'Newspaper', '#0EA5E9'),
    ('السفر', 'Plane', '#14B8A6')
) AS requested(name_ar, icon, color)
WHERE NOT EXISTS (
  SELECT 1
  FROM public.categories existing
  WHERE btrim(existing.name_ar) = btrim(requested.name_ar)
)
ON CONFLICT DO NOTHING;

DO $$
DECLARE
  missing_names text;
BEGIN
  SELECT string_agg(required.name_ar, ', ')
  INTO missing_names
  FROM (
    VALUES
      ('الرياضة'),
      ('الأطفال والقصص'),
      ('الكوميديا'),
      ('التاريخ'),
      ('الفلسفة والفكر'),
      ('الأخبار والسياسة'),
      ('السفر')
  ) AS required(name_ar)
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.categories existing
    WHERE btrim(existing.name_ar) = btrim(required.name_ar)
  );

  IF missing_names IS NOT NULL THEN
    RAISE EXCEPTION 'Catalog categories could not be created: %', missing_names;
  END IF;
END $$;

COMMIT;
