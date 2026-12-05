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
