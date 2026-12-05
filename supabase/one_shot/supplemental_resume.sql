-- Apply only the nine supplemental migrations to an already-migrated database.
-- Run only when resuming from the first migration listed below.
-- Files in order:
--   20261201000000_seed_positive_addiction_catalog.sql
--   20261201010000_professional_learning_paths.sql
--   20261201020000_strong_personality_learning_path.sql
--   20261201030000_merge_confidence_path_safely.sql
--   20261201040000_learning_paths_evidence_patch.sql
--   20261202000000_grant_browser_table_access.sql
--   20261203000000_expand_catalog_categories.sql
--   20261205000000_relink_strong_personality_path_episodes.sql
--   20261205010000_weekly_xp_and_single_admin.sql



-- ============================================================
-- FILE: 20261201000000_seed_positive_addiction_catalog.sql
-- ============================================================

-- Idempotently seed the Positive Addiction host, podcast, and official RSS episodes.
-- ============================================================================
--  إدمان إيجابي | Positive Addiction — استيراد كل حلقات الخلاصة الرسمية (48 حلقة)
--  المصدر: https://media.rss.com/positiveaddiction/feed.xml
--  البودكاست: 7fcfc3e2-9c0d-45b8-89b4-e0a200c361db
--  آمن لإعادة التشغيل: يتخطى أي حلقة موجودة بنفس رابط الصوت.
--  ملاحظة: الحلقات تُستورد كحلقات صوتية حقيقية، وليست فيديوهات.
-- ============================================================================

begin;

-- Ensure this supplemental feed has a stable host and podcast before adding episodes.
INSERT INTO public.hosts (id, name_ar, slug, photo_url, cover_url, title_ar, specialty_ar, bio_ar, country, is_verified)
VALUES ('f871edd8-dbb1-4332-a686-8a014067020f'::uuid, 'عبدالرزاق الحاج سعيد', 'positive-addiction', '', '', '', 'تنمية ذات وعقل باطن', '', '', true)
ON CONFLICT DO NOTHING;

UPDATE public.podcasts p
SET host_id = h.id
FROM public.hosts h
WHERE h.slug = 'positive-addiction' AND p.host_id IS NULL
  AND p.host_name = 'عبدالرزاق الحاج سعيد'
  AND lower(btrim(p.title)) = lower(btrim('إدمان إيجابي'));

INSERT INTO public.podcasts (id, title, description, host_name, host_bio, host_id, type, cover_url)
SELECT '7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid, 'إدمان إيجابي', 'Official RSS feed for Positive Addiction.', 'عبدالرزاق الحاج سعيد', '', h.id, 'psychology', ''
FROM public.hosts h
WHERE h.slug = 'positive-addiction'
  AND NOT EXISTS (SELECT 1 FROM public.podcasts p WHERE p.host_id = h.id AND lower(btrim(p.title)) = lower(btrim('إدمان إيجابي')))
ON CONFLICT DO NOTHING;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.hosts WHERE slug = 'positive-addiction') THEN
    RAISE EXCEPTION 'Positive Addiction host could not be resolved by slug.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))) THEN
    RAISE EXCEPTION 'Positive Addiction podcast could not be resolved for the host.';
  END IF;
END $$;


