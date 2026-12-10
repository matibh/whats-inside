-- Source copy of the Supabase migration daily_tier_pilot_and_30_second_practice.
-- Already applied to the linked project; retained here for repository traceability.

alter table public.daily_challenges
  add column if not exists time_rewards_enabled boolean not null default false;

alter table public.daily_play_sessions
  add column if not exists earned_seconds integer not null default 0,
  add column if not exists earned_canonical_ids text[] not null default array[]::text[];

alter table public.daily_play_sessions
  alter column expires_at set default (now() + interval '6 minutes');

alter table public.daily_attempts drop constraint if exists daily_attempts_elapsed_ms_check;
alter table public.daily_attempts add constraint daily_attempts_elapsed_ms_check
  check (elapsed_ms >= 0 and elapsed_ms <= 315000);

alter table public.practice_attempts drop constraint if exists practice_attempts_elapsed_ms_check;
alter table public.practice_attempts add constraint practice_attempts_elapsed_ms_check
  check (elapsed_ms >= 0 and elapsed_ms <= 30000);

create table private.ingredient_tier_definitions (
  canonical_id text primary key,
  ingredient_es text not null,
  ingredient_en text not null,
  tier text not null check (tier in ('T1','T2','T3','T4','T5')),
  reward_seconds smallint not null check (
    (tier='T1' and reward_seconds=3) or (tier='T2' and reward_seconds=5) or
    (tier='T3' and reward_seconds=6) or (tier='T4' and reward_seconds=8) or
    (tier='T5' and reward_seconds=10)
  ),
  status text not null default 'draft' check (status in ('draft','pilot','approved')),
  created_at timestamptz not null default now()
);

create table private.product_ingredient_tier_map (
  product_id text not null references public.products(id) on delete cascade,
  ingredient_index smallint not null check (ingredient_index >= 0 and ingredient_index < 80),
  canonical_id text not null references private.ingredient_tier_definitions(canonical_id),
  primary key (product_id,ingredient_index),
  unique (product_id,canonical_id)
);

alter table private.ingredient_tier_definitions enable row level security;
alter table private.product_ingredient_tier_map enable row level security;
revoke all on private.ingredient_tier_definitions from anon,authenticated;
revoke all on private.product_ingredient_tier_map from anon,authenticated;
grant all on private.ingredient_tier_definitions to service_role;
grant all on private.product_ingredient_tier_map to service_role;

insert into private.ingredient_tier_definitions
  (canonical_id,ingredient_es,ingredient_en,tier,reward_seconds,status)
values
('candidate-aceite-de-girasol-sunflower-oil','aceite de girasol','sunflower oil','T1',3,'pilot'),
('candidate-acido-citrico-citric-acid','ácido cítrico','citric acid','T2',5,'pilot'),
('candidate-acido-fosforico-phosphoric-acid','ácido fosfórico','phosphoric acid','T3',6,'pilot'),
('candidate-acido-lactico-lactic-acid','ácido láctico','lactic acid','T3',6,'pilot'),
('candidate-agua-water','agua','water','T1',3,'pilot'),
('candidate-almidon-modificado-modified-starch','almidón modificado','modified starch','T3',6,'pilot'),
('candidate-aromatizante-flavouring','aromatizante','flavouring','T2',5,'pilot'),
('candidate-azucar-sugar','azúcar','sugar','T1',3,'pilot'),
('candidate-betacaroteno-beta-carotene-03fcd1b4','betacaroteno','beta-carotene','T3',6,'pilot'),
('candidate-bha-bha','BHA','BHA','T4',8,'pilot'),
('candidate-edta-calcio-disodico-calcium-disodium-edta','EDTA calcio disódico','calcium disodium EDTA','T5',10,'pilot'),
('candidate-goma-guar-guar-gum','goma guar','guar gum','T4',8,'pilot'),
('candidate-goma-xantica-xanthan-gum','goma xántica','xanthan gum','T3',6,'pilot'),
('candidate-huevo-pasteurizado-pasteurized-egg','huevo pasteurizado','pasteurized egg','T1',3,'pilot'),
('candidate-jugo-concentrado-de-limon-concentrated-lemon-juice','jugo concentrado de limón','concentrated lemon juice','T2',5,'pilot'),
('candidate-propil-galato-propyl-gallate','propil galato','propyl gallate','T5',10,'pilot'),
('candidate-sal-salt','sal','salt','T1',3,'pilot'),
('candidate-sorbato-de-potasio-potassium-sorbate','sorbato de potasio','potassium sorbate','T4',8,'pilot'),
('candidate-tomate-tomato','tomate','tomato','T1',3,'pilot'),
('candidate-vinagre-de-alcohol-alcohol-vinegar','vinagre de alcohol','alcohol vinegar','T1',3,'pilot');

