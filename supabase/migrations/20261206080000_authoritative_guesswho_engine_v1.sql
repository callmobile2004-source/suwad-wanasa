-- Authoritative Guess Who engine v1.
-- Additive migration: keeps the shared V3 engine and all other games untouched.
begin;

-- Extend the existing room-engine marker without changing V1-V3 behaviour.
alter table public.game_rooms drop constraint if exists game_rooms_engine_version_check;
alter table public.game_rooms
  add constraint game_rooms_engine_version_check check (engine_version in (1,2,3,4));

create table if not exists public.guesswho_identity_catalog (
  identity_id text primary key,
  category text not null,
  display_name text not null,
  aliases text[] not null default '{}',
  is_active boolean not null default true,
  created_at timestamptz not null default pg_catalog.now(),
  constraint guesswho_identity_id_length check (pg_catalog.char_length(identity_id) between 3 and 96),
  constraint guesswho_identity_name_length check (pg_catalog.char_length(pg_catalog.btrim(display_name)) between 1 and 80),
  constraint guesswho_identity_category_length check (pg_catalog.char_length(pg_catalog.btrim(category)) between 2 and 48)
);

create index if not exists guesswho_identity_catalog_category_idx
  on public.guesswho_identity_catalog(category, is_active, identity_id);

alter table public.guesswho_identity_catalog enable row level security;
revoke all on table public.guesswho_identity_catalog from public, anon, authenticated;
grant select on table public.guesswho_identity_catalog to service_role;