with target_podcast as (
  select p.id from public.podcasts p join public.hosts h on h.id=p.host_id
  where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))
  order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc, p.created_at, p.id limit 1
), feed(title, description, audio_url, duration_seconds, published_at) as (
  values
  ('قصة ملهمة: كيف بدأ التحوّل الشخصي في حياة جو ديسبينزا؟', 'إدمان إيجابي | Positive Addiction قصة ملهمة: كيف بدأ التحوّل الشخصي في حياة جو ديسبينزا؟ رابط الحلقة على يوتيوب https://youtu.be/4Z6GDKZXZsA', 'https://content.rss.com/episodes/251694/1815125/positiveaddiction/2024_12_24_14_50_22_9bebb156-f466-43be-9875-e8c87e6bd09e.mp3', 295, '2024-12-26T18:00:13.000Z'::timestamptz),
  ('معجزة التأمّل | كيف خلق التأمّل معجزة ماليّة في حياة باميلا؟', 'إدمان إيجابي | Positive Addiction معجزة التأمّل | كيف خلق التأمّل معجزة ماليّة في حياة باميلا؟ رابط الحلقة على يوتيوب https://youtu.be/GPPCkJIxyV4', 'https://content.rss.com/episodes/251694/1815122/positiveaddiction/2024_12_24_14_46_30_839d0b7a-9189-4daa-ac27-ac032d0b9832.mp3', 345, '2024-12-24T14:46:34.000Z'::timestamptz),
  ('تحويل الطاقة المدمّرة إلى طاقة خلّاقة', 'إدمان إيجابي | Positive Addiction تحويل الطاقة المدمّرة إلى طاقة خلّاقة رابط الحلقة على يوتيوب https://youtu.be/XcvSy7uRr0c', 'https://content.rss.com/episodes/251694/1815119/positiveaddiction/2024_12_24_14_42_59_66f362a4-14a3-4c77-afb4-dbcc8aef0d8c.mp3', 497, '2024-12-24T14:43:06.000Z'::timestamptz),
  ('كيف يبدأ الإدمان؟ وماهي أسبابه؟', 'إدمان إيجابي | Positive Addiction كيف يبدأ الإدمان؟ وماهي أسبابه؟ رابط الحلقة على يوتيوب https://youtu.be/DX5aPNmSDi4', 'https://content.rss.com/episodes/251694/1815117/positiveaddiction/2024_12_24_14_39_29_5c963772-d5e8-4415-a108-11242b2af7a2.mp3', 676, '2024-12-24T14:39:35.000Z'::timestamptz),
  ('كيف يؤثّر التغيّر الشخصي على علاقاتنا مع الآخرين؟', 'إدمان إيجابي | Positive Addiction كيف يؤثّر التغيّر الشخصي على علاقاتنا مع الآخرين؟ رابط الحلقة على يوتيوب https://youtu.be/DeXJFAZVU4Q', 'https://content.rss.com/episodes/251694/1815114/positiveaddiction/2024_12_24_14_36_28_905d0348-145d-4f5d-ad5e-d9ec2d512890.mp3', 445, '2024-12-24T14:36:35.000Z'::timestamptz),
  ('ماهي حقيقة أزمة منتصف العمر؟', 'إدمان إيجابي | Positive Addiction ماهي حقيقة أزمة منتصف العمر؟ رابط الحلقة على يوتيوب https://youtu.be/SSkWMyEk1zk', 'https://content.rss.com/episodes/251694/1815110/positiveaddiction/2024_12_24_14_33_18_112700ad-038a-4c2a-aa0d-beff052fce2b.mp3', 553, '2024-12-24T14:33:26.000Z'::timestamptz),
  ('لماذا نخفي شخصيّتنا الحقيقية؟', 'إدمان إيجابي | Positive Addiction لماذا نخفي شخصيّتنا الحقيقية؟ رابط الحلقة على يوتيوب https://youtu.be/3I3d1PZ9_5c', 'https://content.rss.com/episodes/251694/1756775/positiveaddiction/2024_11_15_21_16_49_14850fa8-2731-4e2a-ab51-7a4a87528ac0.mp3', 543, '2024-11-15T21:17:23.000Z'::timestamptz),
  ('الحقيقة الجوهرية للتأمّل', 'إدمان إيجابي | Positive Addiction الحقيقة الجوهرية للتأمّل رابط الحلقة على يوتيوب https://youtu.be/GN-C_0f8ouo', 'https://content.rss.com/episodes/251694/1740490/positiveaddiction/2024_11_06_21_12_59_5caa6e76-f6df-4b84-9b96-f257dc850cc5.mp3', 895, '2024-11-07T18:00:16.000Z'::timestamptz),
  ('كيف نتحرّر من شعور الكراهية ونتحوّل إلى أشخاص متعاطفين؟', 'إدمان إيجابي | Positive Addiction كيف نتحرّر من شعور الكراهية ونتحوّل إلى أشخاص متعاطفين؟ رابط الحلقة على يوتيوب https://youtu.be/tvYH4ZHDpo8', 'https://content.rss.com/episodes/251694/1740487/positiveaddiction/2024_11_06_21_10_19_7e7910da-d81b-450f-949c-585296ae2460.mp3', 802, '2024-11-06T21:10:23.000Z'::timestamptz),
  ('الأدمغة الثلاثة | الانتقال من التفكير إلى الشعور إلى الوجود', 'إدمان إيجابي | Positive Addiction الأدمغة الثلاثة | الانتقال من التفكير إلى الشعور إلى الوجود رابط الحلقة على يوتيوب https://youtu.be/wFH32X5hfSw', 'https://content.rss.com/episodes/251694/1740483/positiveaddiction/2024_11_06_21_06_22_c3e9875a-e12f-4f34-bd8a-6a21797b0d14.mp3', 719, '2024-11-06T21:06:28.000Z'::timestamptz),
  ('دور الدماغ في عملية التأمّل | تغيير شكل الدماغ بالفكر وحده', 'إدمان إيجابي | Positive Addiction دور الدماغ في عملية التأمّل | تغيير شكل الدماغ بالفكر وحده رابط الحلقة على يوتيوب https://youtu.be/TiynJa-RLVA', 'https://content.rss.com/episodes/251694/1740474/positiveaddiction/2024_11_06_21_01_13_27870e80-ae38-4f8c-b4ae-ab3ec69262bd.mp3', 455, '2024-11-06T21:01:21.000Z'::timestamptz),
  ('تحرير الطاقة من الجسد | الانتقال من النجاة إلى الإبداع', 'إدمان إيجابي | Positive Addiction تحرير الطاقة من الجسد | الانتقال من النجاة إلى الإبداع رابط الحلقة على يوتيوب https://youtu.be/meTN2-XMHVg', 'https://content.rss.com/episodes/251694/1740465/positiveaddiction/2024_11_06_20_57_26_f04366b6-ff23-407a-b1f9-8123eeeaca43.mp3', 595, '2024-11-06T20:57:32.000Z'::timestamptz),
  ('تحويل الفكرة إلى تجربة | معجزة الفص الجبهي في الدماغ', 'إدمان إيجابي | Positive Addiction تحويل الفكرة إلى تجربة | معجزة الفص الجبهي في الدماغ رابط الحلقة على يوتيوب https://youtu.be/wz8zWeAUdis', 'https://content.rss.com/episodes/251694/1740462/positiveaddiction/2024_11_06_20_54_10_3b99640a-670f-4f3e-83d6-e4a85baeee76.mp3', 479, '2024-11-06T20:54:13.000Z'::timestamptz),
  ('الوعي بالذات | الخطوة الأولى لتكوين شخصية جديدة', 'إدمان إيجابي | Positive Addiction الوعي بالذات | الخطوة الأولى لتكوين شخصية جديدة رابط الحلقة على يوتيوب https://youtu.be/1rTxRKKtYEc', 'https://content.rss.com/episodes/251694/1740452/positiveaddiction/2024_11_06_20_48_52_dc42f968-0aa5-4614-99c2-897afa21b91a.mp3', 477, '2024-11-06T20:48:57.000Z'::timestamptz),
  ('قصة مدهشة: شخص تعافى من السرطان بالفكر وحده!', 'إدمان إيجابي | Positive Addiction قصة مدهشة: شخص تعافى من السرطان بالفكر وحده! رابط الحلقة على يوتيوب https://youtu.be/U1L1Pw5vn1A', 'https://content.rss.com/episodes/251694/1666540/positiveaddiction/2024_09_21_22_52_53_aa674930-cb8a-47e4-9887-a49082011c92.mp3', 485, '2024-09-21T22:53:10.000Z'::timestamptz),
  ('ماهو الإيغو؟ ومالفرق بين الذات الأنانية والذات العليا؟', 'إدمان إيجابي | Positive Addiction كيف نفكّر ونشعر ونتصرف في حالة الخطر؟ رابط الحلقة على يوتيوب https://youtu.be/GcXPDDOKVYE', 'https://content.rss.com/episodes/251694/1666539/positiveaddiction/2024_09_21_22_48_56_eb444e92-7d44-4430-abae-73742b5b921f.mp3', 450, '2024-09-21T22:48:59.000Z'::timestamptz),
  ('كيف نفكّر ونشعر ونتصرف في حالة الخطر؟', 'إدمان إيجابي | Positive Addiction كيف نفكّر ونشعر ونتصرف في حالة الخطر؟ رابط الحلقة على يوتيوب https://youtu.be/qElOubHHwFg', 'https://content.rss.com/episodes/251694/1620006/positiveaddiction/2024_08_20_16_21_18_59e10344-af9a-4a5a-8c9e-e45ec65830f2.mp3', 610, '2024-08-22T17:00:39.000Z'::timestamptz),
  ('التفسير العلمي للتجارب الروحية | تجاوز البيئة والجسد والزمن', 'إدمان إيجابي | Positive Addiction التفسير العلمي للتجارب الروحية | تجاوز البيئة والجسد والزمن رابط الحلقة على يوتيوب https://youtu.be/3Eb5zzpIo38', 'https://content.rss.com/episodes/251694/1619997/positiveaddiction/2024_08_20_16_15_26_d746b80b-6347-416a-a02a-5346daeb0744.mp3', 348, '2024-08-20T16:15:29.000Z'::timestamptz),
  ('كيف تتكوّن شخصية الإنسان؟ وهل يمكن تعديلها؟', 'إدمان إيجابي | Positive Addiction كيف تتكوّن شخصية الإنسان؟ وهل يمكن تعديلها؟ رابط الحلقة على يوتيوب https://youtu.be/Gt4DikZ_VB8', 'https://content.rss.com/episodes/251694/1619991/positiveaddiction/2024_08_20_16_11_20_52c89202-ef1a-4ad7-a431-cbed019a7613.mp3', 548, '2024-08-20T16:11:26.000Z'::timestamptz),
  ('لماذا نجد صعوبة في التعامل مع اللحظة الراهنة؟', 'إدمان إيجابي | Positive Addiction لماذا نجد صعوبة في التعامل مع اللحظة الراهنة؟ رابط الحلقة على يوتيوب https://youtu.be/B6674n21te8', 'https://content.rss.com/episodes/251694/1619980/positiveaddiction/2024_08_20_16_04_58_c6cb28ed-3432-4175-91f7-6c20f9fd6f51.mp3', 422, '2024-08-20T16:05:03.000Z'::timestamptz),
  ('هل نستطيع تغيير بيولوجيا الجسد بالفكر وحده؟', 'إدمان إيجابي | Positive Addiction هل نستطيع تغيير بيولوجيا الجسد بالفكر وحده؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=cmzXh4DZ10k&t=93s', 'https://content.rss.com/episodes/251694/1596832/positiveaddiction/2024_08_03_15_59_03_17bec991-8798-4f6b-95e1-95970cdb1da8.mp3', 440, '2024-08-03T15:59:09.000Z'::timestamptz),
  ('لماذا يؤثّر الماضي على حاضرنا ومستقبلنا؟', 'إدمان إيجابي | Positive Addiction لماذا يؤثّر الماضي على حاضرنا ومستقبلنا؟ رابط الحلقة على يوتيوب https://youtu.be/KqXk-SyZTy8', 'https://content.rss.com/episodes/251694/1557105/positiveaddiction/2024_07_05_17_11_29_5c588f3a-33dd-45e3-9c8d-e2cf829ae41c.mp3', 390, '2024-07-05T17:15:40.000Z'::timestamptz),
  ('الإدمان العاطفي | كيف تدمن على المشاعر السلبية؟', 'إدمان إيجابي | Positive Addiction الإدمان العاطفي | كيف تدمن على المشاعر السلبية؟ رابط الحلقة على يوتيوب https://youtu.be/lpEJ1TERMkE', 'https://content.rss.com/episodes/251694/1550077/positiveaddiction/2024_06_30_13_02_15_0ba788ca-3afd-456e-bef6-77260f87c8dc.mp3', 771, '2024-06-30T13:02:19.000Z'::timestamptz),
  ('هل يستطيع التفكير الايجابي لوحده أن يتغلب على المشاعر السلبية؟', 'إدمان إيجابي | Positive Addiction هل يستطيع التفكير الايجابي لوحده أن يتغلب على المشاعر السلبية؟ رابط الحلقة على يوتيوب https://youtu.be/eVFU4pVX80E', 'https://content.rss.com/episodes/251694/1550074/positiveaddiction/2024_06_30_12_58_42_8fa8ac20-62fc-4b4e-ac5a-e140ebc44dad.mp3', 389, '2024-06-30T12:58:44.000Z'::timestamptz),
  ('كيف يوثّر العقل الباطن على حياتنا؟', 'إدمان إيجابي | Positive Addiction كيف يوثّر العقل الباطن على حياتنا؟ رابط الحلقة على يوتيوب https://youtu.be/7fCHBCmOyak', 'https://content.rss.com/episodes/251694/1534093/positiveaddiction/2024_06_21_16_31_25_f555a825-8819-4c22-8ff9-8d4e1c5e3d81.mp3', 416, '2024-06-21T18:00:19.000Z'::timestamptz),
  ('حلقة التفكير والشعور | لماذا لايفكّر معظم البشر خارج مجال الجسد؟', 'Positive Addiction | إدمان إيجابي رابط الحلقة على يوتيوب https://youtu.be/jOF_tlwUyC4?si=201cPvTzgZfuSTrV', 'https://content.rss.com/episodes/251694/1529988/positiveaddiction/2024_06_18_16_17_56_ff7b3bc1-fc08-4797-b79d-de7a37f7f266.mp3', 385, '2024-06-18T16:17:59.000Z'::timestamptz),
  ('التأثير المتبادل بين العقل والجسد | فهم التأثير الكهروكيميائي بين الدماغ والجسد', 'Positive Addiction | إدمان إيجابي رابط الحلقة على يوتيوب https://youtu.be/glT4BUgRReg', 'https://content.rss.com/episodes/251694/1521387/positiveaddiction/2024_06_11_18_55_35_fd6792d0-10c7-4c25-9929-16285a18ec00.mp3', 353, '2024-06-12T16:00:24.000Z'::timestamptz),
  ('كيف يمكن أن تؤّثر أفكارنا على صحتنا الجسديّة | تحويل الفكرة إلى تجربة', 'إدمان إيجابي | Positive Addiction كيف يمكن أن تؤّثر أفكارنا على صحتنا الجسديّة | تحويل الفكرة إلى تجربة', 'https://content.rss.com/episodes/251694/1511972/positiveaddiction/2024_06_05_18_54_13_df8dfef7-5e66-4885-90b5-4e6076726f5f.mp3', 478, '2024-06-07T17:00:22.000Z'::timestamptz),
  ('أشخاص غيروا التاريخ بالفكر وحده | تجاوز البيئة عند العظماء', 'إدمان إيجابي | Positive Addiction أشخاص غيّروا التاريخ بالفكر وحده | تجاوز البيئة عند العظماء رابط الحلقة على يوتيوب https://youtu.be/ZqaxRAw8dWI', 'https://content.rss.com/episodes/251694/1502314/positiveaddiction/2024_05_30_15_57_55_2731f66d-a4b1-4405-8506-c79cd5c4b0b4.mp3', 378, '2024-05-31T17:00:52.000Z'::timestamptz),
  ('هل الإنسان مسيّر أم مخيّر؟ | علم الأعصاب يجيب على هذا السؤال', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=R8-5BMub_A0', 'https://content.rss.com/episodes/251694/1493386/positiveaddiction/2024_05_25_16_15_36_f52ee033-4a8a-4daf-bf80-d1159b2e4dba.mp3', 431, '2024-05-25T16:15:44.000Z'::timestamptz),
  ('لماذا تؤثّر البيئة الخارجية على أفكارنا ومشاعرنا؟ | تفسير النظرية الحديثة لعلم الأعصاب', 'إدمان إيجابي | Positive Addiction لماذا تؤثّر البيئة الخارجية على أفكارنا ومشاعرنا؟ | تفسير النظرية الحديثة لعلم الأعصاب رابط الحلقة على يوتيوب... https://youtu.be/k6NrL0cR6rA', 'https://content.rss.com/episodes/251694/1482200/positiveaddiction/2024_05_16_18_46_27_0b335854-7e7e-44b3-9675-a04bc6002103.mp3', 574, '2024-05-16T18:46:35.000Z'::timestamptz),
  ('قدرة التخيّل على خلق المعجزات | قصة مذهلة يرويها الدكتور جو ديسبينزا', 'إدمان إيجابي | Positive Addiction قدرة التخيّل على خلق المعجزات | قصة مذهلة يرويها الدكتور جو ديسبينزا رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=I_0a-BILTvM', 'https://content.rss.com/episodes/251694/1471444/positiveaddiction/2024_05_08_19_59_11_734a50d1-9072-4a1d-9c14-72ec5f4a6949.mp3', 417, '2024-05-08T19:59:18.000Z'::timestamptz),
  ('لماذا ندعوا الله ولا يستجيب؟! | سرّ الدخول إلى عالم الإمكانيات اللامتناهية', 'إدمان إيجابي | Positive Addiction لماذا ندعوا الله ولا يستجيب؟! | سرّ الدخول إلى عالم الإمكانيات اللامتناهية', 'https://content.rss.com/episodes/251694/1459093/positiveaddiction/2024_04_30_13_43_24_e8b2623c-d4c0-4ef1-b591-4681750c2b1a.mp3', 423, '2024-04-30T13:43:27.000Z'::timestamptz),
  ('الثواب والعقاب حسب فيزياء الكم | تفسير علمي للكارما', 'إدمان إيجابي | Positive Addiction الثواب والعقاب حسب فيزياء الكم | تفسير علمي للكارما رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=4VV0vsb-Aj0', 'https://content.rss.com/episodes/251694/1451018/positiveaddiction/2024_04_24_17_27_48_3ef76f58-d078-4441-a21b-1bd164e8be19.mp3', 393, '2024-04-24T17:27:51.000Z'::timestamptz),
  ('هل يمكن إثبات وجود الله من خلال فيزياء الكم؟', 'إدمان إيجابي | Positive Addiction هل يمكن إثبات وجود الله من خلال فيزياء الكم؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Q8F49KYOK5k', 'https://content.rss.com/episodes/251694/1436344/positiveaddiction/2024_04_14_14_48_50_de3ec872-3bff-40f8-a7af-866501ad8810.mp3', 400, '2024-04-14T15:04:47.000Z'::timestamptz),
  ('هل يملك الدعاء تأثير حقيقي حسب فيزياء الكم؟', 'إدمان إيجابي | Positive Addiction هل يملك الدعاء تأثير حقيقي حسب فيزياء الكم؟ رابط الحلقة على يوتيوب https://youtu.be/i60xDpfAaos', 'https://content.rss.com/episodes/251694/1422229/positiveaddiction/2024_04_04_13_30_59_4d5e40fb-cdba-403c-8059-08422d08b482.mp3', 461, '2024-04-04T13:31:01.000Z'::timestamptz),
  ('قانون كن فيكون في فيزياء الكم! | هل يملك الإنسان القدرة على جذب مايريد؟', 'إدمان إيجابي | Positive Addiction قانون كن فيكون في فيزياء الكم! | هل يملك الإنسان القدرة على جذب مايريد؟ رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=D15SKZIa1mU', 'https://content.rss.com/episodes/251694/1405572/positiveaddiction/2024_03_24_21_25_29_da762cac-46a6-467d-967c-c25d426e547a.mp3', 438, '2024-03-24T21:25:34.000Z'::timestamptz),
  ('هل يمكن معرفة الحقيقة المطلقة بالاعتماد على فيزياء الكم؟!', 'إدمان إيجابي | Positive Addiction هل يمكن معرفة الحقيقة المطلقة بالاعتماد على فيزياء الكم؟! | الفصل الأول - الحلقة الخامسة رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=rnuSXv_-GyU', 'https://content.rss.com/episodes/251694/1341359/positiveaddiction/2024_02_11_21_05_20_409b3e58-6e4c-4937-bd32-04f999749620.mp3', 456, '2024-02-11T21:05:23.000Z'::timestamptz),
  ('هل يملك العقل البشري القدرة على تغيير الواقع؟!', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=xX4P4JTbZHc&t=66s', 'https://content.rss.com/episodes/251694/1339456/positiveaddiction/2024_02_10_00_41_57_b41fcd6f-7f22-47e7-bf67-5d35922753ab.mp3', 469, '2024-02-10T00:42:04.000Z'::timestamptz),
  ('هل يمكن إثبات وجود الروح من خلال فيزياء الكم؟!', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=PYTl06a4Xps&t=40s', 'https://content.rss.com/episodes/251694/1339453/positiveaddiction/2024_02_10_00_38_33_379e46dd-1b67-42a3-bc7d-64b71f5875fd.mp3', 366, '2024-02-10T00:38:43.000Z'::timestamptz),
  ('حصول اينشتاين على نوبل و ولادة علم فيزياء الكم', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=_o8JMM-Iy70&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=8 للأشخاص الي ما فهمو التأثير الكهروضوئي بشكل كامل، هاد فيديو لشرح التأثير الكهروضوئي بأبسط طريقة ممكنة https://www.youtube.com/watch?v=0WGIpytTLuA&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=9', 'https://content.rss.com/episodes/251694/1339158/positiveaddiction/2024_02_09_20_31_01_83484550-6e9f-484c-baed-fa49c94f77e1.mp3', 491, '2024-02-09T20:31:09.000Z'::timestamptz),
  ('هل الضوء جسيم أم موجة؟', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=LOVEB9cNYaY&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=7', 'https://content.rss.com/episodes/251694/1339154/positiveaddiction/2024_02_09_20_25_32_c9949d82-34cc-40c0-ae80-257fe1b6aedd.mp3', 240, '2024-02-09T20:25:37.000Z'::timestamptz),
  ('إزالة الغموض عن التأمّل', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=UtQICTfLSuo&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=7', 'https://content.rss.com/episodes/251694/1339147/positiveaddiction/2024_02_09_20_21_12_71550205-dbca-4358-a7bf-f2b6558d3553.mp3', 396, '2024-02-09T20:21:17.000Z'::timestamptz),
  ('تجاوز الجسد و البيئة و الزمن', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب', 'https://content.rss.com/episodes/251694/1339141/positiveaddiction/2024_02_09_20_16_15_38d28874-1cc5-4fb0-853c-add466046601.mp3', 485, '2024-02-09T20:16:25.000Z'::timestamptz),
  ('أعظم عادة يمكنك كسرها هي عادة أن تكون نفسك', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=4fpditWU7LA&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=4', 'https://content.rss.com/episodes/251694/1339124/positiveaddiction/2024_02_09_20_06_11_9dfab730-1549-4400-b9dd-db300e4d9400.mp3', 408, '2024-02-09T20:06:15.000Z'::timestamptz),
  ('الدماغ البشري مسؤول عن كل شيء في حياتنا', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Nh7e2VYTFIY&list=PLikTrebyDU3ofLWzFigythW2ja8savrB_&index=3', 'https://content.rss.com/episodes/251694/1339103/positiveaddiction/2024_02_09_19_54_39_568efc11-d074-4707-b06a-461eed3436e2.mp3', 304, '2024-02-09T19:54:43.000Z'::timestamptz),
  ('عن مؤلف كتاب Breaking The Habit Of Being Yourself | (د. جو ديسبينزا Dr. Joe Dispenza)', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=Q9mWDETLBs8', 'https://content.rss.com/episodes/251694/1339095/positiveaddiction/2024_02_09_19_46_44_3cf95ef5-bd3f-436f-9d7e-2c00f9e7be23.mp3', 89, '2024-02-09T19:46:51.000Z'::timestamptz),
  ('هل توجد سعادة حقيقية بدون وجود عوامل خارجية؟', 'إدمان إيجابي | Positive Addiction رابط الحلقة على يوتيوب https://www.youtube.com/watch?v=wqwQ49Q7zIQ', 'https://content.rss.com/episodes/251694/1339086/positiveaddiction/2024_02_09_19_37_50_0ae97a8b-fe15-4cc0-90d3-5d42bf98b1eb.mp3', 161, '2024-02-09T19:38:04.000Z'::timestamptz)
)
insert into public.episodes (podcast_id, title, description, audio_url, duration_seconds, published_at)
select target_podcast.id, f.title, f.description, f.audio_url, f.duration_seconds, f.published_at
from feed f cross join target_podcast
where f.audio_url <> ''
  and not exists (select 1 from public.episodes e where e.podcast_id=target_podcast.id and (e.audio_url=f.audio_url or e.title=f.title))
  and not exists (select 1 from public.episodes e where replace(coalesce(e.audio_url,''),'&amp;','&')=replace(coalesce(f.audio_url,''),'&amp;','&') and lower(btrim(e.title))=lower(btrim(f.title)));

update public.podcasts p
set episodes_count = (select count(*) from public.episodes e where e.podcast_id = p.id)
where p.id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1);

commit;

-- التحقق ---------------------------------------------------------------------
select count(*) as episodes, min(published_at) as oldest, max(published_at) as newest
from public.episodes
where podcast_id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1);

select title, duration_seconds, published_at
from public.episodes
where podcast_id = (select p.id from public.podcasts p join public.hosts h on h.id=p.host_id where h.slug='positive-addiction' and lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) order by (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) desc,p.created_at,p.id limit 1)
order by published_at desc
limit 5;

-- ============================================================
-- FILE: 20261201010000_professional_learning_paths.sql
-- ============================================================

-- Rebuild evidence-based professional paths while preserving user progress.
-- ============================================================================
-- Professional learning paths upgrade
-- Idempotent: safe to run more than once.
-- 1) Removes 10 legacy duplicate paths with mismatched news episodes.
-- 2) Removes 4 redundant legacy paths (no enrollments) already covered by
--    the newer evidence-based paths.
-- 3) Rebuilds the 4 legacy paths that have real enrollments, preserving
--    progress by step_order, with 9 logically staged steps and real episodes.
-- 4) Adds an evidence summary to the 8 seeded professional paths.
-- ============================================================================

BEGIN;

-- Safety: refuse to delete any path that has real enrollments or progress.
DO $$
DECLARE bad int;
BEGIN
  SELECT count(*) INTO bad FROM public.user_path_enrollments WHERE path_id IN (
    '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
    'a9b71667-81e7-447b-ae14-94ddb912dee2',
    'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
    'f31c9df6-e634-4348-a020-53c8f4098c7c',
    'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
    'c1a04d89-2366-4393-8b9e-23f3ebb82355',
    'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
    'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
    '08a73c42-a57a-491e-a03c-a34c2f090b7e',
    'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
    'b1000001-0000-4000-8000-000000000002',
    'b1000001-0000-4000-8000-000000000005',
    'b1000001-0000-4000-8000-000000000006',
    'b1000001-0000-4000-8000-000000000007'
  );
  IF bad > 0 THEN
    RAISE EXCEPTION 'Refusing to delete % enrolled path(s).', bad;
  END IF;
  SELECT count(*) INTO bad
  FROM public.user_path_step_progress p
  JOIN public.learning_path_steps s ON s.id = p.step_id
  WHERE s.path_id IN (
    '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
    'a9b71667-81e7-447b-ae14-94ddb912dee2',
    'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
    'f31c9df6-e634-4348-a020-53c8f4098c7c',
    'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
    'c1a04d89-2366-4393-8b9e-23f3ebb82355',
    'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
    'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
    '08a73c42-a57a-491e-a03c-a34c2f090b7e',
    'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
    'b1000001-0000-4000-8000-000000000002',
    'b1000001-0000-4000-8000-000000000005',
    'b1000001-0000-4000-8000-000000000006',
    'b1000001-0000-4000-8000-000000000007'
  );
  IF bad > 0 THEN
    RAISE EXCEPTION 'Refusing to delete % path(s) with progress.', bad;
  END IF;
END $$;

-- Backup progress of the paths we rebuild, keyed by step_order.
-- SQL Editor requests may use different sessions, so keep this backup in a
-- private persistent table until the rebuilt steps are ready for restoration.
CREATE SCHEMA IF NOT EXISTS potkast_migration_internal;
REVOKE ALL ON SCHEMA potkast_migration_internal FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE IF NOT EXISTS potkast_migration_internal.professional_path_progress_backup (
  user_id uuid NOT NULL,
  path_id uuid NOT NULL,
  step_order integer NOT NULL,
  completed_at timestamptz,
  PRIMARY KEY (user_id, path_id, step_order)
);
ALTER TABLE potkast_migration_internal.professional_path_progress_backup ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE potkast_migration_internal.professional_path_progress_backup FROM PUBLIC, anon, authenticated, service_role;

INSERT INTO potkast_migration_internal.professional_path_progress_backup
  (user_id, path_id, step_order, completed_at)
SELECT p.user_id, s.path_id, s.step_order, p.completed_at
FROM public.user_path_step_progress p
JOIN public.learning_path_steps s ON s.id = p.step_id
WHERE s.path_id IN ('b1000001-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000008')
ON CONFLICT (user_id, path_id, step_order) DO NOTHING;

-- Remove legacy duplicates and redundant paths.
DELETE FROM public.learning_paths WHERE id IN (
  '18e49c6b-00fc-41ca-b2dd-eb1bc37b7b56',
  'a9b71667-81e7-447b-ae14-94ddb912dee2',
  'ea290be1-ab8d-48f6-8ffe-ae85a181a9ad',
  'f31c9df6-e634-4348-a020-53c8f4098c7c',
  'f0aa83f4-3c2e-4637-8482-e1971fc52e68',
  'c1a04d89-2366-4393-8b9e-23f3ebb82355',
  'b45b9931-1cb3-45e6-9d12-b968fcd99ebc',
  'e99a8f1e-8052-4f8c-9d66-9c89e4993228',
  '08a73c42-a57a-491e-a03c-a34c2f090b7e',
  'bf0586d7-75e4-4737-ad71-6f45e3a7c2cf',
  'b1000001-0000-4000-8000-000000000002',
  'b1000001-0000-4000-8000-000000000005',
  'b1000001-0000-4000-8000-000000000006',
  'b1000001-0000-4000-8000-000000000007'
);

-- الكفاءة المهنية والأداء العالي
UPDATE public.learning_paths SET
  title = 'الكفاءة المهنية والأداء العالي',
  description = 'مسار عملي من 6 أسابيع: تختار أولوياتك، تحمي وقت تركيزك، تتغلب على التسويف، وتحمي طاقتك من الاحتراق — بخطوات مرتبطة بحلقات حقيقية ومهام تطبيقية.',
  duration_weeks = 6,
  difficulty = 'intermediate',
  cover_emoji = '🎯',
  evidence_summary = 'مبني على مبادئ العمل العميق (كال نيوبورت)، وإدارة الطاقة بدل إدارة الوقت، وتصنيف منظمة الصحة العالمية للاحتراق الوظيفي، وأبحاث بناء العادات (جيمز كلير).'
WHERE id = 'b1000001-0000-4000-8000-000000000001';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000001';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000001-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000001', 1, 1, 'العمل العميق: كيف تستعيد تركيزك؟', 'لماذا صار التركيز ميزة نادرة؟ وكيف تبني جلسات عمل بلا مشتتات.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b240c482-1072-4981-972f-aba3b9b2ff0b'::uuid) THEN 'b240c482-1072-4981-972f-aba3b9b2ff0b'::uuid END, NULL, NULL, 20, 'العمل العميق يربط بين فترات التركيز المكثف وجودة الإنتاج؛ والخطوة تبدأ بالفهم قبل التطبيق.', 'Cal Newport — Deep Work', 'https://calnewport.com/books/deep-work/'),
  ('e1000001-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000001', 2, 1, 'الأولويات: احذر منطقة الـ 5%', 'معظم قراراتك اليومية لا تصنع الفرق؛ تعلّم كيف تختار القليل الذي يستحق.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '9eb8ac4e-14bd-49aa-ae0f-b4d73811c697'::uuid) THEN '9eb8ac4e-14bd-49aa-ae0f-b4d73811c697'::uuid END, NULL, NULL, 20, 'تحديد الأولويات يقلل تبديل المهام ويحمي الوقت من الأعمال منخفضة الأثر.', 'Harvard Business Review — Time Management', 'https://hbr.org/topic/subject/time-management'),
  ('e1000001-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000001', 3, 1, 'قاعدة الأولويات الثلاث', 'تمرين دقيقتين يحدد شكل يومك قبل أن يحدده الآخرون.', 'tip', NULL, NULL, 'قبل أن تفتح بريدك أو رسائل العمل، اكتب ثلاث مهام فقط تمثل 80% من قيمة يومك. لا تبدأ بأي شيء آخر قبل إنجاز الأولى.', 20, 'تقييد عدد المهام يقلل الحمل الذهني ويزيد احتمال الإنجاز.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000001-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000001', 4, 2, 'التسويف: افعلها اليوم', 'لماذا تؤجل ما تعرف أنه مهم؟ وكيف تكسر دائرة التأجيل بخطوة صغيرة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '10a6d46e-0b00-480d-84de-6d00652d12c7'::uuid) THEN '10a6d46e-0b00-480d-84de-6d00652d12c7'::uuid END, NULL, NULL, 20, 'تفكيك المهمة إلى خطوة أولى صغيرة يقلل حاجز البدء ويزيد فرص الاستمرار.', 'American Psychological Association — Procrastination', 'https://www.apa.org/topics/procrastination'),
  ('e1000001-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000001', 5, 2, 'إدارة الطاقة لا الوقت', 'الوقت ثابت، لكن طاقتك تتغير؛ تعلّم كيف توزّع أصعب المهام على أفضل ساعاتك.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e6e94bfa-ce79-4031-8992-62ea6355e637'::uuid) THEN 'e6e94bfa-ce79-4031-8992-62ea6355e637'::uuid END, NULL, NULL, 20, 'إدارة الطاقة تركز على الإيقاع اليومي والراحة المتقطعة بدل الضغط المستمر.', 'Harvard Business Review — Manage Your Energy, Not Your Time', 'https://hbr.org/2007/10/manage-your-energy-not-your-time'),
  ('e1000001-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000001', 6, 2, 'خطّط ليومك غداً', 'قبل النوم، اكتب مهام الغد الثلاث الأولى وحدد وقت أول جلسة تركيز.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '539ba027-041d-4948-baed-f09083b20046'::uuid) THEN '539ba027-041d-4948-baed-f09083b20046'::uuid END, NULL, 40, 'التخطيط المسبق يقلل قرارات الصباح ويزيد فرص البدء.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits'),
  ('e1000001-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000001', 7, 3, 'الاحتراق الوظيفي: متى تتوقف؟', 'الفرق بين التعب الطبيعي والاستنزاف المزمن، وعلامات تحتاج معها إلى تغيير.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '8895376e-08e9-4f0f-b55b-9bf5eca2857d'::uuid) THEN '8895376e-08e9-4f0f-b55b-9bf5eca2857d'::uuid END, NULL, NULL, 20, 'منظمة الصحة العالمية تصنف الاحتراق كظاهرة مرتبطة بالعمل وليست ضعفاً فردياً.', 'World Health Organization — Burn-out', 'https://www.who.int/news/item/28-05-2019-burn-out-an-occupational-phenomenon-international-classification-of-diseases'),
  ('e1000001-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000001', 8, 3, 'الإنتاجية بدون هوس', 'كيف تزيد إنتاجيتك دون أن تحوّل حياتك إلى قائمة مهام لا تنتهي؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '118a73f7-e64a-4192-a3ef-5bd01cd48d97'::uuid) THEN '118a73f7-e64a-4192-a3ef-5bd01cd48d97'::uuid END, NULL, NULL, 20, 'الإنتاجية المستدامة تربط النتيجة بالراحة والحدود الشخصية، لا بزيادة الساعات.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000001-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000001', 9, 3, 'مراجعة الأسبوع: ماذا أنجزت فعلاً؟', 'راجع أسبوعك في 5 دقائق: ما الذي أنجزته؟ ما الذي سرق وقتك؟ وما القرار الواحد للأسبوع القادم؟', 'reflection', NULL, NULL, 'اكتب ثلاثة أشياء: إنجاز واحد تفتخر به، عائق واحد تكرر، وقرار واحد ستغيّره.', 20, 'المراجعة الأسبوعية تحوّل التجربة إلى تعلّم وتكشف الفجوة بين النية والتنفيذ.', 'Harvard Business Review — The Feedback Fallacy', 'https://hbr.org/2019/03/the-feedback-fallacy');

-- مسار الصحة والعافية المتوازنة
UPDATE public.learning_paths SET
  title = 'مسار الصحة والعافية المتوازنة',
  description = '6 أسابيع لبناء أساس صحي واقعي: نوم أفضل، تغذية بلا خرافات، حركة يومية، وماء وعادات تصمد بعد انتهاء الحماس.',
  duration_weeks = 6,
  difficulty = 'beginner',
  cover_emoji = '🌿',
  evidence_summary = 'مبني على توصيات منظمة الصحة العالمية للنشاط البدني والتغذية، وإرشادات CDC للنوم والماء، ومبادئ بناء العادات.'
WHERE id = 'b1000001-0000-4000-8000-000000000003';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000003';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000003-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000003', 1, 1, 'عادات صحية من الخبراء', 'خمسة خبراء تغذية يلخصون ما يعمل فعلاً: طعام حقيقي، انتظام، وحركة يومية.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566'::uuid) THEN 'c9d1c72c-ef68-4c4c-8f7d-7b02096bc566'::uuid END, NULL, NULL, 20, 'توصيات الخبراء تتقاطع مع إرشادات منظمة الصحة العالمية حول التنوع الغذائي والحد من السكريات المضافة.', 'World Health Organization — Healthy Diet', 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet'),
  ('e1000003-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000003', 2, 1, 'نوم يستحق الاسم', 'كيف تحسن جودة نومك: التوقيت، بيئة الغرفة، وروتين ما قبل النوم.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a7ed96d4-bf69-4286-9a4f-88a9f320588e'::uuid) THEN 'a7ed96d4-bf69-4286-9a4f-88a9f320588e'::uuid END, NULL, NULL, 20, 'البالغون يحتاجون 7 ساعات نوم على الأقل بانتظام، وقلة النوم ترتبط بمخاطر صحية مزمنة.', 'CDC — How Much Sleep Do I Need?', 'https://www.cdc.gov/sleep/about_sleep/how_much_sleep.html'),
  ('e1000003-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000003', 3, 1, 'قاعدة 3-2-1 قبل النوم', 'ثلاث فواصل زمنية بسيطة تجهّز جسمك للنوم.', 'tip', NULL, NULL, 'أوقف الكافيين قبل 8 ساعات من النوم، والطعام الثقيل قبل 3 ساعات، والشاشات قبل ساعة. ثبّت وقت الاستيقاظ حتى في نهاية الأسبوع.', 20, 'روتين ثابت قبل النوم يحسن جودة النوم ومدة الاستمرار فيه.', 'CDC — Sleep', 'https://www.cdc.gov/sleep/index.html'),
  ('e1000003-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000003', 4, 2, 'قبل التمرين وبعده', 'أساسيات التمرين: تسخين، شدة مناسبة، وتعافٍ يمنع الإصابة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '123cb5d2-1319-4809-ac2e-e7d57fa83d8d'::uuid) THEN '123cb5d2-1319-4809-ac2e-e7d57fa83d8d'::uuid END, NULL, NULL, 20, 'منظمة الصحة العالمية توصي بـ150 دقيقة نشاط معتدل أسبوعياً للبالغين مع تمارين مقاومة مرتين أسبوعياً.', 'World Health Organization — Physical Activity', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('e1000003-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000003', 5, 2, 'التوتر والتغذية والتمرين', 'كيف يؤثر التوتر على اختياراتك الغذائية وقدرتك على الحركة؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '17eaefbc-39e9-4123-96ab-6fd7630cb448'::uuid) THEN '17eaefbc-39e9-4123-96ab-6fd7630cb448'::uuid END, NULL, NULL, 20, 'التوتر المزمن يؤثر على الشهية والنوم والطاقة، لذا تُعالج الصحة كمنظومة واحدة لا كأجزاء منفصلة.', 'American Psychological Association — Stress', 'https://www.apa.org/topics/stress'),
  ('e1000003-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000003', 6, 2, 'امشِ 20 دقيقة', 'مهمة واحدة اليوم: مشي متواصل 20 دقيقة، بلا هدف سوى الحركة.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '37e72030-65ad-4fac-912b-92124ba2aa72'::uuid) THEN '37e72030-65ad-4fac-912b-92124ba2aa72'::uuid END, NULL, 40, 'المشي اليومي أبسط شكل من النشاط المعتدل وأسهل عادة يمكن الالتزام بها.', 'World Health Organization — Physical Activity', 'https://www.who.int/news-room/fact-sheets/detail/physical-activity'),
  ('e1000003-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000003', 7, 3, 'الماء: أبسط عادة صحية', 'كم تحتاج من الماء؟ وكيف تجعل شربه عادة تلقائية لا عبئاً يومياً؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bcb2b5a4-5f00-4ca9-8ca9-28e309173659'::uuid) THEN 'bcb2b5a4-5f00-4ca9-8ca9-28e309173659'::uuid END, NULL, NULL, 20, 'الماء يدعم الوظائف الحيوية، والجهات الصحية توصي بجعله المشروب الأساسي بدل المشروبات السكرية.', 'CDC — Water and Healthier Drinks', 'https://www.cdc.gov/healthy-weight-growth/water-healthy-drinks/index.html'),
  ('e1000003-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000003', 8, 3, 'العادات الذرية: كيف تصمد العادة؟', 'لماذا تفشل العادات الكبيرة؟ وكيف تبني عادة صغيرة تصمد بعد اختفاء الحماس؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'c16a1818-32af-4ea7-ae23-abc2fb71a8cc'::uuid) THEN 'c16a1818-32af-4ea7-ae23-abc2fb71a8cc'::uuid END, NULL, NULL, 20, 'العادات تصمد عندما تكون صغيرة ومرتبطة بإشارة واضحة ومكافأة فورية.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits'),
  ('e1000003-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000003', 9, 3, 'الجسم الذي تريد أن تعيش فيه', 'اختر عادة واحدة فقط وحدد متى وأين ستحدث بالضبط.', 'reflection', NULL, NULL, 'اكتب: العادة، الوقت، والمكان. مثال: «أمشي 20 دقيقة بعد صلاة العصر من باب المنزل».', 20, 'تحديد السياق الزماني والمكاني يضاعف احتمال تكرار العادة.', 'James Clear — Atomic Habits', 'https://jamesclear.com/atomic-habits');

-- الطمأنينة اليومية: أدوات سريعة
UPDATE public.learning_paths SET
  title = 'الطمأنينة اليومية: أدوات سريعة',
  description = '3 أسابيع من الأدوات الصغيرة: تنفّس، تسمية المشاعر، حدود واضحة، وامتنان — تمارين تستخدمها في اللحظة التي تحتاجها.',
  duration_weeks = 3,
  difficulty = 'beginner',
  cover_emoji = '💙',
  evidence_summary = 'مبني على إرشادات NIMH للقلق والتوتر، وتقنيات التنفس البطيء (NHS)، ومبادئ تقدير الذات والحدود الشخصية، وأبحاث الامتنان (APA).'
WHERE id = 'b1000001-0000-4000-8000-000000000004';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000004';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000004-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000004', 1, 1, 'القلق اليومي: كيف تتعامل معه؟', 'القلق العادي مقابل القلق الذي يعطّل يومك، وأول خطوة عملية لكل منهما.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '8a740c33-dd55-40cd-ba27-e00ea93a1ce2'::uuid) THEN '8a740c33-dd55-40cd-ba27-e00ea93a1ce2'::uuid END, NULL, NULL, 20, 'فهم طبيعة القلق يقلل الخوف منه ويساعد على اختيار استجابة بدل التجنب.', 'NIMH — Anxiety Disorders', 'https://www.nimh.nih.gov/health/topics/anxiety-disorders'),
  ('e1000004-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000004', 2, 1, 'فن إدارة التوتر', 'ما الذي يحدث في جسمك عند التوتر؟ وكيف تعيده إلى حالة الاتزان؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'd9852c32-9af8-4184-a6b7-43b4334a8ede'::uuid) THEN 'd9852c32-9af8-4184-a6b7-43b4334a8ede'::uuid END, NULL, NULL, 20, 'إدارة التوتر تبدأ من تنظيم التنفس والحركة والنوم، وليس من إنكار المشاعر.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress'),
  ('e1000004-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000004', 3, 1, 'تنفّس 4-7-8', 'تمرين دقيقة واحدة يمكنك استخدامه قبل المقابلة أو بعد خلاف.', 'tip', NULL, NULL, 'شهيق 4 ثوانٍ، حبس 7 ثوانٍ، زفير 8 ثوانٍ. كرر 4 مرات. لا تشعر بدوار؛ عُد إلى تنفسك الطبيعي.', 20, 'التنفس البطيء يحفز الجهاز العصبي الباراسمبثاوي ويهدئ استجابة الجسم للتوتر.', 'NHS — Breathing exercises for stress', 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/'),
  ('e1000004-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000004', 4, 2, 'المشاعر: رسائل لا أعداء', 'لماذا لا تُحل المشاعر بالقمع؟ وكيف تسمّيها لتفهم ما تحتاجه؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '774f0a7a-8ef5-4b6e-9ea0-6739f9ff0c73'::uuid) THEN '774f0a7a-8ef5-4b6e-9ea0-6739f9ff0c73'::uuid END, NULL, NULL, 20, 'تسمية المشاعر بدقة (affect labeling) تقلل شدتها وتساعد على اختيار استجابة واعية.', 'American Psychological Association — Emotions', 'https://www.apa.org/topics/emotions'),
  ('e1000004-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000004', 5, 2, 'تقدير الذات: مواقف تبنيها', 'تقدير الذات ليس مدحاً للنفس، بل نتيجة مواقف صغيرة متكررة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '5f78b76c-470b-474f-b549-c1d2233674d6'::uuid) THEN '5f78b76c-470b-474f-b549-c1d2233674d6'::uuid END, NULL, NULL, 20, 'تقدير الذات يُبنى عبر أفعال قابلة للتحقق، لا عبر التأكيدات الإيجابية وحدها.', 'American Psychological Association — Self-Esteem', 'https://www.apa.org/topics/self-esteem'),
  ('e1000004-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000004', 6, 2, 'أعد صياغة فكرة سلبية', 'خذ فكرة واحدة تلاحقك اليوم، واكتب نسخة واقعية منها لا نسخة متشائمة ولا متفائلة زائفة.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '94810c3f-1f09-4d9f-a16e-a9d38de58587'::uuid) THEN '94810c3f-1f09-4d9f-a16e-a9d38de58587'::uuid END, NULL, 40, 'إعادة التقييم المعرفي تساعد على تغيير أثر الفكرة لا إنكار وجودها.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress'),
  ('e1000004-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000004', 7, 3, 'الحدود الشخصية ضرورية', 'كيف تقول «لا» دون عداء؟ وما الفرق بين الحدود والأنانية؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '010ed224-22e7-4ab7-b0d5-0e3897771abf'::uuid) THEN '010ed224-22e7-4ab7-b0d5-0e3897771abf'::uuid END, NULL, NULL, 20, 'الحدود الواضحة تحمي الطاقة النفسية وتقلل الاستياء المتراكم في العلاقات.', 'Mind — Relationships and boundaries', 'https://www.mind.org.uk/information-support/types-of-mental-health-problems/relationships/'),
  ('e1000004-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000004', 8, 3, 'الامتنان: تدريب يومي', 'لماذا لا يكفي أن تعرف أنك ممتن؟ وكيف يصبح الامتنان ممارسة لا شعوراً عابراً؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '772338fe-532f-4c14-affc-0f1dcc3325bc'::uuid) THEN '772338fe-532f-4c14-affc-0f1dcc3325bc'::uuid END, NULL, NULL, 20, 'تدريب الامتنان يرتبط بتحسن المزاج والرضا عند ممارسته بانتظام وبتفاصيل محددة.', 'American Psychological Association — Gratitude', 'https://www.apa.org/topics/gratitude'),
  ('e1000004-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000004', 9, 3, 'ما الذي تحتاجه اليوم؟', 'وقفة دقيقتين قبل النوم: شعور، احتياج، وخطوة صغيرة.', 'reflection', NULL, NULL, 'اكتب: شعور واحد أشعر به الآن، واحتياج واحد وراءه، وخطوة صغيرة تلبيته غداً.', 20, 'ربط المشاعر بالاحتياجات يحوّل التوتر إلى معلومات قابلة للعمل.', 'NIMH — Stress', 'https://www.nimh.nih.gov/health/publications/stress');

-- التواصل والقيادة: مهارات التأثير
UPDATE public.learning_paths SET
  title = 'التواصل والقيادة: مهارات التأثير',
  description = '5 أسابيع لتطوير حضورك: استماع يفتح الناس، إقناع بلا تلاعب، قرارات أوضح، وتعامل ناضج مع الشخصيات الصعبة.',
  duration_weeks = 5,
  difficulty = 'intermediate',
  cover_emoji = '🎙️',
  evidence_summary = 'مبني على مبادئ العادات السبع (ستيفن كوفي)، وعلم الإقناع (تشالديني)، والذكاء العاطفي في القيادة (جولمان)، وأبحاث التواصل في فرق العمل.'
WHERE id = 'b1000001-0000-4000-8000-000000000008';
DELETE FROM public.learning_path_steps WHERE path_id = 'b1000001-0000-4000-8000-000000000008';
INSERT INTO public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url) VALUES
  ('e1000008-0000-4000-8000-000000000001', 'b1000001-0000-4000-8000-000000000008', 1, 1, 'العادات السبع: من الاعتماد إلى الاستقلال', 'لماذا تبدأ القيادة بقيادة الذات؟ وكيف تنتقل من رد الفعل إلى الاختيار؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b5811652-ba58-4e7c-9a78-424f5f727145'::uuid) THEN 'b5811652-ba58-4e7c-9a78-424f5f727145'::uuid END, NULL, NULL, 20, 'النموذج يبدأ بالاستقلال الشخصي قبل القدرة على القيادة والتعاون مع الآخرين.', 'FranklinCovey — The 7 Habits', 'https://www.franklincovey.com/the-7-habits/'),
  ('e1000008-0000-4000-8000-000000000002', 'b1000001-0000-4000-8000-000000000008', 2, 1, 'الإقناع: التأثير بلا تلاعب', 'الفرق بين الإقناع والتلاعب، والمبادئ التي تجعل الناس يقولون «نعم» عن قناعة.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '5e149bfe-968d-4906-be49-3bda98898f0c'::uuid) THEN '5e149bfe-968d-4906-be49-3bda98898f0c'::uuid END, NULL, NULL, 20, 'الإقناع المستدام يقوم على المعاملة بالمثل والالتزام والسلطة والمصداقية، لا على الضغط.', 'Robert Cialdini — Principles of Persuasion', 'https://www.influenceatwork.com/principles-of-persuasion/'),
  ('e1000008-0000-4000-8000-000000000003', 'b1000001-0000-4000-8000-000000000008', 3, 1, 'قرار واحد لكل اجتماع', 'اجعل كل اجتماع ينتهي بقرار واضح ومسؤول محدد.', 'tip', NULL, NULL, 'ابدأ كل اجتماع بسؤال: ما القرار الذي نريد الخروج به؟ وأنهِه بمن يفعل ماذا ومتى. لا تغادر قبل كتابة الثلاثة.', 20, 'الاجتماعات الفعالة تُقاس بقراراتها لا بعدد الحاضرين أو طول النقاش.', 'Harvard Business Review — Running Meetings', 'https://hbr.org/topic/subject/meetings'),
  ('e1000008-0000-4000-8000-000000000004', 'b1000001-0000-4000-8000-000000000008', 4, 2, 'من مدير إلى قائد', 'ما الذي يتغير عندما تنتقل من إدارة المهام إلى قيادة الناس؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '19caac63-8419-4a8e-b123-ef84ac31061e'::uuid) THEN '19caac63-8419-4a8e-b123-ef84ac31061e'::uuid END, NULL, NULL, 20, 'القيادة تركز على الرؤية وتمكين الفريق، بينما تركز الإدارة على التنفيذ والرقابة.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership'),
  ('e1000008-0000-4000-8000-000000000005', 'b1000001-0000-4000-8000-000000000008', 5, 2, 'التفاوض: كيف تقنع؟', 'لماذا يفشل التفاوض عندما يتحول إلى معركة إرادات؟ وكيف تبحث عن مصلحة مشتركة؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a5229509-2680-4119-af1c-d15e7adc3019'::uuid) THEN 'a5229509-2680-4119-af1c-d15e7adc3019'::uuid END, NULL, NULL, 20, 'التفاوض الفعال يفصل الأشخاص عن المشكلة ويبحث عن خيارات تخدم الطرفين.', 'Harvard Program on Negotiation', 'https://www.pon.harvard.edu/'),
  ('e1000008-0000-4000-8000-000000000006', 'b1000001-0000-4000-8000-000000000008', 6, 2, 'قُد اجتماعاً أو مبادرة', 'اختر اجتماعاً واحداً هذا الأسبوع وطبّق عليه قاعدة القرار الواحد.', 'mission', NULL, CASE WHEN EXISTS (SELECT 1 FROM public.missions WHERE id = '68eee29b-1087-427a-a668-04c273aa23d4'::uuid) THEN '68eee29b-1087-427a-a668-04c273aa23d4'::uuid END, NULL, 40, 'الممارسة في سياق عمل حقيقي هي التي تحوّل المهارة من معرفة إلى سلوك.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership'),
  ('e1000008-0000-4000-8000-000000000007', 'b1000001-0000-4000-8000-000000000008', 7, 3, 'قوانين الكاريزما', 'الكاريزما ليست موهبة غامضة؛ إنها سلوكيات حضور يمكن تعلمها.', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '7e863bc5-0e18-4966-985e-6f7428c75f84'::uuid) THEN '7e863bc5-0e18-4966-985e-6f7428c75f84'::uuid END, NULL, NULL, 20, 'الحضور والاستماع والتعبير عن القيمة يبنيان انطباعاً أقوى من الكلام الكثير.', 'Harvard Business Review — What Makes a Leader?', 'https://hbr.org/2004/01/what-makes-a-leader'),
  ('e1000008-0000-4000-8000-000000000008', 'b1000001-0000-4000-8000-000000000008', 8, 3, 'التواصل مع الشخصيات الصعبة', 'كيف تتعامل مع من يقاطع أو يبالغ أو يهاجم دون أن تفقد موقفك؟', 'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e7ab7798-f824-478d-9e5c-37b144d57f45'::uuid) THEN 'e7ab7798-f824-478d-9e5c-37b144d57f45'::uuid END, NULL, NULL, 20, 'فهم أنماط الشخصيات يقلل الانفعال ويسمح باختيار استجابة تحافظ على الحدود والعلاقة.', 'Harvard Business Review — Difficult Conversations', 'https://hbr.org/topic/subject/difficult-conversations'),
  ('e1000008-0000-4000-8000-000000000009', 'b1000001-0000-4000-8000-000000000008', 9, 3, 'أثرك على الفريق', 'مراجعة أسبوعية قصيرة: من شعر أنه مرئي بسببي؟ وما السلوك الذي سأكرره؟', 'reflection', NULL, NULL, 'اكتب: موقفاً أثرت فيه إيجاباً، وموقفاً تمنيت لو تعاملت فيه بشكل مختلف، وسلوكاً واحداً ستكرره.', 20, 'الوعي بالأثر الشخصي هو أول خطوة في تطوير القيادة والثقة.', 'Harvard Business Review — Leadership', 'https://hbr.org/topic/subject/leadership');

-- Restore progress on the rebuilt paths by step_order.
INSERT INTO public.user_path_step_progress (user_id, step_id, completed_at)
SELECT b.user_id, ns.id, b.completed_at
FROM potkast_migration_internal.professional_path_progress_backup b
JOIN public.learning_path_steps ns
  ON ns.path_id = b.path_id AND ns.step_order = b.step_order
ON CONFLICT (user_id, step_id) DO NOTHING;

-- Evidence summaries for the 8 seeded professional paths.
UPDATE public.learning_paths SET evidence_summary = 'مبني على تجارب مؤسسي مشاريع حقيقية في السوق العربي، ومبادئ دراسة الجدوى والتحول من الخدمة إلى المنتج، وإدارة المخزون والتسعير.' WHERE id = 'b1000002-0000-4000-8000-000000000001';
UPDATE public.learning_paths SET evidence_summary = 'مبني على تحليلات تقنية موثقة لتطورات الذكاء الاصطناعي، مع ربطها بأثرها على العمل والخصوصية والقرار اليومي.' WHERE id = 'b1000002-0000-4000-8000-000000000002';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ التنويع وإدارة المخاطر وحماية المستثمر، مع أمثلة من السوق العربي.' WHERE id = 'b1000002-0000-4000-8000-000000000003';
UPDATE public.learning_paths SET evidence_summary = 'مبني على إرشادات NIMH للتوتر والقلق، ومبادئ المرونة النفسية والامتنان وتقدير الذات.' WHERE id = 'b1000002-0000-4000-8000-000000000004';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ التواصل غير العنيف، وأبحاث العلاقات الزوجية (Gottman)، ولغات الحب الخمس.' WHERE id = 'b1000002-0000-4000-8000-000000000005';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ القراءة العميقة والتفكير النقدي والتعلم المستمر.' WHERE id = 'b1000002-0000-4000-8000-000000000006';
UPDATE public.learning_paths SET evidence_summary = 'مرجعه القرآن والسنة في الرقائق والعبادات، مع مبادئ التأمل والمراجعة الذاتية.' WHERE id = 'b1000002-0000-4000-8000-000000000007';
UPDATE public.learning_paths SET evidence_summary = 'مبني على مبادئ اتخاذ القرار تحت عدم اليقين، والقيادة الاستراتيجية، والذكاء العاطفي.' WHERE id = 'b1000002-0000-4000-8000-000000000008';

DROP TABLE potkast_migration_internal.professional_path_progress_backup;

COMMIT;

-- ============================================================
-- FILE: 20261201020000_strong_personality_learning_path.sql
-- ============================================================

-- Create the category and its learning path without relying on unseeded episode UUIDs.
BEGIN;

-- 1) Create category if missing
insert into public.categories (id, name_ar, icon, color)
select gen_random_uuid(), 'الشخصية القوية', 'Sparkles', '#C2410C'
where not exists (
  select 1 from public.categories where name_ar = 'الشخصية القوية'
);

-- 2) Resolve category id
with cat as (
  select id from public.categories where name_ar = 'الشخصية القوية' limit 1
)
-- 3) Move selected podcasts into the category
update public.podcasts p
set category_id = cat.id
from cat
where p.id in (
  -- Core strong-personality shows
  '6e963e1b-c5ca-4ee8-8fe6-8e660735fa4e', -- سلسلة صوتية "الشخصية القوية" مع ياسر الحزيمي
  'b4a07d09-39a2-4e34-9c2a-e04215eb455f', -- دورة الشخصية القوية
  '706d66a3-c8d7-44cb-b65f-8d210d544b50', -- برادايم شفت
  '32ad9d4f-5882-4c42-b890-e3c68b6c7a95', -- خلك انت:رسالتي لكل شخص يحس انه مو كفاية
  '475bdd1d-c955-4398-ae2c-a6055f37d68e', -- Jur3a Podcast | بودكاست جرعة

  -- Expanded: strong relevance to confidence/self-esteem/assertiveness/boundaries
  '319998e9-7d7e-436a-b850-b5b1c53e09c5', -- من زكاها - تطوير الذات
  '0773749c-d302-4588-93f1-8e61b30c35ed', -- كلام وعي
  '430461d0-8db7-40d9-86ce-56511ae9aa07', -- بودكاست وعي| podcast@wahe4
  '98a32158-91ca-465d-8ff9-8feea1f5f270', -- مشورة

  -- Improvisation / quick wit / response skills (فن الرد وسرعة البديهة والارتجال)
  'edcf03e6-ba23-4d69-b125-c2907978b238', -- ارتجال بودكاست
  '05684a53-4ef3-4774-a466-08762e8c4af5'  -- أروقة (يتضمن حلقة "فن الرد")
);

-- 1) أعمدة الدليل والمصدر (موجودة غالباً، والإضافة آمنة) ----------------------
alter table public.learning_paths
  add column if not exists evidence_summary text;

alter table public.learning_path_steps
  add column if not exists evidence_text text,
  add column if not exists source_label text,
  add column if not exists source_url text;

-- 2) المسار -------------------------------------------------------------------
insert into public.learning_paths
  (id, title, description, category_id, duration_weeks, difficulty, cover_emoji, evidence_summary)
values
  (
    'd4000000-0000-4000-8000-000000000001',
    'الشخصية القوية: الرد والارتجال وفن الدفاع',
    'مسار عملي يبني شخصية واثقة من الداخل، ويعلّمك كيف تضع حدودك، تردّ بذكاء وهدوء، وتتصرّف بسرعة بديهة في المواقف الضاغطة — من الاستفزاز والإهانة إلى الحوار والارتجال. كل خطوة مرتبطة بحلقة حقيقية داخل صدى.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    8,
    'intermediate',
    '🛡️',
    'مسار مبني حصرياً على حلقات حقيقية من صدى: مشورة، برادايم شفت، من زكاها، أروقة، ملخص كتاب، حياتنا، أسمار، وارتجال بودكاست — مع إشارة للدورة الكاملة والسلسلة الصوتية للشخصية القوية. لا يحتوي على حلقات أو ادعاءات مُختلقة.'
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  duration_weeks = excluded.duration_weeks,
  difficulty = excluded.difficulty,
  cover_emoji = excluded.cover_emoji,
  evidence_summary = excluded.evidence_summary;

-- 3) مهام تطبيقية مرتبطة بالحلقات ---------------------------------------------
insert into public.missions
  (id, title, description, category_id, difficulty, xp_reward, duration_minutes, type, linked_episode_id, min_level)
values
  (
    'd5000000-0000-4000-8000-000000000101',
    'ثلاث نقاط قوة وموقف واحد',
    'اكتب ثلاث نقاط قوة حقيقية في شخصيتك، وموقفاً واحداً استخدمتها فيه. الهدف: تقدير ذات مبني على دليل، لا على مجاملة.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'easy', 50, 10, 'daily',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid) THEN '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid END, 1
  ),
  (
    'd5000000-0000-4000-8000-000000000102',
    'قول «لا» باحترام مرة واحدة',
    'اختر موقفاً واحداً هذا الأسبوع وقل فيه «لا» بهدوء ووضوح، دون تبرير زائد. سجّل ما حدث وكيف شعرت بعدها.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'medium', 80, 15, 'weekly',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid) THEN '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid END, 2
  ),
  (
    'd5000000-0000-4000-8000-000000000103',
    'أعد كتابة ردك على موقف استفزازي',
    'تذكّر موقفاً استُفززت فيه، واكتب الرد الأول الذي جاء في بالك، ثم أعد صياغته بردّ هادئ وحاسم. قارن بين النسختين.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'medium', 90, 20, 'weekly',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid) THEN 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid END, 2
  ),
  (
    'd5000000-0000-4000-8000-000000000104',
    'تمرين ارتجال 3 دقائق يومياً',
    'اختر موضوعاً عشوائياً وتحدّث عنه 3 دقائق دون تحضير، مرة يومياً لخمسة أيام. سجّل ما تحسّن في سرعة البديهة والحضور.',
    (select id from public.categories where name_ar = 'الشخصية القوية' limit 1),
    'hard', 120, 15, 'daily',
    CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid) THEN '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid END, 3
  )
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  difficulty = excluded.difficulty,
  xp_reward = excluded.xp_reward,
  duration_minutes = excluded.duration_minutes,
  type = excluded.type,
  linked_episode_id = excluded.linked_episode_id,
  min_level = excluded.min_level;

-- 4) خطوات المسار -------------------------------------------------------------
-- المرحلة 1: التأسيس — الثقة والذات والحدود الأولى
-- المرحلة 2: التطبيق — الرد والدفاع في المواقف الحقيقية
-- المرحلة 3: الإتقان — سرعة البديهة والارتجال والحضور
DO $$
DECLARE merged_step_count int;
BEGIN
  SELECT count(*) INTO merged_step_count
  FROM public.learning_path_steps
  WHERE id IN (
    'd4000000-0000-4000-8000-000000000401',
    'd4000000-0000-4000-8000-000000000402'
  );

  IF merged_step_count = 0 THEN