insert into private.product_ingredient_tier_map(product_id,ingredient_index,canonical_id)
values
('marolio-tomate-triturado-910g-ar',0,'candidate-tomate-tomato'),
('marolio-tomate-triturado-910g-ar',1,'candidate-acido-citrico-citric-acid'),
('natura-mayonesa-237g-ar',0,'candidate-agua-water'),
('natura-mayonesa-237g-ar',1,'candidate-aceite-de-girasol-sunflower-oil'),
('natura-mayonesa-237g-ar',2,'candidate-huevo-pasteurizado-pasteurized-egg'),
('natura-mayonesa-237g-ar',3,'candidate-almidon-modificado-modified-starch'),
('natura-mayonesa-237g-ar',4,'candidate-azucar-sugar'),
('natura-mayonesa-237g-ar',5,'candidate-vinagre-de-alcohol-alcohol-vinegar'),
('natura-mayonesa-237g-ar',6,'candidate-sal-salt'),
('natura-mayonesa-237g-ar',7,'candidate-jugo-concentrado-de-limon-concentrated-lemon-juice'),
('natura-mayonesa-237g-ar',8,'candidate-acido-fosforico-phosphoric-acid'),
('natura-mayonesa-237g-ar',9,'candidate-acido-lactico-lactic-acid'),
('natura-mayonesa-237g-ar',10,'candidate-goma-guar-guar-gum'),
('natura-mayonesa-237g-ar',11,'candidate-goma-xantica-xanthan-gum'),
('natura-mayonesa-237g-ar',12,'candidate-sorbato-de-potasio-potassium-sorbate'),
('natura-mayonesa-237g-ar',13,'candidate-aromatizante-flavouring'),
('natura-mayonesa-237g-ar',14,'candidate-edta-calcio-disodico-calcium-disodium-edta'),
('natura-mayonesa-237g-ar',15,'candidate-bha-bha'),
('natura-mayonesa-237g-ar',16,'candidate-propil-galato-propyl-gallate'),
('natura-mayonesa-237g-ar',17,'candidate-acido-citrico-citric-acid'),
('natura-mayonesa-237g-ar',18,'candidate-betacaroteno-beta-carotene-03fcd1b4');

CREATE OR REPLACE FUNCTION private.consume_game_answer_check(p_mode text, p_session_id uuid, p_user_id uuid, p_product_id text, p_answers text[])
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
declare
  v_product_id text;
  v_count integer;
  v_previous text[];
  v_started_at timestamptz;
  v_elapsed_ms integer;
  v_allowed_count integer;
  v_earned_seconds integer := 0;
  v_time_rewards_enabled boolean := false;