-- Starter identity pack based on the existing curated knowledge categories.
-- Additional identities/categories can be imported later without changing the engine.
insert into public.guesswho_identity_catalog(identity_id, category, display_name, aliases)
values
  ('animal-cat','الحيوانات','قطة',array['بسة','هرّة']),
  ('animal-dog','الحيوانات','كلب',array['جرو']),
  ('animal-lion','الحيوانات','أسد',array['سبع']),
  ('animal-elephant','الحيوانات','فيل',array[]::text[]),
  ('animal-giraffe','الحيوانات','زرافة',array[]::text[]),
  ('animal-polar-bear','الحيوانات','دب قطبي',array['دب']),
  ('animal-wolf','الحيوانات','ذئب',array['ذيب']),
  ('animal-fox','الحيوانات','ثعلب',array[]::text[]),
  ('animal-gazelle','الحيوانات','غزال',array[]::text[]),
  ('animal-horse','الحيوانات','حصان',array['خيل']),
  ('animal-camel','الحيوانات','جمل',array['بعير']),
  ('animal-kangaroo','الحيوانات','كنغر',array[]::text[]),
  ('animal-rabbit','الحيوانات','أرنب',array[]::text[]),
  ('animal-crocodile','الحيوانات','تمساح',array[]::text[]),
  ('animal-turtle','الحيوانات','سلحفاة',array[]::text[]),
  ('animal-panda','الحيوانات','باندا',array[]::text[]),
  ('animal-gorilla','الحيوانات','غوريلا',array[]::text[]),
  ('animal-dolphin','الحيوانات','دلفين',array[]::text[]),
  ('animal-hyena','الحيوانات','ضبع',array[]::text[]),
  ('animal-bat','الحيوانات','خفاش',array[]::text[]),
  ('animal-tiger','الحيوانات','نمر',array['ببر']),
  ('animal-cheetah','الحيوانات','فهد',array[]::text[]),
  ('animal-cow','الحيوانات','بقرة',array[]::text[]),
  ('animal-goat','الحيوانات','ماعز',array[]::text[]),
  ('animal-sheep','الحيوانات','خروف',array['نعجة']),
  ('animal-donkey','الحيوانات','حمار',array[]::text[]),
  ('animal-monkey','الحيوانات','قرد',array[]::text[]),
  ('animal-buffalo','الحيوانات','جاموس',array[]::text[]),
  ('animal-hedgehog','الحيوانات','قنفذ',array[]::text[]),
  ('animal-deer','الحيوانات','أيل',array['غزال أيل']),

  ('bird-duck','الطيور','بطة',array['بطّة']),
  ('bird-owl','الطيور','بومة',array[]::text[]),
  ('bird-falcon','الطيور','صقر',array['شاهين']),
  ('bird-eagle','الطيور','نسر',array['عقاب']),
  ('bird-penguin','الطيور','بطريق',array[]::text[]),
  ('bird-ostrich','الطيور','نعامة',array[]::text[]),
  ('bird-kiwi','الطيور','كيوي',array[]::text[]),
  ('bird-parrot','الطيور','ببغاء',array[]::text[]),
  ('bird-crow','الطيور','غراب',array[]::text[]),
  ('bird-pigeon','الطيور','حمامة',array[]::text[]),
  ('bird-peacock','الطيور','طاووس',array[]::text[]),
  ('bird-chicken','الطيور','دجاجة',array[]::text[]),
  ('bird-rooster','الطيور','ديك',array[]::text[]),
  ('bird-hoopoe','الطيور','هدهد',array[]::text[]),
  ('bird-canary','الطيور','كناري',array[]::text[]),
  ('bird-stork','الطيور','لقلق',array[]::text[]),
  ('bird-flamingo','الطيور','فلامنغو',array['نحام']),
  ('bird-seagull','الطيور','نورس',array[]::text[]),
  ('bird-swan','الطيور','بجعة',array[]::text[]),
  ('bird-goose','الطيور','إوزة',array['وزة']),
  ('bird-sparrow','الطيور','عصفور',array[]::text[]),

  ('sea-blue-whale','كائنات البحر','حوت أزرق',array[]::text[]),
  ('sea-seal','كائنات البحر','فقمة',array[]::text[]),
  ('sea-orca','كائنات البحر','أوركا',array['حوت قاتل']),
  ('sea-shark','كائنات البحر','قرش',array['سمك القرش']),
  ('sea-clownfish','كائنات البحر','سمكة المهرج',array[]::text[]),
  ('sea-manta','كائنات البحر','مانتا',array['شيطان البحر']),
  ('sea-sardine','كائنات البحر','سردين',array[]::text[]),
  ('sea-tuna','كائنات البحر','تونة',array[]::text[]),
  ('sea-swordfish','كائنات البحر','سمكة أبو سيف',array['أبو سيف']),
  ('sea-octopus','كائنات البحر','أخطبوط',array[]::text[]),
  ('sea-squid','كائنات البحر','حبار',array[]::text[]),
  ('sea-starfish','كائنات البحر','نجم البحر',array[]::text[]),
  ('sea-jellyfish','كائنات البحر','قنديل البحر',array[]::text[]),
  ('sea-crab','كائنات البحر','سلطعون',array['سرطان البحر']),
  ('sea-shrimp','كائنات البحر','روبيان',array['جمبري']),
  ('sea-oyster','كائنات البحر','محار',array[]::text[]),
  ('sea-lobster','كائنات البحر','كركند',array['استاكوزا']),
  ('sea-urchin','كائنات البحر','قنفذ البحر',array[]::text[]),

  ('country-iraq','الدول','العراق',array[]::text[]),
  ('country-egypt','الدول','مصر',array[]::text[]),
  ('country-morocco','الدول','المغرب',array[]::text[]),
  ('country-saudi','الدول','السعودية',array['المملكة العربية السعودية']),
  ('country-jordan','الدول','الأردن',array[]::text[]),
  ('country-tunisia','الدول','تونس',array[]::text[]),
  ('country-japan','الدول','اليابان',array[]::text[]),
  ('country-turkey','الدول','تركيا',array[]::text[]),
  ('country-india','الدول','الهند',array[]::text[]),
  ('country-korea-south','الدول','كوريا الجنوبية',array[]::text[]),
  ('country-indonesia','الدول','إندونيسيا',array[]::text[]),
  ('country-china','الدول','الصين',array[]::text[]),
  ('country-italy','الدول','إيطاليا',array[]::text[]),
  ('country-spain','الدول','إسبانيا',array[]::text[]),
  ('country-france','الدول','فرنسا',array[]::text[]),
  ('country-germany','الدول','ألمانيا',array[]::text[]),
  ('country-norway','الدول','النرويج',array[]::text[]),
  ('country-portugal','الدول','البرتغال',array[]::text[]),
  ('country-greece','الدول','اليونان',array[]::text[]),
  ('country-russia','الدول','روسيا',array[]::text[]),
  ('country-south-africa','الدول','جنوب أفريقيا',array[]::text[]),
  ('country-brazil','الدول','البرازيل',array[]::text[]),
  ('country-argentina','الدول','الأرجنتين',array[]::text[]),
  ('country-canada','الدول','كندا',array[]::text[]),
  ('country-mexico','الدول','المكسيك',array[]::text[]),
  ('country-australia','الدول','أستراليا',array[]::text[]),

  ('car-toyota','السيارات','تويوتا',array[]::text[]),
  ('car-nissan-gtr','السيارات','نيسان جي تي آر',array['جي تي آر']),
  ('car-honda','السيارات','هوندا',array[]::text[]),
  ('car-lexus','السيارات','لكزس',array[]::text[]),
  ('car-subaru','السيارات','سوبارو',array[]::text[]),
  ('car-mazda','السيارات','مازدا',array[]::text[]),
  ('car-mercedes','السيارات','مرسيدس',array['مرسيدس بنز']),
  ('car-bmw','السيارات','بي إم دبليو',array['بي ام دبليو','BMW']),
  ('car-audi','السيارات','أودي',array[]::text[]),
  ('car-porsche','السيارات','بورشه',array['بورش']),
  ('car-vw','السيارات','فولكس فاغن',array['فولكسفاغن']),
  ('car-volvo','السيارات','فولفو',array[]::text[]),
  ('car-lamborghini','السيارات','لامبورغيني',array[]::text[]),
  ('car-ferrari','السيارات','فيراري',array[]::text[]),
  ('car-mclaren','السيارات','ماكلارين',array[]::text[]),
  ('car-mustang','السيارات','فورد موستانغ',array['موستانغ']),
  ('car-camaro','السيارات','شفروليه كامارو',array['كامارو']),
  ('car-tesla','السيارات','تسلا',array[]::text[]),

  ('food-dolma','الأكلات','دولمة',array[]::text[]),
  ('food-tashreeb','الأكلات','تشريب',array[]::text[]),
  ('food-masgouf','الأكلات','مسكوف',array[]::text[]),
  ('food-kubba','الأكلات','كبة',array[]::text[]),
  ('food-bajeh','الأكلات','باجة',array[]::text[]),
  ('food-kleicha','الأكلات','كليجة',array[]::text[]),
  ('food-qoozi','الأكلات','قوزي',array[]::text[]),
  ('food-qeema','الأكلات','قيمة',array[]::text[]),
  ('food-baklava','الأكلات','بقلاوة',array[]::text[]),
  ('food-ice-cream','الأكلات','آيس كريم',array['مثلجات']),

  ('fruit-orange','الفواكه','برتقال',array[]::text[]),
  ('fruit-lemon','الفواكه','ليمون',array[]::text[]),
  ('fruit-pomegranate','الفواكه','رمان',array[]::text[]),
  ('fruit-strawberry','الفواكه','فراولة',array['فريز']),
  ('fruit-cherry','الفواكه','كرز',array[]::text[]),
  ('fruit-banana','الفواكه','موز',array[]::text[]),
  ('fruit-mango','الفواكه','مانجو',array[]::text[]),
  ('fruit-pineapple','الفواكه','أناناس',array[]::text[]),
  ('fruit-guava','الفواكه','جوافة',array[]::text[]),
  ('fruit-papaya','الفواكه','بابايا',array[]::text[]),
  ('fruit-dates','الفواكه','تمر',array[]::text[]),
  ('fruit-avocado','الفواكه','أفوكادو',array[]::text[]),
  ('fruit-coconut','الفواكه','جوز الهند',array[]::text[]),
  ('fruit-apple','الفواكه','تفاح',array[]::text[]),
  ('fruit-grape','الفواكه','عنب',array[]::text[]),
  ('fruit-watermelon','الفواكه','بطيخ',array[]::text[]),

  ('instrument-oud','الآلات الموسيقية','عود',array[]::text[]),
  ('instrument-guitar','الآلات الموسيقية','گيتار',array['غيتار']),
  ('instrument-violin','الآلات الموسيقية','كمان',array[]::text[]),
  ('instrument-qanun','الآلات الموسيقية','قانون',array[]::text[]),
  ('instrument-cello','الآلات الموسيقية','تشيلو',array[]::text[]),
  ('instrument-buzuq','الآلات الموسيقية','بزق',array[]::text[]),
  ('instrument-rebab','الآلات الموسيقية','ربابة',array[]::text[]),
  ('instrument-santur','الآلات الموسيقية','سنطور',array[]::text[]),
  ('instrument-nay','الآلات الموسيقية','ناي',array[]::text[]),
  ('instrument-saxophone','الآلات الموسيقية','ساكسفون',array[]::text[]),
  ('instrument-clarinet','الآلات الموسيقية','كلارينيت',array[]::text[]),
  ('instrument-trumpet','الآلات الموسيقية','ترومبيت',array['بوق']),
  ('instrument-flute','الآلات الموسيقية','فلوت',array['ناي غربي']),
  ('instrument-harmonica','الآلات الموسيقية','هارمونيكا',array[]::text[]),
  ('instrument-drum','الآلات الموسيقية','طبلة',array[]::text[]),
  ('instrument-piano','الآلات الموسيقية','بيانو',array[]::text[]),
  ('instrument-accordion','الآلات الموسيقية','أكورديون',array[]::text[]),

  ('sport-football','الرياضات','كرة القدم',array['فوتبول']),
  ('sport-basketball','الرياضات','كرة السلة',array[]::text[]),
  ('sport-volleyball','الرياضات','كرة الطائرة',array[]::text[]),
  ('sport-cricket','الرياضات','الكريكيت',array[]::text[]),
  ('sport-handball','الرياضات','كرة اليد',array[]::text[]),
  ('sport-baseball','الرياضات','البيسبول',array[]::text[]),
  ('sport-rugby','الرياضات','الرجبي',array[]::text[]),
  ('sport-tennis','الرياضات','التنس',array[]::text[]),
  ('sport-boxing','الرياضات','الملاكمة',array[]::text[]),
  ('sport-swimming','الرياضات','السباحة',array[]::text[]),
  ('sport-gymnastics','الرياضات','الجمباز',array[]::text[]),
  ('sport-formula-one','الرياضات','الفورمولا 1',array['فورمولا ون']),
  ('sport-weightlifting','الرياضات','رفع الأثقال',array[]::text[]),
  ('sport-fencing','الرياضات','المبارزة',array[]::text[]),
  ('sport-cycling','الرياضات','ركوب الدراجات',array['دراجات']),
  ('sport-judo','الرياضات','الجودو',array[]::text[]),
  ('sport-taekwondo','الرياضات','التايكواندو',array['تايكوندو']),
  ('sport-badminton','الرياضات','كرة الريشة',array['بادمنتون']),
  ('sport-golf','الرياضات','الغولف',array['جولف']),
  ('sport-table-tennis','الرياضات','تنس الطاولة',array['بينغ بونغ']),

  ('landmark-eiffel','المعالم','برج إيفل',array[]::text[]),
  ('landmark-versailles','المعالم','قصر فرساي',array[]::text[]),
  ('landmark-pyramids','المعالم','الأهرامات',array['أهرامات الجيزة']),
  ('landmark-sphinx','المعالم','أبو الهول',array[]::text[]),
  ('landmark-burj-khalifa','المعالم','برج خليفة',array[]::text[]),
  ('landmark-great-wall','المعالم','سور الصين العظيم',array[]::text[]),
  ('landmark-taj-mahal','المعالم','تاج محل',array[]::text[]),
  ('landmark-colosseum','المعالم','الكولوسيوم',array[]::text[]),
  ('landmark-leaning-tower','المعالم','برج بيزا',array['البرج المائل']),
  ('landmark-petra','المعالم','البتراء',array[]::text[]),
  ('landmark-ziggurat-ur','المعالم','زقورة أور',array[]::text[]),
  ('landmark-big-ben','المعالم','ساعة بيغ بن',array['بيغ بن']),
  ('landmark-machu-picchu','المعالم','ماتشو بيتشو',array[]::text[]),
  ('landmark-statue-liberty','المعالم','تمثال الحرية',array[]::text[]),
  ('landmark-kaaba','المعالم','الكعبة',array[]::text[]),
  ('landmark-angkor-wat','المعالم','أنغكور وات',array['معبد أنغكور وات'])