insert into public.learning_path_steps
  (id, path_id, step_order, stage, title, description, step_type, linked_episode_id, linked_mission_id, tip_text, xp_reward, evidence_text, source_label, source_url)
values
  -- ===================== المرحلة 1: التأسيس =====================
  ('d4000000-0000-4000-8000-000000000101', 'd4000000-0000-4000-8000-000000000001', 1, 1,
   'الشخصية القوية: صفة أم سلوك؟',
   'ابدأ من الفكرة المحورية: القوة ليست طبعاً ثابتاً، بل سلوك يمكن تعلّمه وتكراره.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid) THEN '96fd4549-7cd6-4db9-b3eb-efa7a15218f3'::uuid END, null,
   'اختر سلوكاً واحداً صغيراً تريد أن تكرره هذا الأسبوع، بدل انتظار أن «تصبح» شخصاً قوياً فجأة.',
   20,
   'حلقة أصلية من بودكاست مشورة مع ياسر الحزيمي تعالج الشخصية القوية كسلوك لا كصفة موروثة.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000102', 'd4000000-0000-4000-8000-000000000001', 2, 1,
   'معادلة الثقة بالنفس',
   'افهم المكونات العملية للثقة: الكفاءة، التقبل، والاستحقاق — وكيف تتحرك كل واحدة منها.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid) THEN 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid END, null,
   'لا تنتظر الثقة لتبدأ؛ ابدأ بخطوة صغيرة قابلة للتكرار، وستأتي الثقة كأثر جانبي.',
   20,
   'حلقة أصلية من برادايم شفت تشرح معادلة الثقة بالنفس بشكل تطبيقي.',
   'برادايم شفت',
   'https://potkast-iota.vercel.app/podcasts/706d66a3-c8d7-44cb-b65f-8d210d544b50'),

  ('d4000000-0000-4000-8000-000000000103', 'd4000000-0000-4000-8000-000000000001', 3, 1,
   'أوقف جلد الذات',
   'تعرّف على الفرق بين مراجعة النفس وجلدها، وكيف تستعيد صوتاً داخلياً عادلاً.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bba8732a-14cd-4098-948f-56e5c94a49c2'::uuid) THEN 'bba8732a-14cd-4098-948f-56e5c94a49c2'::uuid END, null,
   'اسأل نفسك: «هل أقول هذا الكلام لصديق؟» إن كانت الإجابة لا، فغيّر طريقة حديثك مع نفسك.',
   20,
   'حلقة أصلية من من زكاها عن جلد الذات ولوم النفس المفرط.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000104', 'd4000000-0000-4000-8000-000000000001', 4, 1,
   'ثلاث نقاط قوة وموقف واحد',
   'طبّق مهمة بناء تقدير الذات: ثلاث نقاط قوة حقيقية، وموقف واحد استخدمتها فيه.',
   'mission', null, 'd5000000-0000-4000-8000-000000000101',
   'اكتب النقاط الثلاث بصيغة سلوك، لا صفة: «أهدأ عند الغضب» أفضل من «شخص هادئ».',
   30, null, null, null),

  ('d4000000-0000-4000-8000-000000000105', 'd4000000-0000-4000-8000-000000000001', 5, 1,
   'قول «لا» وتوكيد الذات',
   'التوكيد ليس عدوانية؛ إنه التعبير عن الحق والحدّ بوضوح، دون تجاوز حق الآخر.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid) THEN '4454cb98-3fda-40c6-b0cf-b7d2c1165cf6'::uuid END, null,
   'استخدم صيغة قصيرة: «أفهم طلبك، لكن لا أستطيع هذه المرة». لا تحتاج إلى محاضرة تبرير.',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن توكيد الذات وصعوبة قول «لا».',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000106', 'd4000000-0000-4000-8000-000000000001', 6, 1,
   'المطالبة بالحقوق والحدود',
   'لماذا نخاف المطالبة بحقنا؟ وكيف نضع حداً واضحاً بهدوء وثقة؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b0f83889-7766-4434-bc92-e374efb98762'::uuid) THEN 'b0f83889-7766-4434-bc92-e374efb98762'::uuid END, null,
   'الحدّ الجيد يصف سلوكاً لا شخصاً: «لا أتقبل رفع الصوت» أوضح من «أنت شخص سيئ».',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن الحدود والحقوق والخوف من المطالبة.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  -- ===================== المرحلة 2: التطبيق =====================
  ('d4000000-0000-4000-8000-000000000201', 'd4000000-0000-4000-8000-000000000001', 7, 2,
   'وداعاً لإرضاء الجميع',
   'تعرّف على تكلفة إرضاء الجميع، وكيف تخرج من شخصية الضعف إلى شخصية تختار.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '2550b973-78b2-4700-b5b1-703d9c95510e'::uuid) THEN '2550b973-78b2-4700-b5b1-703d9c95510e'::uuid END, null,
   'قبل أن توافق على طلب، اسأل: «هل أستطيع؟ هل أريد؟ ما الذي سأخسره؟»',
   20,
   'حلقة أصلية من مشورة مع ياسر الحزيمي عن التوقف عن إرضاء الجميع.',
   'مشورة — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'),

  ('d4000000-0000-4000-8000-000000000202', 'd4000000-0000-4000-8000-000000000001', 8, 2,
   'قول «لا» باحترام مرة واحدة',
   'حوّل الفهم إلى فعل: موقف واحد هذا الأسبوع تقول فيه «لا» بهدوء ووضوح.',
   'mission', null, 'd5000000-0000-4000-8000-000000000102',
   'سجّل الموقف، وجملتك، وردّ الطرف الآخر، وشعورك بعد 24 ساعة.',
   40, null, null, null),

  ('d4000000-0000-4000-8000-000000000203', 'd4000000-0000-4000-8000-000000000001', 9, 2,
   'فن الرد على المستفز',
   'كيف تسيطر على الحوار ولا تُسحب إلى معركة كلامية؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid) THEN 'a47190a4-b04e-43d4-986b-5756b2647cb5'::uuid END, null,
   'لا ترد على الاستفزاز بنفس مستوى الانفعال؛ اخفض سرعتك وصوتك، وزد وضوحك.',
   20,
   'حلقة أصلية من بودكاست أروقة عن فن الرد والتعامل مع الشخص المستفز.',
   'أروقة',
   'https://potkast-iota.vercel.app/podcasts/05684a53-4ef3-4774-a466-08762e8c4af5'),

  ('d4000000-0000-4000-8000-000000000204', 'd4000000-0000-4000-8000-000000000001', 10, 2,
   'هندسة الردود: فن الرد القاتل',
   'افهم بنية الردّ الفعّال: متى تتجاهل، ومتى تواجه، ومتى تُنهي الحوار.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b99c217f-9ee3-4bae-8b37-d6b8495f38ef'::uuid) THEN 'b99c217f-9ee3-4bae-8b37-d6b8495f38ef'::uuid END, null,
   'الرد القوي ليس أطول رد؛ أحياناً أقوى رد هو جملة قصيرة تضع الحد وتغلق الموضوع.',
   20,
   'ملخص كتاب فن الرد القاتل: هندسة الردود للتعامل مع الاستفزازات.',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000205', 'd4000000-0000-4000-8000-000000000001', 11, 2,
   'فن الرد الدبلوماسي',
   'تعلّم كيف تدافع عن موقفك دون أن تحرق الجسر أو تخسر علاقة ضرورية.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'e5aaf4ac-fcdc-452c-b14a-7e4ee4b83647'::uuid) THEN 'e5aaf4ac-fcdc-452c-b14a-7e4ee4b83647'::uuid END, null,
   'استخدم قاعدة: «أفهم وجهة نظرك… لكن موقفي هو…» — اعتراف + حد + بديل.',
   20,
   'ملخص كتاب فن الرد الدبلوماسي: دليل استراتيجي للمعارك اللفظية.',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000206', 'd4000000-0000-4000-8000-000000000001', 12, 2,
   'الرد على الإهانة والمواقف المحرجة',
   'ماذا تفعل عندما يضعك أحدهم في موقف محرج أمام الآخرين؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '6b9df476-eb6c-43fe-8268-8d7635b4d324'::uuid) THEN '6b9df476-eb6c-43fe-8268-8d7635b4d324'::uuid END, null,
   'لا تشرح ولا تعتذر تلقائياً؛ اسأل سؤالاً هادئاً يعيد الكرة للطرف الآخر.',
   20,
   'حلقة أصلية من من زكاها عن فن الرد على الإهانة والمواقف المحرجة.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000207', 'd4000000-0000-4000-8000-000000000001', 13, 2,
   'درعك النفسي: طيب لا ضعيف',
   'كيف تحافظ على طيبتك دون أن تتحوّل إلى شخص يُستغَل؟',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'bafee10e-0b92-4a9c-8133-6f795f5c13fd'::uuid) THEN 'bafee10e-0b92-4a9c-8133-6f795f5c13fd'::uuid END, null,
   'الطيبة بلا حدّ ليست فضيلة؛ الحدّ هو ما يحمي الطيبة من أن تُستهلك.',
   20,
   'ملخص كتاب درعك النفسي: كيف تكون طيباً لا ضعيفاً؟',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000208', 'd4000000-0000-4000-8000-000000000001', 14, 2,
   'التعامل مع الشخصية الاستفزازية',
   'افهم دوافع الشخصية الاستفزازية، وكيف تخرج من فخّ الانفعال.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'a1c392a9-c451-466e-b96e-c04636302583'::uuid) THEN 'a1c392a9-c451-466e-b96e-c04636302583'::uuid END, null,
   'لا تحاول «الفوز» على المستفز؛ اهدف إلى إنهاء الموقف بأقل خسارة.',
   20,
   'حلقة أصلية من حياتنا عن التعامل مع الشخصية الاستفزازية.',
   'حياتنا — سكاي نيوز عربية',
   'https://potkast-iota.vercel.app/podcasts/450f8bec-97cf-4f5b-bb8f-095cb3015922'),

  -- ===================== المرحلة 3: الإتقان =====================
  ('d4000000-0000-4000-8000-000000000301', 'd4000000-0000-4000-8000-000000000001', 15, 3,
   'قوة الصمت الاستراتيجي: 3 ثوانٍ قبل الرد',
   'لماذا يتوقف الأذكياء قبل الرد؟ تعلّم كيف تشتري لنفسك لحظة تفكير.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'b33bc963-2642-4b28-a300-95367b8cd2ec'::uuid) THEN 'b33bc963-2642-4b28-a300-95367b8cd2ec'::uuid END, null,
   'عدّ ثلاثاً قبل الرد. الهدف ليس الصمت الدائم، بل منع الرد الانفعالي.',
   20,
   'ملخص كتاب قوة الصمت الاستراتيجي: لماذا يتوقف الأذكياء 3 ثوانٍ قبل الرد؟',
   'مُلخص كتاب',
   'https://potkast-iota.vercel.app/podcasts/b6f55237-cc42-452f-a211-288d202553ae'),

  ('d4000000-0000-4000-8000-000000000302', 'd4000000-0000-4000-8000-000000000001', 16, 3,
   'أعد كتابة ردك على موقف استفزازي',
   'تمرين كتابي يحوّل الردّ الانفعالي إلى ردّ هادئ وحاسم.',
   'mission', null, 'd5000000-0000-4000-8000-000000000103',
   'اكتب الرد الأول، ثم احذف كل جملة هدفها الانتصار لا الحل.',
   40, null, null, null),

  ('d4000000-0000-4000-8000-000000000303', 'd4000000-0000-4000-8000-000000000001', 17, 3,
   'سرعة البديهة: فطرية أم مكتسبة؟',
   'افهم ما الذي يُدرَّب فعلاً في سرعة البديهة، وما الذي لا يُدرَّب.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = 'ef53b1c7-a4d5-45ce-be12-8ec27f91ab05'::uuid) THEN 'ef53b1c7-a4d5-45ce-be12-8ec27f91ab05'::uuid END, null,
   'ابدأ بتمارين قصيرة يومياً: موضوع عشوائي، 60 ثانية كلام، ثم مراجعة.',
   20,
   'حلقة أصلية من حياتنا عن سرعة البديهة: فطرية أم مكتسبة؟',
   'حياتنا — سكاي نيوز عربية',
   'https://potkast-iota.vercel.app/podcasts/450f8bec-97cf-4f5b-bb8f-095cb3015922'),

  ('d4000000-0000-4000-8000-000000000304', 'd4000000-0000-4000-8000-000000000001', 18, 3,
   'سرعة البديهة وارتجال الشعراء',
   'حلقة تكشف كيف يبني الشعراء سرعة الاستجابة والارتجال في المواقف الحيّة.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '56657192-9fa1-4733-acb8-235ff6caa94c'::uuid) THEN '56657192-9fa1-4733-acb8-235ff6caa94c'::uuid END, null,
   'لاحظ بنية الرد الارتجالي: فكرة مركزية + صورة + خاتمة قصيرة. تدرّب على الثلاثة.',
   20,
   'حلقة أصلية من أسمار عن سرعة البديهة وارتجال الشعراء.',
   'أسمار — مايكس',
   'https://potkast-iota.vercel.app/podcasts/12547e3c-e5b5-4835-abc6-c784afabebc2'),

  ('d4000000-0000-4000-8000-000000000305', 'd4000000-0000-4000-8000-000000000001', 19, 3,
   'ارتجال بودكاست: تدريب على الحضور',
   'استمع إلى حوار ارتجالي حقيقي، وراقب كيف يُبنى الكلام دون نصّ مسبق.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid) THEN '54725853-0d8b-48fa-b459-f3fe1d78b5ba'::uuid END, null,
   'سجّل لنفسك دقيقة ارتجال واحدة يومياً، وأعد الاستماع مرة واحدة فقط لرصد الحشو.',
   20,
   'حلقة أصلية من ارتجال بودكاست، حوار عفوي قائم على الارتجال.',
   'ارتجال بودكاست',
   'https://potkast-iota.vercel.app/podcasts/edcf03e6-ba23-4d69-b125-c2907978b238'),

  ('d4000000-0000-4000-8000-000000000306', 'd4000000-0000-4000-8000-000000000001', 20, 3,
   'طاقة الحضور: ما تطرحه لا ما تضيفه',
   'الحضور ليس تمثيلاً؛ إنه ما تطرحه من ثقل وهدوء ووضوح.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '39986f8d-d5d6-4efd-b2d0-0567d7533826'::uuid) THEN '39986f8d-d5d6-4efd-b2d0-0567d7533826'::uuid END, null,
   'قلّل ما تضيفه من حركات وكلام زائد؛ اترك مساحة للفكرة تصل.',
   20,
   'حلقة أصلية من برادايم شفت عن طاقة الحضور والكاريزما.',
   'برادايم شفت',
   'https://potkast-iota.vercel.app/podcasts/706d66a3-c8d7-44cb-b65f-8d210d544b50'),

  ('d4000000-0000-4000-8000-000000000307', 'd4000000-0000-4000-8000-000000000001', 21, 3,
   'أسرار الكاريزما والشخصية الجذابة',
   'اجمع الخيوط: الثقة، الحضور، الارتجال، والحدود — في شخصية واحدة متّسقة.',
   'podcast', CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id = '9828d1ed-2e81-4b51-bbda-39e067a4bb9e'::uuid) THEN '9828d1ed-2e81-4b51-bbda-39e067a4bb9e'::uuid END, null,
   'الكاريزما ليست إعجاب الجميع؛ إنها وضوح الشخص مع نفسه ومع الآخرين.',
   20,
   'حلقة أصلية من من زكاها عن أسرار الكاريزما والشخصية الجذابة.',
   'من زكاها — أسامة جاد',
   'https://potkast-iota.vercel.app/podcasts/319998e9-7d7e-436a-b850-b5b1c53e09c5'),

  ('d4000000-0000-4000-8000-000000000308', 'd4000000-0000-4000-8000-000000000001', 22, 3,
   'تمرين ارتجال 3 دقائق يومياً',
   'حوّل المعرفة إلى مهارة: خمسة أيام من الارتجال القصير مع تسجيل التقدّم.',
   'mission', null, 'd5000000-0000-4000-8000-000000000104',
   'لا تصحّح أثناء الكلام؛ سجّل، ثم راجع مرة واحدة في نهاية اليوم.',
   50, null, null, null),

  ('d4000000-0000-4000-8000-000000000309', 'd4000000-0000-4000-8000-000000000001', 23, 3,
   'خطة 7 أيام: شخصية أقوى ورد أهدأ',
   'اختر ثلاث عادات من المسار وطبّقها سبعة أيام: حدّ صغير، وقفة قبل الرد، وتمرين ارتجال.',
   'reflection', null, null,
   'اكتب في نهاية الأسبوع: ما الذي تغيّر في ردودك؟ وما الموقف الذي تريد إعادة التدرب عليه؟',
   30,
   'خطوة تأملية تجمع مهارات المسار في روتين أسبوعي قابل للقياس.',
   'صدى — مسار الشخصية القوية',
   null),

  ('d4000000-0000-4000-8000-000000000310', 'd4000000-0000-4000-8000-000000000001', 24, 3,
   'للمزيد: دورة الشخصية القوية الكاملة',
   'لو حابب تغوص أعمق، دورة الشخصية القوية مع ياسر الحزيمي (٤ أجزاء) والسلسلة الصوتية (٦ أجزاء) متاحة كاملة داخل صدى تحت قسم الشخصية القوية.',
   'tip', null, null,
   'ابدأ بالدورة التدريبية (٤ أجزاء)، وبعدها السلسلة الصوتية للمراجعة والترسيخ.',
   10,
   'الدورة التدريبية والسلسلة الصوتية موجودتان داخل صدى كحلقات حقيقية مصنّفة تحت «الشخصية القوية»، وتم التحقق من معرّفاتها قبل الإضافة.',
   'دورة الشخصية القوية — ياسر الحزيمي',
   'https://potkast-iota.vercel.app/podcasts/b4a07d09-39a2-4e34-9c2a-e04215eb455f')