begin
  if p_answers is null or cardinality(p_answers) < 1 or cardinality(p_answers) > 80 then
    raise exception 'Invalid answer list';
  end if;

  if exists (
    select 1 from unnest(p_answers) a
    where a is null or length(a) = 0 or length(a) > 100
  ) then
    raise exception 'Invalid answer value';
  end if;

  if p_mode = 'daily' then
    select dc.product_id, s.started_at, s.earned_seconds, dc.time_rewards_enabled
      into v_product_id, v_started_at, v_earned_seconds, v_time_rewards_enabled
    from public.daily_play_sessions s
    join public.daily_challenges dc on dc.id = s.challenge_id
    where s.id = p_session_id
      and s.user_id = p_user_id
      and s.consumed_at is null
      and s.expires_at > clock_timestamp()
      and dc.status = 'published'
      and clock_timestamp() <= s.started_at + interval '15 seconds'
        + case when dc.time_rewards_enabled
          then coalesce(s.earned_seconds,0) * interval '1 second'
          else interval '0 seconds' end
    for update of s;
    if not found then
      raise exception 'Daily session is invalid, expired, consumed, or out of time';
    end if;
  elsif p_mode = 'practice' then
    select sp.product_id
      into v_product_id
    from public.practice_play_sessions s
    join public.practice_play_session_products sp on sp.session_id = s.id
    where s.id = p_session_id
      and s.user_id = p_user_id
      and sp.product_id = p_product_id
      and sp.submitted_at is null
      and sp.round_started_at is not null
      and s.completed_at is null
      and coalesce(s.stop_requested, false) = false
      and s.expires_at > clock_timestamp()
      and clock_timestamp() <= sp.round_started_at + interval '30 seconds'
    for update of s, sp;
    if not found then
      raise exception 'Practice round is invalid, expired, submitted, or out of time';
    end if;
  else
    raise exception 'Invalid game mode';
  end if;

  insert into private.game_answer_check_counters(
    session_id, product_id, check_count, submitted_answers, updated_at
  )
  values (p_session_id, v_product_id, 1, '{}', clock_timestamp())
  on conflict (session_id, product_id) do nothing;

  select submitted_answers
    into v_previous
  from private.game_answer_check_counters
  where session_id = p_session_id
    and product_id = v_product_id
  for update;

  if cardinality(v_previous) > cardinality(p_answers)
     or (cardinality(v_previous) > 0
         and p_answers[1:cardinality(v_previous)] is distinct from v_previous) then
    raise exception 'Answer history must be append-only';
  end if;

  v_count := cardinality(p_answers);

  if p_mode = 'daily' then
    if v_count > 30 then
      raise exception 'Daily answer check limit reached';
    end if;
    v_elapsed_ms := greatest(0, floor(extract(epoch from (clock_timestamp() - v_started_at)) * 1000)::integer);
    v_allowed_count := least(30, floor(v_elapsed_ms / 100.0)::integer + 1);
    if v_count > v_allowed_count then
      raise exception 'Daily answer check rate limit reached';
    end if;
  end if;

  update private.game_answer_check_counters
  set check_count = v_count,
      submitted_answers = p_answers,
      updated_at = clock_timestamp()
  where session_id = p_session_id
    and product_id = v_product_id;

  return v_count;
end;
$function$