on conflict (identity_id) do update
set category=excluded.category,
    display_name=excluded.display_name,
    aliases=excluded.aliases,
    is_active=true;

create or replace function public.guesswho_start_round(
  p_room_id uuid,
  p_actor_id uuid,
  p_expected_updated_at timestamptz,
  p_category text,
  p_assignments jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_room public.game_rooms;
  v_players uuid[];
  v_player_count integer;
  v_assignment_count integer;
  v_assignment jsonb;
  v_user_id uuid;
  v_identity_id text;
  v_identity record;
  v_assigned_users uuid[] := '{}'::uuid[];
  v_assigned_ids text[] := '{}'::text[];
  v_category text;
  v_host_index integer;
  v_round integer;
  v_round_id uuid := pg_catalog.gen_random_uuid();
  v_scores jsonb;
  v_board jsonb;
  v_state jsonb;
  v_feed jsonb;
begin
  if coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claim.role', true), ''),
    nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'role'
  ) is distinct from 'service_role' then
    raise exception 'Guess Who gateway only.' using errcode='42501';
  end if;

  if p_room_id is null or p_actor_id is null or p_expected_updated_at is null
     or p_category is null or pg_catalog.char_length(pg_catalog.btrim(p_category)) not between 2 and 48
     or case when pg_catalog.jsonb_typeof(p_assignments) = 'array'
             then pg_catalog.jsonb_array_length(p_assignments) <> 2
             else true end then
    raise exception 'بيانات بدء الجولة غير صالحة.' using errcode='22023';
  end if;

  select * into v_room
  from public.game_rooms
  where id = p_room_id
  for update;

  if not found then raise exception 'الغرفة غير موجودة.'; end if;
  if v_room.game_key is distinct from 'who' then
    raise exception 'هذه الغرفة ليست مخصصة للعبة خمن من أنا.' using errcode='22023';
  end if;
  if v_room.host_id is distinct from p_actor_id then
    raise exception 'بدء الجولة من صلاحية المضيف فقط.' using errcode='42501';
  end if;
  if v_room.status not in ('waiting', 'finished') then
    raise exception 'لا يمكن بدء جولة جديدة قبل انتهاء الجولة الحالية.' using errcode='55000';
  end if;
  if v_room.updated_at is distinct from p_expected_updated_at then
    raise exception 'تغيّرت حالة الغرفة؛ حدّث اللعبة وحاول مرة أخرى.' using errcode='40001';
  end if;

  select pg_catalog.array_agg(p.user_id order by p.seat), pg_catalog.count(*)::integer
  into v_players, v_player_count
  from public.game_room_players p
  where p.room_id = p_room_id;

  if v_player_count <> 2 then
    raise exception 'محرك خمن من أنا الجديد يحتاج لاعبين اثنين بالضبط.' using errcode='55000';
  end if;
  if not (p_actor_id = any(v_players)) then
    raise exception 'المضيف ليس عضواً في الغرفة.' using errcode='42501';
  end if;
  v_host_index := pg_catalog.array_position(v_players, v_room.host_id) - 1;
  if v_host_index is null or v_host_index < 0 then
    raise exception 'مقعد المضيف غير صالح.' using errcode='42501';
  end if;

  select pg_catalog.count(*)::integer into v_assignment_count
  from pg_catalog.jsonb_array_elements(p_assignments);

  if v_assignment_count <> 2 then
    raise exception 'توزيع الهويات غير مكتمل.' using errcode='22023';
  end if;

  for v_assignment in
    select e.value from pg_catalog.jsonb_array_elements(p_assignments) as e(value)
  loop
    begin
      v_user_id := (v_assignment->>'user_id')::uuid;
    exception when others then
      raise exception 'معرّف لاعب غير صالح.' using errcode='22023';
    end;
    v_identity_id := v_assignment->>'identity_id';

    if v_user_id is null or v_identity_id is null
       or not (v_user_id = any(v_players))
       or v_user_id = any(v_assigned_users)
       or pg_catalog.char_length(v_identity_id) not between 3 and 96 then
      raise exception 'توزيع اللاعبين أو الهويات غير صالح.' using errcode='22023';
    end if;

    select i.identity_id, i.category, i.display_name, i.aliases
    into v_identity
    from public.guesswho_identity_catalog i
    where i.identity_id = v_identity_id
      and i.category = p_category
      and i.is_active = true;

    if not found then
      raise exception 'الهوية المختارة غير موجودة في الفهرس المعتمد.' using errcode='22023';
    end if;

    if v_category is null then
      v_category := v_identity.category;
    elsif v_category is distinct from v_identity.category then
      raise exception 'يجب أن تكون هويات الجولة من الفئة نفسها.' using errcode='22023';
    end if;

    v_assigned_users := pg_catalog.array_append(v_assigned_users, v_user_id);
    v_assigned_ids := pg_catalog.array_append(v_assigned_ids, v_identity.identity_id);

    delete from public.game_room_player_private_state
    where room_id = p_room_id and user_id = v_user_id;

    insert into public.game_room_player_private_state(room_id, user_id, private_state)
    values (
      p_room_id,
      v_user_id,
      pg_catalog.jsonb_build_object(
        'guesswho',
        pg_catalog.jsonb_build_object(
          'roundId', v_round_id,
          'identity', pg_catalog.jsonb_build_object(
            'id', v_identity.identity_id,
            'category', v_identity.category,
            'name', v_identity.display_name,
            'aliases', to_jsonb(v_identity.aliases)
          )
        )
      )
    );
  end loop;

  if not (v_players[1] = any(v_assigned_users))
     or not (v_players[2] = any(v_assigned_users))
     or v_assigned_ids[1] = v_assigned_ids[2] then
    raise exception 'يجب تعيين هويتين مختلفتين للاعبين الاثنين.' using errcode='22023';
  end if;

  v_round := coalesce((v_room.game_state->>'round')::integer, 0) + 1;
  v_scores := coalesce(v_room.game_state->'scores', '{}'::jsonb);
  v_board := pg_catalog.jsonb_build_object(
    'engine', 'guesswho-authoritative-v1',
    'roundId', v_round_id,
    'category', p_category,
    'stage', 'asking',
    'turnUserId', v_room.host_id,
    'pendingQuestion', null,
    'questionHistory', '[]'::jsonb,
    'questionCount', 0,
    'lastDuplicate', null,
    'lastGuess', null,
    'winnerId', null
  );
  v_feed := pg_catalog.jsonb_build_array('بدأت جولة جديدة من خمن من أنا.');

  delete from public.game_room_private_state where room_id = p_room_id;
  insert into public.game_room_private_state(room_id, secret_state)
  values (
    p_room_id,
    pg_catalog.jsonb_build_object(
      'guesswho',
      pg_catalog.jsonb_build_object(
        'round_id', v_round_id,
        'used_intents', '{}'::jsonb
      )
    )
  );

  v_state := pg_catalog.jsonb_build_object(
    'phase', 'playing',
    'round', v_round,
    'turn', v_host_index,
    'scores', v_scores,
    'feed', v_feed,
    'board', v_board
  );

  update public.game_rooms
  set engine_version = 4,
      status = 'playing',
      game_state = v_state,
      game_started_at = pg_catalog.clock_timestamp(),
      updated_at = pg_catalog.clock_timestamp()
  where id = p_room_id
  returning * into v_room;

  insert into public.game_room_action_events(room_id, actor_id, game_key, action, event_payload)
  values (
    p_room_id, p_actor_id, 'who', 'guesswho-start',
    pg_catalog.jsonb_build_object('round', v_round, 'category', p_category, 'player_count', 2)
  );

  return pg_catalog.jsonb_build_object('room', to_jsonb(v_room), 'duplicate', false);
