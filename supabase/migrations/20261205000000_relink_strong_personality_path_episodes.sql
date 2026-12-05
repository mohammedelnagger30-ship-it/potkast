BEGIN;

DO $repair$
DECLARE
  v_updated_rows integer;
BEGIN
  -- Keep the two unverified episode matches unlinked rather than assigning the wrong recording.
  IF EXISTS (
    SELECT 1
    FROM (
      VALUES
        ('d4000000-0000-4000-8000-000000000101'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '082c5138-2c63-46ec-ae74-9b660f3fbb88'::uuid),
        ('d4000000-0000-4000-8000-000000000102'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '8200d80a-8713-4a52-b6b0-c8242d53ecf4'::uuid),
        ('d4000000-0000-4000-8000-000000000103'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '5cdf5917-194e-4e25-8e24-c230111432b9'::uuid),
        ('d4000000-0000-4000-8000-000000000105'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '12219b64-99f6-4945-96a3-3022dd4a4f75'::uuid),
        ('d4000000-0000-4000-8000-000000000106'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '26f614b3-2b6e-43b2-8b9e-4381af43a2c7'::uuid),
        ('d4000000-0000-4000-8000-000000000201'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'f2c07ab3-a43f-4acb-ae79-7b8f34ef3951'::uuid),
        ('d4000000-0000-4000-8000-000000000203'::uuid, '9e90a0bf-13d4-4545-89e2-0fac4170e061'::uuid, 'ea45c761-2da0-480b-9d83-b3a7752a73b4'::uuid),
        ('d4000000-0000-4000-8000-000000000204'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, 'a2139390-d1cf-49f2-ac9d-f330393a84d3'::uuid),
        ('d4000000-0000-4000-8000-000000000205'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '28dbc934-e111-4767-98b6-f57ebb5bee47'::uuid),
        ('d4000000-0000-4000-8000-000000000206'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '1e988708-7b22-4573-8f2d-676bb7a421b0'::uuid),
        ('d4000000-0000-4000-8000-000000000207'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '8954d4f3-0953-40af-bb01-e5860f678899'::uuid),
        ('d4000000-0000-4000-8000-000000000208'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, NULL::uuid),
        ('d4000000-0000-4000-8000-000000000301'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '13d61854-5439-4515-b3fb-31b95cd9ef1a'::uuid),
        ('d4000000-0000-4000-8000-000000000303'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, '89fe1ac8-2f05-4dd2-bbe4-4b4f7964f85d'::uuid),
        ('d4000000-0000-4000-8000-000000000304'::uuid, 'd2c7566a-db21-4c21-be73-f7f5455d5614'::uuid, 'e41b3d14-222c-4f74-951a-1a4dc7c9e13a'::uuid),
        ('d4000000-0000-4000-8000-000000000305'::uuid, '7bc4556e-5145-4415-8128-a9800ddf4a03'::uuid, NULL::uuid),
        ('d4000000-0000-4000-8000-000000000306'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '98ecf7a4-4c5e-458e-bfde-13295a3fdbd7'::uuid),
        ('d4000000-0000-4000-8000-000000000307'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '72f46b25-5eed-4007-9247-f72c8c3a28a7'::uuid),
        ('d4000000-0000-4000-8000-000000000402'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'c526a7f9-dd4d-483a-bab3-74f445f54847'::uuid)
    ) AS links(step_id, podcast_id, episode_id)
    WHERE NOT EXISTS (
      SELECT 1
      FROM public.podcasts p
      WHERE p.id = links.podcast_id
    )
    OR (
      links.episode_id IS NOT NULL
      AND NOT EXISTS (
        SELECT 1
        FROM public.episodes e
        WHERE e.id = links.episode_id
          AND e.podcast_id = links.podcast_id
      )
    )
  ) THEN
    RAISE EXCEPTION 'A replacement podcast or episode for the strong-personality path is missing.';
  END IF;

  UPDATE public.learning_path_steps s
  SET source_url = '/podcasts/' || links.podcast_id::text,
      linked_episode_id = COALESCE(links.episode_id, s.linked_episode_id)
  FROM (
    VALUES
      ('d4000000-0000-4000-8000-000000000101'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '082c5138-2c63-46ec-ae74-9b660f3fbb88'::uuid),
      ('d4000000-0000-4000-8000-000000000102'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '8200d80a-8713-4a52-b6b0-c8242d53ecf4'::uuid),
      ('d4000000-0000-4000-8000-000000000103'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '5cdf5917-194e-4e25-8e24-c230111432b9'::uuid),
      ('d4000000-0000-4000-8000-000000000105'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '12219b64-99f6-4945-96a3-3022dd4a4f75'::uuid),
      ('d4000000-0000-4000-8000-000000000106'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, '26f614b3-2b6e-43b2-8b9e-4381af43a2c7'::uuid),
      ('d4000000-0000-4000-8000-000000000201'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'f2c07ab3-a43f-4acb-ae79-7b8f34ef3951'::uuid),
      ('d4000000-0000-4000-8000-000000000203'::uuid, '9e90a0bf-13d4-4545-89e2-0fac4170e061'::uuid, 'ea45c761-2da0-480b-9d83-b3a7752a73b4'::uuid),
      ('d4000000-0000-4000-8000-000000000204'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, 'a2139390-d1cf-49f2-ac9d-f330393a84d3'::uuid),
      ('d4000000-0000-4000-8000-000000000205'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '28dbc934-e111-4767-98b6-f57ebb5bee47'::uuid),
      ('d4000000-0000-4000-8000-000000000206'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '1e988708-7b22-4573-8f2d-676bb7a421b0'::uuid),
      ('d4000000-0000-4000-8000-000000000207'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '8954d4f3-0953-40af-bb01-e5860f678899'::uuid),
      ('d4000000-0000-4000-8000-000000000208'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, NULL::uuid),
      ('d4000000-0000-4000-8000-000000000301'::uuid, 'aa6e8f5a-08a0-4ccb-9ac1-aa3625612afe'::uuid, '13d61854-5439-4515-b3fb-31b95cd9ef1a'::uuid),
      ('d4000000-0000-4000-8000-000000000303'::uuid, '9129f681-fb4b-4296-b9f3-f01769a0b5a4'::uuid, '89fe1ac8-2f05-4dd2-bbe4-4b4f7964f85d'::uuid),
      ('d4000000-0000-4000-8000-000000000304'::uuid, 'd2c7566a-db21-4c21-be73-f7f5455d5614'::uuid, 'e41b3d14-222c-4f74-951a-1a4dc7c9e13a'::uuid),
      ('d4000000-0000-4000-8000-000000000305'::uuid, '7bc4556e-5145-4415-8128-a9800ddf4a03'::uuid, NULL::uuid),
      ('d4000000-0000-4000-8000-000000000306'::uuid, '9325ad6b-9fb1-4156-b212-a1f052951930'::uuid, '98ecf7a4-4c5e-458e-bfde-13295a3fdbd7'::uuid),
      ('d4000000-0000-4000-8000-000000000307'::uuid, '7e728992-8ab0-492f-bbbe-6fd9dc25e496'::uuid, '72f46b25-5eed-4007-9247-f72c8c3a28a7'::uuid),
      ('d4000000-0000-4000-8000-000000000402'::uuid, 'bf2adf33-f638-43d9-b21a-859af3a91bf7'::uuid, 'c526a7f9-dd4d-483a-bab3-74f445f54847'::uuid)
  ) AS links(step_id, podcast_id, episode_id)
  WHERE s.id = links.step_id
    AND s.path_id = 'd4000000-0000-4000-8000-000000000001'::uuid;

  GET DIAGNOSTICS v_updated_rows = ROW_COUNT;
  IF v_updated_rows <> 19 THEN
    RAISE EXCEPTION 'Expected to repair 19 learning-path steps, updated %.', v_updated_rows;
  END IF;
END;
$repair$;

COMMIT;