CREATE OR REPLACE FUNCTION private.normalize_ingredient_answer(p_value text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE STRICT
 SET search_path TO ''
AS $function$
  select pg_catalog.btrim(
    pg_catalog.regexp_replace(
      pg_catalog.regexp_replace(
        pg_catalog.translate(pg_catalog.lower(p_value), 'áéíóúüñ', 'aeiouun'),
        '[^a-z0-9[:space:]-]', '', 'g'
      ),
      '[[:space:]]+', ' ', 'g'
    )
  );
$function$

CREATE OR REPLACE FUNCTION public.complete_daily_attempt(p_session_id uuid, p_user_id uuid, p_elapsed_ms integer, p_score integer, p_correct_count integer, p_total_ingredients integer, p_submitted_answers text[], p_max_combo integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_challenge_id uuid;
  v_challenge_date date;
  v_product_id text;
  v_started_at timestamptz;
  v_elapsed_ms integer;
  v_now timestamptz;
  v_attempt public.daily_attempts%rowtype;
  v_category text;
  v_progression jsonb;
  v_earned_seconds integer;
  v_time_rewards_enabled boolean;
  v_max_elapsed_ms integer;
begin
  if p_elapsed_ms < 0 or p_score < 0 or p_correct_count < 0
    or p_total_ingredients < p_correct_count or p_max_combo < 0 or p_max_combo > 80 then
    raise exception 'Invalid Daily result';
  end if;

  select s.challenge_id,dc.challenge_date,dc.product_id,s.started_at,
         coalesce(s.earned_seconds,0),dc.time_rewards_enabled
    into v_challenge_id,v_challenge_date,v_product_id,v_started_at,
         v_earned_seconds,v_time_rewards_enabled
  from public.daily_play_sessions s
  join public.daily_challenges dc on dc.id=s.challenge_id
  where s.id=p_session_id and s.user_id=p_user_id and s.consumed_at is null
    and s.expires_at>pg_catalog.clock_timestamp() and dc.status='published'
  for update of s;

  if not found then
    raise exception 'Daily session invalid, expired, or already consumed';
  end if;

  v_max_elapsed_ms := 15000
    + case when v_time_rewards_enabled then v_earned_seconds * 1000 else 0 end;
  if p_elapsed_ms > v_max_elapsed_ms then
    raise exception 'Daily result exceeds the server-validated time allowance';
  end if;

  -- The authenticated Edge Function measures p_elapsed_ms at submission time.
  -- The allowed duration is derived only from time rewards persisted by validation.
  v_now:=pg_catalog.clock_timestamp();
  v_elapsed_ms:=p_elapsed_ms;

  update public.daily_play_sessions set consumed_at=v_now
  where id=p_session_id and user_id=p_user_id and consumed_at is null;
  if not found then raise exception 'Daily session already consumed'; end if;

  insert into public.daily_attempts(challenge_id,user_id,elapsed_ms,score,correct_count,total_ingredients,submitted_answers,max_combo)
  values(v_challenge_id,p_user_id,v_elapsed_ms,p_score,p_correct_count,p_total_ingredients,
    coalesce(p_submitted_answers,array[]::text[]),p_max_combo)
  returning * into v_attempt;

  perform public.record_daily_stats(p_user_id,v_challenge_date,p_score,p_correct_count,p_total_ingredients);
  select p.category into v_category from public.products p where p.id=v_product_id;
  if v_category is not null then
    perform public.record_ingredient_mastery(p_user_id,v_category,p_correct_count,p_total_ingredients);
  end if;

  v_progression:=private.apply_player_xp(p_user_id,'daily_completion',v_attempt.id,50);

  return pg_catalog.jsonb_build_object(
    'attempt',pg_catalog.jsonb_build_object('id',v_attempt.id,'score',v_attempt.score,
      'correct_count',v_attempt.correct_count,'total_ingredients',v_attempt.total_ingredients,
      'elapsed_ms',v_attempt.elapsed_ms,'submitted_at',v_attempt.submitted_at),
    'time_bonus_seconds',v_earned_seconds,
    'unlocked','[]'::jsonb,'progression',v_progression
  );
end
$function$

CREATE OR REPLACE FUNCTION public.complete_practice_round(p_session_id uuid, p_user_id uuid, p_product_id text, p_market text, p_score integer, p_correct_count integer, p_total_ingredients integer, p_elapsed_ms integer, p_max_combo integer, p_is_skipped boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_session public.practice_play_sessions%rowtype;
  v_attempt_id uuid;
  v_category text;
  v_submitted integer;
  v_total integer;
  v_completed integer;
  v_round_order smallint;
  v_round_started_at timestamptz;
  v_now timestamptz;
  v_elapsed_ms integer;
  v_next_round_started_at timestamptz;
  v_xp jsonb;
  v_bonus jsonb:=pg_catalog.jsonb_build_object('xp_awarded',0);
  v_session_completed boolean:=false;
  v_session_closed boolean:=false;
  v_product_xp integer:=0;
  v_has_timely_answer_snapshot boolean:=false;
begin
  if p_score<0 or p_correct_count<0 or p_total_ingredients<p_correct_count
    or p_elapsed_ms<0 or p_max_combo<0 or p_max_combo>80 then
    raise exception 'Invalid practice result';
  end if;

  select * into v_session
  from public.practice_play_sessions
  where id=p_session_id and user_id=p_user_id
    and expires_at>pg_catalog.clock_timestamp() and completed_at is null
  for update;

  if not found then raise exception 'Practice session invalid, expired, or already completed'; end if;

  select round_order,round_started_at
    into v_round_order,v_round_started_at
  from public.practice_play_session_products
  where session_id=p_session_id and product_id=p_product_id and submitted_at is null
  for update;

  if not found then raise exception 'Practice product invalid or already submitted'; end if;
  if v_round_order is null or v_round_started_at is null then
    raise exception 'Practice round has not started';
  end if;

  v_now:=pg_catalog.clock_timestamp();
  v_elapsed_ms:=floor(extract(epoch from (v_now-v_round_started_at))*1000)::integer;
  if v_elapsed_ms<0 then raise exception 'Practice round has not started'; end if;

  if v_now > v_round_started_at + interval '30 seconds'
    and not coalesce(p_is_skipped,false) then
    select exists(
      select 1
      from private.game_answer_check_counters c
      where c.session_id=p_session_id
        and c.product_id=p_product_id
        and c.updated_at <= v_round_started_at + interval '30 seconds'
    ) into v_has_timely_answer_snapshot;

    if (p_score>0 or p_correct_count>0 or p_max_combo>0)
      and not v_has_timely_answer_snapshot then
      raise exception 'Practice round time expired without a timely validated answer';
    end if;
  end if;

  if coalesce(p_is_skipped,false) and v_now > v_round_started_at + interval '30 seconds' then
    p_score:=0;
    p_correct_count:=0;
    p_max_combo:=0;
  end if;

  update public.practice_play_session_products
  set submitted_at=v_now,was_skipped=coalesce(p_is_skipped,false)
  where session_id=p_session_id and product_id=p_product_id and submitted_at is null;
  if not found then raise exception 'Practice product invalid or already submitted'; end if;

  insert into public.practice_attempts(user_id,product_id,market,score,correct_count,total_ingredients,elapsed_ms,max_combo,was_skipped)
  values(p_user_id,p_product_id,p_market,p_score,p_correct_count,p_total_ingredients,
    least(v_elapsed_ms,30000),case when coalesce(p_is_skipped,false) then 0 else p_max_combo end,
    coalesce(p_is_skipped,false))
  returning id into v_attempt_id;

  select category into v_category from public.products where id=p_product_id;
  if v_category is not null and not coalesce(p_is_skipped,false) then
    perform public.record_ingredient_mastery(p_user_id,v_category,p_correct_count,p_total_ingredients);
  end if;

  if not coalesce(p_is_skipped,false) then
    v_product_xp:=10;
    v_xp:=private.apply_player_xp(p_user_id,'practice_product',v_attempt_id,10);
  else
    insert into public.user_stats(user_id,xp_total,level)
    values(p_user_id,0,1) on conflict(user_id) do nothing;
    select pg_catalog.jsonb_build_object('xp_awarded',0,'xp_total',xp_total,'level',level)
      into v_xp from public.user_stats where user_id=p_user_id;
  end if;

  select count(*) filter(where submitted_at is not null),
         count(*) filter(where submitted_at is not null and not was_skipped),
         count(*)
    into v_submitted,v_completed,v_total
  from public.practice_play_session_products where session_id=p_session_id;

  if v_total=10 and v_submitted=10 then
    update public.practice_play_sessions
    set completed_at=v_now,full_completion=(v_completed=10)
    where id=p_session_id and completed_at is null;

    if found then
      v_session_completed:=true;
      v_session_closed:=true;
      if v_completed=10 then
        v_bonus:=private.apply_player_xp(p_user_id,'practice_session_bonus',p_session_id,20);
        v_xp:=pg_catalog.jsonb_build_object(
          'xp_awarded',coalesce((v_xp->>'xp_awarded')::integer,0)+coalesce((v_bonus->>'xp_awarded')::integer,0),
          'xp_total',v_bonus->'xp_total','level',v_bonus->'level');
      end if;
    end if;
  elsif v_session.stop_requested then
    update public.practice_play_sessions
    set completed_at=v_now,full_completion=false
    where id=p_session_id and completed_at is null;
    v_session_closed:=found;
  else
    update public.practice_play_session_products
    set round_started_at=v_now
    where session_id=p_session_id and round_order=v_round_order+1
      and submitted_at is null and round_started_at is null
    returning round_started_at into v_next_round_started_at;
  end if;

  return pg_catalog.jsonb_build_object(
    'attempt_id',v_attempt_id,
    'progression',v_xp,
    'product_xp',v_product_xp,
    'session_bonus_xp',case when v_session_completed and v_completed=10 then 20 else 0 end,
    'session_completed',v_session_completed,
    'session_closed',v_session_closed,
    'next_round_started_at',v_next_round_started_at,
    'products_completed',v_completed,
    'products_submitted',v_submitted,
    'products_total',v_total,
    'was_skipped',coalesce(p_is_skipped,false),
    'unlocked','[]'::jsonb
  );
end
$function$

CREATE OR REPLACE FUNCTION public.validate_game_answer_check(p_mode text, p_session_id uuid, p_user_id uuid, p_product_id text, p_answers text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_product_id text;
  v_challenge_id uuid;
  v_ingredients jsonb;
  v_started_at timestamptz;
  v_earned_seconds integer := 0;
  v_existing_canonical_ids text[] := array[]::text[];
  v_new_canonical_ids text[] := array[]::text[];
  v_time_bonus_seconds integer := 0;
  v_time_rewards_enabled boolean := false;
  v_new_rewards jsonb := '[]'::jsonb;
  v_deadline_at timestamptz;
  v_remaining_ms integer;
  v_now timestamptz;
begin
  if p_mode not in ('daily','practice')
     or p_answers is null
     or cardinality(p_answers) < 1
     or cardinality(p_answers) > 80
     or exists(select 1 from unnest(p_answers) a where a is null or length(a)=0 or length(a)>100) then
    raise exception 'Invalid answer check request';
  end if;

  if p_mode='daily' then
    select dc.id,dc.product_id,s.started_at,coalesce(s.earned_seconds,0),
           coalesce(s.earned_canonical_ids,array[]::text[]),dc.time_rewards_enabled
      into v_challenge_id,v_product_id,v_started_at,v_earned_seconds,
           v_existing_canonical_ids,v_time_rewards_enabled
    from public.daily_play_sessions s
    join public.daily_challenges dc on dc.id=s.challenge_id
    where s.id=p_session_id
      and s.user_id=p_user_id
      and s.consumed_at is null
      and s.expires_at>pg_catalog.clock_timestamp()
      and dc.status='published'
      and s.started_at is not null
      and pg_catalog.clock_timestamp() <= s.started_at + interval '15 seconds'
        + case when dc.time_rewards_enabled
          then coalesce(s.earned_seconds,0) * interval '1 second'
          else interval '0 seconds' end
    for update of s;

    if not found then
      raise exception 'Daily session is invalid, expired, consumed, or out of time';
    end if;

    perform private.consume_game_answer_check(p_mode,p_session_id,p_user_id,null,p_answers);

    select a.ingredients into v_ingredients
    from private.daily_challenge_answers a
    where a.challenge_id=v_challenge_id;

  elsif p_mode='practice' then
    select sp.product_id
      into v_product_id
    from public.practice_play_sessions s
    join public.practice_play_session_products sp on sp.session_id=s.id
    where s.id=p_session_id
      and s.user_id=p_user_id
      and sp.product_id=p_product_id
      and sp.submitted_at is null
      and sp.round_started_at is not null
      and s.completed_at is null
      and coalesce(s.stop_requested,false)=false
      and s.expires_at>pg_catalog.clock_timestamp()
      and pg_catalog.clock_timestamp()<=sp.round_started_at+interval '30 seconds'
    for update of s,sp;

    if not found then
      raise exception 'Practice round is invalid, expired, submitted, or out of time';
    end if;

    perform private.consume_game_answer_check(p_mode,p_session_id,p_user_id,p_product_id,p_answers);

    select a.ingredients into v_ingredients
    from private.product_answers a
    where a.product_id=v_product_id;
  end if;

  if v_ingredients is null or pg_catalog.jsonb_typeof(v_ingredients)<>'array'
     or pg_catalog.jsonb_array_length(v_ingredients)=0 then
    raise exception 'Answer key unavailable';
  end if;

  if p_mode='daily' and v_time_rewards_enabled then
    with candidate_rewards as (
      select distinct on (mapped.canonical_id)
        mapped.canonical_id,
        definition.tier,
        definition.reward_seconds,
        submitted.answer_order
      from unnest(p_answers) with ordinality as submitted(answer,answer_order)
      cross join lateral (
        select (ingredient.ordinality - 1)::smallint as ingredient_index
        from jsonb_array_elements(v_ingredients) with ordinality as ingredient(value,ordinality)
        where
          private.normalize_ingredient_answer(ingredient.value->>'es') =
            private.normalize_ingredient_answer(submitted.answer)
          or private.normalize_ingredient_answer(ingredient.value->>'en') =
            private.normalize_ingredient_answer(submitted.answer)
          or exists (
            select 1
            from jsonb_array_elements_text(
              coalesce(ingredient.value->'aliases','[]'::jsonb)
            ) as alias(value)
            where private.normalize_ingredient_answer(alias.value) =
              private.normalize_ingredient_answer(submitted.answer)
          )
        order by ingredient.ordinality
        limit 1
      ) matched_ingredient
      join private.product_ingredient_tier_map mapped
        on mapped.product_id = v_product_id
       and mapped.ingredient_index = matched_ingredient.ingredient_index
      join private.ingredient_tier_definitions definition
        on definition.canonical_id = mapped.canonical_id
       and definition.status in ('pilot','approved')
      where not (mapped.canonical_id = any(v_existing_canonical_ids))
      order by mapped.canonical_id,submitted.answer_order
    )
    select
      coalesce(array_agg(canonical_id order by canonical_id),array[]::text[]),
      coalesce(sum(reward_seconds),0)::integer,
      coalesce(
        jsonb_agg(
          jsonb_build_object(
            'canonical_id',canonical_id,
            'tier',tier,
            'reward_seconds',reward_seconds
          ) order by answer_order
        ),
        '[]'::jsonb
      )
    into v_new_canonical_ids,v_time_bonus_seconds,v_new_rewards
    from candidate_rewards;

    if v_time_bonus_seconds > 0 then
      update public.daily_play_sessions
      set earned_seconds = earned_seconds + v_time_bonus_seconds,
          earned_canonical_ids = array(
            select distinct ids.canonical_id
            from unnest(
              coalesce(earned_canonical_ids,array[]::text[]) || v_new_canonical_ids
            ) as ids(canonical_id)
            order by ids.canonical_id
          )
      where id = p_session_id
      returning earned_seconds into v_earned_seconds;
    end if;

    v_deadline_at := v_started_at + interval '15 seconds'
      + v_earned_seconds * interval '1 second';
    v_now := pg_catalog.clock_timestamp();
    v_remaining_ms := greatest(
      0,
      floor(extract(epoch from (v_deadline_at - v_now)) * 1000)::integer
    );

    return pg_catalog.jsonb_build_object(
      'product_id',v_product_id,
      'ingredients',v_ingredients,
      'earned_seconds',v_earned_seconds,
      'time_bonus_seconds',v_time_bonus_seconds,
      'new_rewards',v_new_rewards,
      'deadline_at',v_deadline_at,
      'remaining_ms',v_remaining_ms
    );
  end if;

  return pg_catalog.jsonb_build_object(
    'product_id',v_product_id,
    'ingredients',v_ingredients,
    'earned_seconds',0,
    'time_bonus_seconds',0,
    'new_rewards','[]'::jsonb
  );
end;
$function$

revoke all on function private.normalize_ingredient_answer(text) from public,anon,authenticated;
grant execute on function private.normalize_ingredient_answer(text) to service_role;

comment on table private.ingredient_tier_definitions is
  'Global canonical ingredient rarity/reward definitions. Pilot assignments are marked pilot; editorial approval is independent.';
comment on table private.product_ingredient_tier_map is
  'Maps ordered product answer-key ingredient indices to global canonical ingredient IDs.';