end;
$function$;

create or replace function public.guesswho_apply_action(
  p_room_id uuid,
  p_actor_id uuid,
  p_action text,
  p_payload jsonb,
  p_expected_updated_at timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_room public.game_rooms;
  v_players uuid[];
  v_player_count integer;
  v_actor_index integer;
  v_turn_user uuid;
  v_other_user uuid;
  v_pending jsonb;
  v_secret jsonb;
  v_used jsonb;
  v_intent_key text;
  v_question text;
  v_answer text;
  v_identity_id text;
  v_target_identity jsonb;
  v_correct boolean;
  v_state jsonb;
  v_board jsonb;
  v_feed jsonb;
  v_history jsonb;
  v_turn_index integer;
  v_round_id uuid;
  v_now timestamptz := pg_catalog.clock_timestamp();
begin
  if coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claim.role', true), ''),
    nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'role'
  ) is distinct from 'service_role' then
    raise exception 'Guess Who gateway only.' using errcode='42501';
  end if;

  if p_room_id is null or p_actor_id is null or p_action is null
     or pg_catalog.jsonb_typeof(coalesce(p_payload, '{}'::jsonb)) is distinct from 'object'
     or pg_catalog.pg_column_size(coalesce(p_payload, '{}'::jsonb)) > 4096
     or p_expected_updated_at is null then
    raise exception 'بيانات الحركة غير صالحة.' using errcode='22023';
  end if;

  select * into v_room
  from public.game_rooms
  where id = p_room_id
  for update;

  if not found then raise exception 'الغرفة غير موجودة.'; end if;
  if v_room.game_key is distinct from 'who' or v_room.engine_version <> 4 then
    raise exception 'الغرفة ليست على محرك خمن من أنا الجديد.' using errcode='55000';
  end if;
  if v_room.status is distinct from 'playing' then
    raise exception 'الجولة ليست جارية.' using errcode='55000';
  end if;
  if v_room.updated_at is distinct from p_expected_updated_at then
    raise exception 'تغيّرت حالة الغرفة؛ حدّث اللعبة وحاول مرة أخرى.' using errcode='40001';
  end if;

  select pg_catalog.array_agg(p.user_id order by p.seat), pg_catalog.count(*)::integer
  into v_players, v_player_count
  from public.game_room_players p
  where p.room_id = p_room_id;

  if v_player_count <> 2 or not (p_actor_id = any(v_players)) then
    raise exception 'لست لاعباً صالحاً في هذه الجولة.' using errcode='42501';
  end if;

  v_actor_index := pg_catalog.array_position(v_players, p_actor_id) - 1;
  v_other_user := case when v_players[1] = p_actor_id then v_players[2] else v_players[1] end;

  v_state := v_room.game_state;
  v_board := coalesce(v_state->'board', '{}'::jsonb);
  v_feed := coalesce(v_state->'feed', '[]'::jsonb);
  v_turn_user := nullif(v_board->>'turnUserId', '')::uuid;
  v_round_id := nullif(v_board->>'roundId', '')::uuid;

  if v_board->>'engine' is distinct from 'guesswho-authoritative-v1'
     or v_round_id is null or v_turn_user is null then
    raise exception 'حالة محرك خمن من أنا غير مكتملة.' using errcode='55000';
  end if;

  select ps.secret_state into v_secret
  from public.game_room_private_state ps
  where ps.room_id = p_room_id
  for update;

  if v_secret is null or v_secret#>>'{guesswho,round_id}' is distinct from v_round_id::text then
    raise exception 'أسرار الجولة غير متاحة؛ أعد مزامنة الغرفة.' using errcode='55000';
  end if;

  if p_action = 'ask' then
    if v_board->>'stage' is distinct from 'asking' or v_turn_user is distinct from p_actor_id then
      raise exception 'مو دورك حتى تطرح السؤال.' using errcode='42501';
    end if;
    v_question := pg_catalog.btrim(coalesce(p_payload->>'question', ''));
    v_intent_key := p_payload->>'intent_key';
    if pg_catalog.char_length(v_question) not between 5 and 180
       or v_intent_key is null or v_intent_key !~ '^sha256:[0-9a-f]{64}$' then
      raise exception 'السؤال أو بصمته الدلالية غير صالحين.' using errcode='22023';
    end if;
    v_used := coalesce(v_secret#>'{guesswho,used_intents}', '{}'::jsonb);

    if v_used ? v_intent_key then
      v_board := pg_catalog.jsonb_set(v_board, '{stage}', to_jsonb('asking'::text), true);
      v_board := pg_catalog.jsonb_set(v_board, '{turnUserId}', to_jsonb(v_other_user::text), true);
      v_board := pg_catalog.jsonb_set(v_board, '{pendingQuestion}', 'null'::jsonb, true);
      v_board := pg_catalog.jsonb_set(
        v_board, '{lastDuplicate}',
        pg_catalog.jsonb_build_object('playerId', p_actor_id, 'transferredTo', v_other_user, 'at', v_now), true
      );
      v_turn_index := pg_catalog.array_position(v_players, v_other_user) - 1;
      v_state := pg_catalog.jsonb_set(v_state, '{board}', v_board, true);
      v_state := pg_catalog.jsonb_set(v_state, '{turn}', to_jsonb(v_turn_index), true);
      v_feed := v_feed || pg_catalog.jsonb_build_array('السؤال مكرر؛ انتقل الدور إلى اللاعب الآخر دون تسجيل إجابة.');
      v_state := pg_catalog.jsonb_set(v_state, '{feed}', v_feed, true);

      update public.game_rooms
      set game_state = v_state, updated_at = v_now
      where id = p_room_id
      returning * into v_room;

      insert into public.game_room_action_events(room_id, actor_id, game_key, action, event_payload)
      values (p_room_id, p_actor_id, 'who', 'guesswho-duplicate-skip',
        pg_catalog.jsonb_build_object('transferred_to', v_other_user, 'round_id', v_round_id));

      return pg_catalog.jsonb_build_object(
        'room', to_jsonb(v_room),
        'duplicate', true,
        'message', 'هذا السؤال مكرر؛ انتقل الدور إلى اللاعب الآخر ولم تُسجّل له إجابة.'
      );
    end if;

    if pg_catalog.jsonb_object_length(v_used) >= 160 then
      raise exception 'وصلت الجولة إلى الحد الأعلى للأسئلة غير المكررة.' using errcode='55000';
    end if;

    v_pending := pg_catalog.jsonb_build_object(
      'id', pg_catalog.gen_random_uuid(),
      'askerId', p_actor_id,
      'answererId', v_other_user,
      'question', v_question,
      'askedAt', v_now
    );
    v_used := v_used || pg_catalog.jsonb_build_object(v_intent_key, true);
    v_board := pg_catalog.jsonb_set(v_board, '{questionCount}', to_jsonb(pg_catalog.jsonb_object_length(v_used)), true);
    v_board := pg_catalog.jsonb_set(v_board, '{lastDuplicate}', 'null'::jsonb, true);
    v_secret := pg_catalog.jsonb_set(v_secret, '{guesswho,used_intents}', v_used, true);
    update public.game_room_private_state
    set secret_state = v_secret, updated_at = v_now
    where room_id = p_room_id;

    v_board := pg_catalog.jsonb_set(v_board, '{stage}', to_jsonb('answering'::text), true);
    v_board := pg_catalog.jsonb_set(v_board, '{turnUserId}', to_jsonb(v_other_user::text), true);
    v_board := pg_catalog.jsonb_set(v_board, '{pendingQuestion}', v_pending, true);
    v_state := pg_catalog.jsonb_set(v_state, '{board}', v_board, true);
    v_state := pg_catalog.jsonb_set(v_state, '{turn}', to_jsonb(1 - v_actor_index), true);
    v_feed := v_feed || pg_catalog.jsonb_build_array('وصل سؤال جديد وينتظر إجابة اللاعب الآخر.');
    v_state := pg_catalog.jsonb_set(v_state, '{feed}', v_feed, true);

    update public.game_rooms
    set game_state = v_state, updated_at = v_now
    where id = p_room_id
    returning * into v_room;

    insert into public.game_room_action_events(room_id, actor_id, game_key, action, event_payload)
    values (p_room_id, p_actor_id, 'who', 'guesswho-ask',
      pg_catalog.jsonb_build_object('question', v_question, 'round_id', v_round_id));

    return pg_catalog.jsonb_build_object('room', to_jsonb(v_room), 'duplicate', false);
  end if;

  if p_action = 'answer' then
    v_pending := v_board->'pendingQuestion';
    if v_board->>'stage' is distinct from 'answering'
       or v_pending is null or v_pending = 'null'::jsonb
       or (v_pending->>'answererId')::uuid is distinct from p_actor_id
       or v_turn_user is distinct from p_actor_id then
      raise exception 'لا توجد إجابة مطلوبة منك حالياً.' using errcode='42501';
    end if;
    v_answer := p_payload->>'answer';
    if v_answer is null or v_answer not in ('yes', 'no', 'unknown') then
      raise exception 'اختر نعم أو لا أو غير متأكد.' using errcode='22023';
    end if;

    v_history := coalesce(v_board->'questionHistory', '[]'::jsonb)
      || pg_catalog.jsonb_build_array(
        pg_catalog.jsonb_build_object(
          'id', v_pending->>'id',
          'askerId', v_pending->>'askerId',
          'answererId', p_actor_id,
          'question', v_pending->>'question',
          'answer', v_answer,
          'answeredAt', v_now
        )
      );
    v_board := pg_catalog.jsonb_set(v_board, '{questionHistory}', v_history, true);
    v_board := pg_catalog.jsonb_set(v_board, '{pendingQuestion}', 'null'::jsonb, true);
    v_board := pg_catalog.jsonb_set(v_board, '{stage}', to_jsonb('asking'::text), true);
    v_board := pg_catalog.jsonb_set(v_board, '{turnUserId}', to_jsonb(p_actor_id::text), true);
    v_board := pg_catalog.jsonb_set(v_board, '{lastDuplicate}', 'null'::jsonb, true);
    v_state := pg_catalog.jsonb_set(v_state, '{board}', v_board, true);
    v_state := pg_catalog.jsonb_set(v_state, '{turn}', to_jsonb(v_actor_index), true);
    v_feed := v_feed || pg_catalog.jsonb_build_array(
      case v_answer when 'yes' then 'الإجابة: نعم.' when 'no' then 'الإجابة: لا.' else 'الإجابة: غير متأكد.' end
    );
    v_state := pg_catalog.jsonb_set(v_state, '{feed}', v_feed, true);

    update public.game_rooms
    set game_state = v_state, updated_at = v_now
    where id = p_room_id
    returning * into v_room;

    insert into public.game_room_action_events(room_id, actor_id, game_key, action, event_payload)
    values (p_room_id, p_actor_id, 'who', 'guesswho-answer',
      pg_catalog.jsonb_build_object('question_id', v_pending->>'id', 'answer', v_answer, 'round_id', v_round_id));

    return pg_catalog.jsonb_build_object('room', to_jsonb(v_room), 'duplicate', false);
  end if;

  if p_action = 'guess' then
    if v_board->>'stage' is distinct from 'asking' or v_turn_user is distinct from p_actor_id then
      raise exception 'التخمين النهائي متاح لصاحب الدور فقط.' using errcode='42501';
    end if;
    v_identity_id := p_payload->>'identity_id';
    if v_identity_id is null or pg_catalog.char_length(v_identity_id) not between 3 and 96 then
      raise exception 'اختيار الشخصية غير صالح.' using errcode='22023';
    end if;

    select ps.private_state#>'{guesswho,identity}' into v_target_identity
    from public.game_room_player_private_state ps
    where ps.room_id = p_room_id and ps.user_id = v_other_user;

    if v_target_identity is null or v_target_identity = 'null'::jsonb then
      raise exception 'هوية اللاعب الآخر غير متاحة.' using errcode='55000';
    end if;
    if not exists (
      select 1 from public.guesswho_identity_catalog i
      where i.identity_id = v_identity_id
        and i.category = v_board->>'category'
        and i.is_active = true
    ) then
      raise exception 'الشخصية المختارة ليست من فئة الجولة.' using errcode='22023';
    end if;

    v_correct := (v_target_identity->>'id') = v_identity_id;
    v_board := pg_catalog.jsonb_set(v_board, '{lastDuplicate}', 'null'::jsonb, true);
    v_board := pg_catalog.jsonb_set(
      v_board, '{lastGuess}',
      pg_catalog.jsonb_build_object('playerId', p_actor_id, 'identityId', v_identity_id, 'correct', v_correct, 'at', v_now), true
    );

    v_history := coalesce(v_board->'questionHistory', '[]'::jsonb)
      || pg_catalog.jsonb_build_array(
        pg_catalog.jsonb_build_object('type', 'guess', 'playerId', p_actor_id, 'identityId', v_identity_id, 'correct', v_correct, 'at', v_now)
      );
    v_board := pg_catalog.jsonb_set(v_board, '{questionHistory}', v_history, true);

    if v_correct then
      v_board := pg_catalog.jsonb_set(v_board, '{stage}', to_jsonb('finished'::text), true);
      v_board := pg_catalog.jsonb_set(v_board, '{winnerId}', to_jsonb(p_actor_id::text), true);
      v_state := pg_catalog.jsonb_set(v_state, '{phase}', to_jsonb('finished'::text), true);
      v_state := pg_catalog.jsonb_set(
        v_state, '{scores}',
        coalesce(v_state->'scores', '{}'::jsonb)
          || pg_catalog.jsonb_build_object(p_actor_id::text, coalesce((v_state->'scores'->>p_actor_id::text)::integer, 0) + 1),
        true
      );
      v_feed := v_feed || pg_catalog.jsonb_build_array('تخمين صحيح! انتهت الجولة وفاز اللاعب.');
    else
      v_board := pg_catalog.jsonb_set(v_board, '{turnUserId}', to_jsonb(v_other_user::text), true);
      v_state := pg_catalog.jsonb_set(v_state, '{turn}', to_jsonb(1 - v_actor_index), true);
      v_feed := v_feed || pg_catalog.jsonb_build_array('التخمين غير صحيح؛ انتقل الدور إلى اللاعب الآخر.');
    end if;

    v_state := pg_catalog.jsonb_set(v_state, '{board}', v_board, true);
    v_state := pg_catalog.jsonb_set(v_state, '{feed}', v_feed, true);

    update public.game_rooms
    set game_state = v_state,
        status = case when v_correct then 'finished' else 'playing' end,
        updated_at = v_now
    where id = p_room_id
    returning * into v_room;

    insert into public.game_room_action_events(room_id, actor_id, game_key, action, event_payload)
    values (p_room_id, p_actor_id, 'who', 'guesswho-guess',
      pg_catalog.jsonb_build_object('identity_id', v_identity_id, 'correct', v_correct, 'round_id', v_round_id));

    return pg_catalog.jsonb_build_object('room', to_jsonb(v_room), 'duplicate', false, 'correct', v_correct);
  end if;

  raise exception 'الأمر المطلوب غير معروف لمحرك خمن من أنا.' using errcode='22023';
end;
$function$;

create or replace function public.guesswho_get_snapshot(
  p_room_id uuid,
  p_actor_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_room public.game_rooms;
  v_private jsonb;
begin
  if coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claim.role', true), ''),
    nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'role'
  ) is distinct from 'service_role' then
    raise exception 'Guess Who gateway only.' using errcode='42501';
  end if;
  if p_room_id is null or p_actor_id is null then
    raise exception 'بيانات اللقطة غير صالحة.' using errcode='22023';
  end if;

  select * into v_room
  from public.game_rooms
  where id = p_room_id;

  if not found then raise exception 'الغرفة غير موجودة.'; end if;
  if v_room.game_key is distinct from 'who' or v_room.engine_version <> 4 then
    raise exception 'الغرفة ليست على محرك خمن من أنا الجديد.' using errcode='55000';
  end if;
  if not exists (
    select 1 from public.game_room_players p
    where p.room_id = p_room_id and p.user_id = p_actor_id
  ) then
    raise exception 'لست عضواً في هذه الغرفة.' using errcode='42501';
  end if;

  select ps.private_state->'guesswho'
  into v_private
  from public.game_room_player_private_state ps
  where ps.room_id = p_room_id and ps.user_id = p_actor_id;

  return pg_catalog.jsonb_build_object(
    'room', to_jsonb(v_room),
    'privateState', coalesce(v_private, '{}'::jsonb)
  );
end;
$function$;

revoke all on function public.guesswho_start_round(uuid, uuid, timestamptz, text, jsonb) from public, anon, authenticated;
revoke all on function public.guesswho_apply_action(uuid, uuid, text, jsonb, timestamptz) from public, anon, authenticated;
revoke all on function public.guesswho_get_snapshot(uuid, uuid) from public, anon, authenticated;
grant execute on function public.guesswho_start_round(uuid, uuid, timestamptz, text, jsonb) to service_role;
grant execute on function public.guesswho_apply_action(uuid, uuid, text, jsonb, timestamptz) to service_role;
grant execute on function public.guesswho_get_snapshot(uuid, uuid) to service_role;

commit;