on conflict (id) do update set
  path_id = excluded.path_id,
  step_order = excluded.step_order,
  stage = excluded.stage,
  title = excluded.title,
  description = excluded.description,
  step_type = excluded.step_type,
  linked_episode_id = excluded.linked_episode_id,
  linked_mission_id = excluded.linked_mission_id,
  tip_text = excluded.tip_text,
  xp_reward = excluded.xp_reward,
  evidence_text = excluded.evidence_text,
  source_label = excluded.source_label,
  source_url = excluded.source_url;
  ELSIF merged_step_count <> 2 THEN
    RAISE EXCEPTION 'The confidence-path merge is partially applied; expected both merged steps 401 and 402, found %.', merged_step_count;
  END IF;
END $$;

COMMIT;

-- ============================================================
-- FILE: 20261201030000_merge_confidence_path_safely.sql
-- ============================================================

-- Merge the confidence path safely and preserve user favorites/progress.
-- ============================================================================
--  دمج مسار «بناء الثقة بالنفس» داخل «الشخصية القوية»
--  + تنظيف بودكاست «إدمان إيجابي» بعد استيراد كل حلقاته الرسمية (48 حلقة)
--
--  ما يفعله هذا الملف:
--  1) يحذف نسختي مسار «بناء الثقة بالنفس» المكررتين. محتواهما الأصلي كان
--     مربوطاً بحلقات لا علاقة لها بالثقة (بودكاست «الفجر»)، فلم يكن صالحاً
--     للدمج كما هو.
--  2) يضيف للـمسار القوي الخطوتين الحقيقيتين الناقصتين من فكرة المسار القديم:
--     مهمة الخروج من منطقة الراحة، وحلقة تلقّي النقد من مشورة.
--  3) يحذف نسختي بودكاست «إدمان إيجابي» الفارغتين (0 حلقة) ويُبقي النسخة
--     الكاملة ذات الـ48 حلقة.
--
--  آمن لإعادة التشغيل: إعادة الترتيب تتم مرة واحدة فقط عبر وجود الخطوة 309.
-- ============================================================================

begin;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي'))) THEN
    RAISE EXCEPTION 'Cannot merge Positive Addiction duplicates before the canonical podcast exists.';
  END IF;
END $$;

INSERT INTO public.favorites (user_id, podcast_id, created_at)
SELECT f.user_id, target.id, f.created_at
FROM public.favorites f
CROSS JOIN LATERAL (SELECT p.id FROM public.podcasts p JOIN public.hosts h ON h.id=p.host_id WHERE h.slug='positive-addiction' AND lower(btrim(p.title))=lower(btrim('إدمان إيجابي')) ORDER BY (p.id='7fcfc3e2-9c0d-45b8-89b4-e0a200c361db'::uuid) DESC,p.created_at,p.id LIMIT 1) target
WHERE f.podcast_id IN ('4ab0bbab-55a7-46af-818f-6182131e22a6','8dff4bb9-6e0c-4eb8-8d85-5da2367d79c1')
ON CONFLICT (user_id, podcast_id) DO NOTHING;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.user_path_enrollments WHERE path_id IN ('02b44b3e-2754-4be5-8f33-c8a892b6e496','8f9136aa-f258-47c9-8b6d-78b3972959d7'))
     OR EXISTS (SELECT 1 FROM public.user_path_step_progress p JOIN public.learning_path_steps s ON s.id=p.step_id WHERE s.path_id IN ('02b44b3e-2754-4be5-8f33-c8a892b6e496','8f9136aa-f258-47c9-8b6d-78b3972959d7')) THEN
    RAISE EXCEPTION 'Refusing to delete confidence paths that contain user enrollments or progress.';
  END IF;
END $$;


-- ---------------------------------------------------------------------------
-- 1) إدمان إيجابي: حذف البودكاستات الفارغة المكررة
-- ---------------------------------------------------------------------------
delete from public.podcasts p
where p.host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1)
  and p.id in (
    '4ab0bbab-55a7-46af-818f-6182131e22a6',
    '8dff4bb9-6e0c-4eb8-8d85-5da2367d79c1'
  )
  and not exists (
    select 1 from public.episodes e where e.podcast_id = p.id
  );

update public.podcasts p
set episodes_count = (
  select count(*) from public.episodes e where e.podcast_id = p.id
)
where p.host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1);

-- ---------------------------------------------------------------------------
-- 2) مهمة الخروج من منطقة الراحة (من المسار القديم، بصياغة تطبيقية)
-- ---------------------------------------------------------------------------
insert into public.missions (
  id, title, description, category_id, difficulty, xp_reward,
  duration_minutes, type, linked_episode_id, min_level
)
values (
  'd5000000-0000-4000-8000-000000000105',
  'اخرج من منطقة راحتك مرة واحدة',
  'اختر فعلاً واحداً تتجنّبه بسبب الخوف أو الإحراج — كلام أمام مجموعة، رفض طلب، أو بدء محادثة — ونفّذه هذا الأسبوع. الهدف: دليل حقيقي على أن الخوف لا يقرّر نيابةً عنك.',
  (SELECT id FROM public.categories WHERE name_ar = 'الشخصية القوية' LIMIT 1),
  'medium', 40, 20, 'daily',
  CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id='d5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid) THEN 'd5b042b3-1ba2-491a-89cc-f10b053316f7'::uuid END, 1
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  category_id = excluded.category_id,
  difficulty = excluded.difficulty,
  xp_reward = excluded.xp_reward,
  duration_minutes = excluded.duration_minutes,
  type = excluded.type,
  linked_episode_id = excluded.linked_episode_id,
  min_level = excluded.min_level;

-- ---------------------------------------------------------------------------
-- 3) إعادة ترتيب خطوات المسار القوي وإدراج الخطوتين الجديدتين
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from public.learning_path_steps
    where id = 'd4000000-0000-4000-8000-000000000401'
  ) then
    -- إزاحة مؤقتة لتجنّب تعارض المفتاح الفريد (path_id, step_order)
    update public.learning_path_steps
    set step_order = step_order + 1000
    where path_id = 'd4000000-0000-4000-8000-000000000001';

    with mapping(old_order, new_order) as (
      values
        (1, 1), (2, 2), (3, 3), (4, 4), (5, 5), (6, 6),
        (7, 8), (8, 9), (9, 10), (10, 11), (11, 12),
        (12, 13), (13, 14), (14, 15),
        (15, 17), (16, 18), (17, 19), (18, 20), (19, 21),
        (20, 22), (21, 23), (22, 24), (23, 25), (24, 26)
    )
    update public.learning_path_steps s
    set step_order = m.new_order
    from mapping m
    where s.path_id = 'd4000000-0000-4000-8000-000000000001'
      and s.step_order = m.old_order + 1000;

    insert into public.learning_path_steps (
      id, path_id, step_order, stage, title, description, step_type,
      linked_episode_id, linked_mission_id, tip_text, xp_reward,
      evidence_text, source_label, source_url
    )
    values
      (
        'd4000000-0000-4000-8000-000000000401',
        'd4000000-0000-4000-8000-000000000001',
        7, 1,
        'اخرج من منطقة راحتك مرة واحدة',
        'حوّل الكلام عن الثقة إلى فعل: مهمة واحدة تخرج بها عن منطقة راحتك هذا الأسبوع.',
        'mission',
        null,
        'd5000000-0000-4000-8000-000000000105',
        'اختر شيئاً صغيراً بما يكفي لتفعله، وكبيراً بما يكفي ليربكك قليلاً.',
        40, null, null, null
      ),
      (
        'd4000000-0000-4000-8000-000000000402',
        'd4000000-0000-4000-8000-000000000001',
        16, 2,
        'تلقّي النقد دون أن تنكسر',
        'افرق بين النقد الذي يصلحك والنقد الذي يهدمك، وتدرّب على الردّ عليه بهدوء ووضوح.',
        'podcast',
        CASE WHEN EXISTS (SELECT 1 FROM public.episodes WHERE id='a9b03173-b473-4291-8005-48f73265f63c'::uuid) THEN 'a9b03173-b473-4291-8005-48f73265f63c'::uuid END,
        null,
        'قبل أن تردّ على النقد، اسأل: «هل فيه جزء صحيح؟» خذ الجزء الصحيح فقط، واترك الباقي.',
        20,
        'حلقة أصلية من مشورة مع ياسر الحزيمي عن تقبّل الانتقاد بين المدح والذم.',
        'مشورة — ياسر الحزيمي',
        'https://potkast-iota.vercel.app/podcasts/98a32158-91ca-465d-8ff9-8feea1f5f270'
      );
  end if;
end $$;

-- ---------------------------------------------------------------------------
-- 4) حذف مساري «بناء الثقة بالنفس» المكررين (تُحذف خطواتهما تلقائياً)
-- ---------------------------------------------------------------------------
delete from public.learning_paths
where id in (
  '02b44b3e-2754-4be5-8f33-c8a892b6e496',
  '8f9136aa-f258-47c9-8b6d-78b3972959d7'
)
and title = 'بناء الثقة بالنفس';

commit;

-- ---------------------------------------------------------------------------
-- التحقق
-- ---------------------------------------------------------------------------
select
  count(*) as steps,
  count(*) filter (where stage = 1) as stage_1,
  count(*) filter (where stage = 2) as stage_2,
  count(*) filter (where stage = 3) as stage_3,
  sum(xp_reward) as total_xp
from public.learning_path_steps
where path_id = 'd4000000-0000-4000-8000-000000000001';

select step_order, stage, step_type, title
from public.learning_path_steps
where path_id = 'd4000000-0000-4000-8000-000000000001'
order by step_order;

select count(*) as confidence_paths_left
from public.learning_paths
where title = 'بناء الثقة بالنفس';

select id, title, episodes_count
from public.podcasts
where host_id = (SELECT id FROM public.hosts WHERE slug = 'positive-addiction' LIMIT 1)
order by episodes_count desc;

-- ============================================================
-- FILE: 20261201040000_learning_paths_evidence_patch.sql
-- ============================================================

-- Apply the evidence citations for seeded and supplemental learning paths.
BEGIN;
UPDATE public.learning_path_steps SET evidence_text='تقدير الذات يُبنى عبر أفعال قابلة للتحقق ومواقف ملموسة، لا عبر تأكيدات عامة.', source_label='American Psychological Association — Self-Esteem', source_url='https://www.apa.org/topics/self-esteem' WHERE id='d4000000-0000-4000-8000-000000000104';
UPDATE public.learning_path_steps SET evidence_text='الخروج التدريجي من منطقة الراحة يزيد الكفاءة الذاتية ويقلل التجنب.', source_label='American Psychological Association — Resilience', source_url='https://www.apa.org/topics/resilience' WHERE id='d4000000-0000-4000-8000-000000000401';
UPDATE public.learning_path_steps SET evidence_text='التوكيد الذاتي والحدود الواضحة تقلل الاستياء وتحسن جودة العلاقات.', source_label='Mind — Assertiveness', source_url='https://www.mind.org.uk/information-support/types-of-mental-health-problems/assertiveness/' WHERE id='d4000000-0000-4000-8000-000000000202';
UPDATE public.learning_path_steps SET evidence_text='إعادة الصياغة المكتوبة تساعد على الفصل بين الانفعال والرد المقصود.', source_label='American Psychological Association — Anger', source_url='https://www.apa.org/topics/anger/control' WHERE id='d4000000-0000-4000-8000-000000000302';
UPDATE public.learning_path_steps SET evidence_text='الممارسة المتكررة قصيرة المدة تبني الطلاقة والارتجال أفضل من التدريب المتقطع الطويل.', source_label='Harvard Business Review — Communication', source_url='https://hbr.org/topic/subject/communication' WHERE id='d4000000-0000-4000-8000-000000000308';
UPDATE public.learning_path_steps SET evidence_text='مراجعة السلوك بعد التطبيق تحول التجربة إلى عادة قابلة للتكرار.', source_label='James Clear — Atomic Habits', source_url='https://jamesclear.com/atomic-habits' WHERE id='d4000000-0000-4000-8000-000000000309';
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على تجارب مشاريع واقعية ومبادئ اختبار السوق وإدارة المخزون والتسعير.'), source_label=COALESCE(source_label, 'Harvard Business Review — Entrepreneurship'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/entrepreneurship') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'صياغة مشكلة العميل بوضوح هي أول اختبار لجدوى المنتج قبل الاستثمار.'), source_label=COALESCE(source_label, 'Harvard Business Review — Innovation'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/innovation') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'العرض القصير القابل للاختبار يقلل مخاطر بناء منتج لا يريده السوق.'), source_label=COALESCE(source_label, 'Y Combinator — Startup Library'), source_url=COALESCE(source_url, 'https://www.ycombinator.com/library') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'المراجعة الدورية تكشف انحراف المنتج أو السعر قبل أن يتحول إلى خسارة.'), source_label=COALESCE(source_label, 'Harvard Business Review — Strategy'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/strategy') WHERE path_id='b1000002-0000-4000-8000-000000000001' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على تطورات موثقة في الذكاء الاصطناعي وتأثيرها على العمل والخصوصية.'), source_label=COALESCE(source_label, 'OECD — Artificial Intelligence'), source_url=COALESCE(source_url, 'https://www.oecd.org/en/topics/artificial-intelligence.html') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'فهم المصطلحات التقنية يمكّن المستخدم من تقييم الأداة لا مجرد استهلاكها.'), source_label=COALESCE(source_label, 'NIST — AI Risk Management Framework'), source_url=COALESCE(source_url, 'https://www.nist.gov/itl/ai-risk-management-framework') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التجربة العملية الصغيرة تعطي قراراً أدق من الآراء العامة حول الأدوات.'), source_label=COALESCE(source_label, 'OECD — Artificial Intelligence'), source_url=COALESCE(source_url, 'https://www.oecd.org/en/topics/artificial-intelligence.html') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة أثر التقنية على المهارة المهنية ضرورية لاتخاذ قرار تعلم واعٍ.'), source_label=COALESCE(source_label, 'World Economic Forum — Future of Jobs'), source_url=COALESCE(source_url, 'https://www.weforum.org/publications/series/future-of-jobs/') WHERE path_id='b1000002-0000-4000-8000-000000000002' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ التنويع وإدارة المخاطر وحماية المستثمر من القرارات الاندفاعية.'), source_label=COALESCE(source_label, 'Investor.gov — Introduction to Investing'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التمييز بين سعر الأصل وقيمته الأساسية يقلل قرارات المضاربة العاطفية.'), source_label=COALESCE(source_label, 'Investor.gov — Introduction to Investing'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الميزانية البسيطة ذات الصناديق الواضحة تحسن التحكم في التدفق النقدي.'), source_label=COALESCE(source_label, 'CFPB — Budgeting'), source_url=COALESCE(source_url, 'https://www.consumerfinance.gov/consumer-tools/budgeting/') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'تحديد حد المخاطرة مسبقاً يحمي القرار المالي وقت التقلب.'), source_label=COALESCE(source_label, 'Investor.gov — Risk'), source_url=COALESCE(source_url, 'https://www.investor.gov/introduction-investing/investing-basics/what-risk') WHERE path_id='b1000002-0000-4000-8000-000000000003' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على إرشادات الصحة النفسية المرونة والتوتر ونمط الحياة الصحي.'), source_label=COALESCE(source_label, 'NIMH — Caring for Your Mental Health'), source_url=COALESCE(source_url, 'https://www.nimh.nih.gov/health/topics/caring-for-your-mental-health') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التنفس البطيء قبل الرد يقلل حدة الاستجابة الانفعالية ويمنح مساحة للتفكير.'), source_label=COALESCE(source_label, 'NHS — Breathing exercises for stress'), source_url=COALESCE(source_url, 'https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الحركة اليومية القصيرة تحسن المزاج والطاقة وتدعم الصحة النفسية.'), source_label=COALESCE(source_label, 'WHO — Physical Activity'), source_url=COALESCE(source_url, 'https://www.who.int/news-room/fact-sheets/detail/physical-activity') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'تسمية مصادر الاستنزاف خطوة أولى لتغييرها بوعي.'), source_label=COALESCE(source_label, 'NIMH — Stress'), source_url=COALESCE(source_url, 'https://www.nimh.nih.gov/health/publications/stress') WHERE path_id='b1000002-0000-4000-8000-000000000004' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ التواصل الفعال والاستماع والعلاقات الأسرية الصحية.'), source_label=COALESCE(source_label, 'APA — Healthy Relationships'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/relationships') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الاستماع النشط يقلل سوء الفهم ويزيد الشعور بأن الطرف الآخر مُقدَّر.'), source_label=COALESCE(source_label, 'APA — Healthy Relationships'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/relationships') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الوقت المتصل بلا مشتتات يقوي جودة التواصل الأسري.'), source_label=COALESCE(source_label, 'APA — Families'), source_url=COALESCE(source_url, 'https://www.apa.org/topics/families') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة عادة واحدة متكررة أكثر فاعلية من محاولة تغيير كل شيء دفعة واحدة.'), source_label=COALESCE(source_label, 'James Clear — Atomic Habits'), source_url=COALESCE(source_url, 'https://jamesclear.com/atomic-habits') WHERE path_id='b1000002-0000-4000-8000-000000000005' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ القراءة الواعية والتفكير النقدي وفحص المعلومة.'), source_label=COALESCE(source_label, 'UNESCO — Media and Information Literacy'), source_url=COALESCE(source_url, 'https://www.unesco.org/en/media-information-literacy') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'القراءة بسؤال مسبق تزيد الفهم وتقلل التصفح السلبي.'), source_label=COALESCE(source_label, 'Harvard Library — Reading Strategies'), source_url=COALESCE(source_url, 'https://guides.library.harvard.edu/sixreadinghabits') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'التلخيص القصير اختبار عملي للفهم وليس مجرد حفظ.'), source_label=COALESCE(source_label, 'Harvard Library — Reading Strategies'), source_url=COALESCE(source_url, 'https://guides.library.harvard.edu/sixreadinghabits') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة ما صدّقته سابقاً تنمي التفكير النقدي والمرونة الذهنية.'), source_label=COALESCE(source_label, 'UNESCO — Media and Information Literacy'), source_url=COALESCE(source_url, 'https://www.unesco.org/en/media-information-literacy') WHERE path_id='b1000002-0000-4000-8000-000000000006' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مرجعه القرآن والسنة ومبادئ المداومة والمراجعة الذاتية.'), source_label=COALESCE(source_label, 'Quran.com — Tadabbur'), source_url=COALESCE(source_url, 'https://quran.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الانتظام الصغير في العبادة والتأمل أدوم أثرًا من الاندفاع المتقطع.'), source_label=COALESCE(source_label, 'Sunnah.com'), source_url=COALESCE(source_url, 'https://sunnah.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'الورد اليومي الصغير يبني عادة روحية مستدامة قابلة للزيادة.'), source_label=COALESCE(source_label, 'Sunnah.com'), source_url=COALESCE(source_url, 'https://sunnah.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'المحاسبة الهادئة تحوّل النية إلى تغيير عملي.'), source_label=COALESCE(source_label, 'Quran.com'), source_url=COALESCE(source_url, 'https://quran.com/') WHERE path_id='b1000002-0000-4000-8000-000000000007' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مبني على مبادئ اتخاذ القرار والقيادة الاستراتيجية وإدارة عدم اليقين.'), source_label=COALESCE(source_label, 'Harvard Business Review — Decision Making'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/decision-making') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='podcast' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'كتابة القرار ومعاييره تقلل التحيز وتوضح المفاضلة.'), source_label=COALESCE(source_label, 'Harvard Business Review — Decision Making'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/decision-making') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='tip' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'القرار المبني على بيانات قابلة للفحص يقلل أثر الانطباع الأول.'), source_label=COALESCE(source_label, 'Harvard Business Review — Analytics'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/analytics') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='mission' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
UPDATE public.learning_path_steps SET evidence_text=COALESCE(evidence_text, 'مراجعة القرارات السابقة تطور الحكم القيادي وتكشف أنماط الخطأ.'), source_label=COALESCE(source_label, 'Harvard Business Review — Leadership'), source_url=COALESCE(source_url, 'https://hbr.org/topic/subject/leadership') WHERE path_id='b1000002-0000-4000-8000-000000000008' AND step_type='reflection' AND (evidence_text IS NULL OR source_label IS NULL OR source_url IS NULL);
COMMIT;

-- ============================================================
-- FILE: 20261202000000_grant_browser_table_access.sql
-- ============================================================

-- PostgREST requires SQL privileges in addition to RLS policies.
-- These grants expose only the operations already constrained by table RLS.

BEGIN;

GRANT SELECT ON TABLE
  public.categories,
  public.episodes,
  public.hosts,
  public.missions,
  public.podcasts
TO anon, authenticated;

GRANT SELECT ON TABLE public.tips TO authenticated;

GRANT SELECT ON TABLE public.profiles TO authenticated;
GRANT UPDATE (name, avatar, interests, daily_goal_minutes, reminder_time, onboarded, updated_at)
ON TABLE public.profiles TO authenticated;

GRANT SELECT ON TABLE public.notification_settings TO authenticated;
GRANT INSERT, UPDATE ON TABLE public.notification_settings TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.favorites,
  public.episode_favorites
TO authenticated;

GRANT SELECT ON TABLE
  public.listening_history,
  public.user_missions,
  public.user_path_step_progress,
  public.user_stats,
  public.category_progress,
  public.wheel_spins
TO authenticated;

GRANT SELECT ON TABLE public.notifications TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.episode_bookmarks,
  public.episode_notes,
  public.journal_entries
TO authenticated;

GRANT SELECT, INSERT, DELETE ON TABLE
  public.life_wheel_assessments,
  public.leaderboard_opt_outs
TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_path_enrollments TO authenticated;

COMMIT;

-- ============================================================
-- FILE: 20261203000000_expand_catalog_categories.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261205000000_relink_strong_personality_path_episodes.sql
-- ============================================================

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

-- ============================================================
-- FILE: 20261205010000_weekly_xp_and_single_admin.sql
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.current_xp_week_start()
RETURNS timestamptz
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT (
    date_trunc(
      'week',
      (now() AT TIME ZONE 'Africa/Cairo') - interval '5 days'
    ) + interval '5 days'
  ) AT TIME ZONE 'Africa/Cairo';
$$;

REVOKE ALL ON FUNCTION public.current_xp_week_start() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.get_leaderboard(p_timeframe text DEFAULT 'alltime')
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
WITH RECURSIVE
viewer AS (
  SELECT auth.uid() AS uid
),
opt_outs AS (
  SELECT user_id FROM public.leaderboard_opt_outs
),
mission_days AS (
  SELECT
    user_id,
    (completed_at AT TIME ZONE 'UTC')::date AS day
  FROM public.user_missions
  WHERE status = 'completed' AND completed_at IS NOT NULL
  GROUP BY user_id, day
),
ordered_days AS (
  SELECT
    user_id,
    day,
    row_number() OVER (PARTITION BY user_id ORDER BY day DESC) AS rn
  FROM mission_days
),
streak_walk AS (
  SELECT user_id, day, rn, 1::int AS streak
  FROM ordered_days
  WHERE rn = 1 AND day >= ((now() AT TIME ZONE 'UTC')::date - 1)

  UNION ALL

  SELECT o.user_id, o.day, o.rn, s.streak + 1
  FROM streak_walk s
  JOIN ordered_days o
    ON o.user_id = s.user_id
   AND o.rn = s.rn + 1
   AND o.day = s.day - 1
),
streaks AS (
  SELECT user_id, max(streak)::int AS streak
  FROM streak_walk
  GROUP BY user_id
),
mission_stats AS (
  SELECT user_id, count(*)::int AS missions
  FROM public.user_missions
  WHERE status = 'completed'
  GROUP BY user_id
),
weekly_xp AS (
  SELECT l.user_id, greatest(coalesce(sum(l.amount), 0), 0)::int AS xp
  FROM public.xp_ledger l
  WHERE l.created_at >= public.current_xp_week_start()
    AND l.source_type <> 'legacy_balance'
  GROUP BY l.user_id
),
candidates AS (
  SELECT
    p.id AS user_id,
    coalesce(nullif(btrim(p.name), ''), 'مستخدم') AS name,
    p.avatar,
    greatest(coalesce(p.xp, 0), 0)::int AS total_xp,
    coalesce(ms.missions, 0)::int AS missions,
    coalesce(s.streak, 0)::int AS streak,
    coalesce(w.xp, 0)::int AS weekly_xp,
    (o.user_id IS NOT NULL) AS opted_out,
    (p.id = (SELECT uid FROM viewer)) AS is_me
  FROM public.profiles p
  LEFT JOIN mission_stats ms ON ms.user_id = p.id
  LEFT JOIN streaks s ON s.user_id = p.id
  LEFT JOIN weekly_xp w ON w.user_id = p.id
  LEFT JOIN opt_outs o ON o.user_id = p.id
),
eligible AS (
  SELECT *
  FROM candidates
  WHERE is_me
     OR (
       NOT opted_out
       AND CASE
         WHEN p_timeframe = 'weekly' THEN weekly_xp > 0
         ELSE total_xp > 0 OR missions > 0 OR weekly_xp > 0
       END
     )
),
ranked AS (
  SELECT
    *,
    CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END AS score,
    row_number() OVER (
      ORDER BY
        CASE WHEN p_timeframe = 'weekly' THEN weekly_xp ELSE total_xp END DESC,
        total_xp DESC,
        missions DESC,
        streak DESC,
        name ASC
    )::int AS rank
  FROM eligible
)
SELECT jsonb_build_object(
  'timeframe', CASE WHEN p_timeframe = 'weekly' THEN 'weekly' ELSE 'alltime' END,
  'participants', (SELECT count(*) FROM ranked),
  'entries', coalesce((
    SELECT jsonb_agg(
      jsonb_build_object(
        'user_id', user_id,
        'name', name,
        'avatar', avatar,
        'total_xp', total_xp,
        'score', score,
        'missions', missions,
        'streak', streak,
        'rank', rank,
        'is_me', is_me
      )
      ORDER BY rank
    )
    FROM ranked
    WHERE rank <= 50 OR is_me
  ), '[]'::jsonb),
  'me', (
    SELECT jsonb_build_object(
      'user_id', user_id,
      'name', name,
      'avatar', avatar,
      'total_xp', total_xp,
      'score', score,
      'missions', missions,
      'streak', streak,
      'rank', rank,
      'is_me', true
    )
    FROM ranked
    WHERE is_me
  )
);
$fn$;

REVOKE ALL ON FUNCTION public.get_leaderboard(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text)
  TO authenticated, service_role, supabase_read_only_user;

INSERT INTO public.admin_emails (email, label, active)
VALUES ('mohammedibrahim12@gmail.com', 'مدير الموقع', true)
ON CONFLICT (email) DO UPDATE
SET label = EXCLUDED.label, active = true;

UPDATE public.admin_emails
SET active = (email = 'mohammedibrahim12@gmail.com')
WHERE active IS DISTINCT FROM (email = 'mohammedibrahim12@gmail.com');

CREATE OR REPLACE FUNCTION public.admin_set_admin_email(
  p_email text,
  p_active boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_email text := lower(btrim(coalesce(p_email, '')));
BEGIN
  IF NOT public.admin_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  IF v_email <> 'mohammedibrahim12@gmail.com'
    OR p_active IS DISTINCT FROM true
  THEN
    RAISE EXCEPTION 'صلاحية الأدمن محصورة بالحساب الرئيسي';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'email', v_email,
    'active', true
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_admin_email(text, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_admin_email(text, boolean)
  TO authenticated, service_role;

COMMIT;
