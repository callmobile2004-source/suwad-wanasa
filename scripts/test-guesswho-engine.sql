-- Read-only smoke checks for the authoritative Guess Who engine.
DO $$
DECLARE
  v_rls boolean;
  v_policy_count integer;
  v_identity_count integer;
  v_function_count integer;
  v_function record;
BEGIN
  SELECT c.relrowsecurity
  INTO v_rls
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname = 'guesswho_identity_catalog';

  IF COALESCE(v_rls, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'FAIL: guesswho_identity_catalog must have RLS enabled';
  END IF;

  SELECT count(*)
  INTO v_policy_count
  FROM pg_catalog.pg_policies p
  WHERE p.schemaname = 'public'
    AND p.tablename = 'guesswho_identity_catalog'
    AND (
      'anon' = ANY (p.roles)
      OR 'authenticated' = ANY (p.roles)
      OR 'public' = ANY (p.roles)
    );

  IF v_policy_count <> 0 THEN
    RAISE EXCEPTION 'FAIL: identity catalog must not have client-facing policies';
  END IF;

  IF has_table_privilege('anon', 'public.guesswho_identity_catalog', 'SELECT')
     OR has_table_privilege('authenticated', 'public.guesswho_identity_catalog', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL: client roles must not read the server identity catalog directly';
  END IF;

  IF NOT has_table_privilege('service_role', 'public.guesswho_identity_catalog', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL: service_role requires catalog SELECT';
  END IF;

  IF has_table_privilege('anon', 'public.game_room_private_state', 'SELECT')
     OR has_table_privilege('authenticated', 'public.game_room_private_state', 'SELECT')
     OR has_table_privilege('anon', 'public.game_room_player_private_state', 'SELECT')
     OR has_table_privilege('authenticated', 'public.game_room_player_private_state', 'SELECT') THEN
    RAISE EXCEPTION 'FAIL: client roles must not read private room state tables';
  END IF;

  SELECT count(*) INTO v_function_count
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND (
      (p.proname = 'guesswho_start_round'
       AND pg_catalog.pg_get_function_identity_arguments(p.oid) = 'p_room_id uuid, p_actor_id uuid, p_expected_updated_at timestamp with time zone, p_category text, p_assignments jsonb')
      OR
      (p.proname = 'guesswho_apply_action'
       AND pg_catalog.pg_get_function_identity_arguments(p.oid) = 'p_room_id uuid, p_actor_id uuid, p_action text, p_payload jsonb, p_expected_updated_at timestamp with time zone')
      OR
      (p.proname = 'guesswho_get_snapshot'
       AND pg_catalog.pg_get_function_identity_arguments(p.oid) = 'p_room_id uuid, p_actor_id uuid')
    );

  IF v_function_count <> 3 THEN
    RAISE EXCEPTION 'FAIL: expected all 3 Guess Who engine functions; found %', v_function_count;
  END IF;

  FOR v_function IN
    SELECT
      p.oid,
      p.proname,
      p.prosecdef,
      p.proconfig
    FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        'guesswho_start_round',
        'guesswho_apply_action',
        'guesswho_get_snapshot'
      )
  LOOP
    IF v_function.prosecdef IS NOT TRUE THEN
      RAISE EXCEPTION 'FAIL: % must be SECURITY DEFINER', v_function.proname;
    END IF;

    IF NOT COALESCE(v_function.proconfig @> ARRAY['search_path=""'], false) THEN
      RAISE EXCEPTION 'FAIL: % must pin an empty search_path', v_function.proname;
    END IF;

    IF has_function_privilege('anon', v_function.oid, 'EXECUTE')
       OR has_function_privilege('authenticated', v_function.oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL: client roles must not execute % directly', v_function.proname;
    END IF;

    IF NOT has_function_privilege('service_role', v_function.oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL: service_role must execute %', v_function.proname;
    END IF;
  END LOOP;

  SELECT count(*)
  INTO v_identity_count
  FROM public.guesswho_identity_catalog
  WHERE is_active = true;

  IF v_identity_count < 100 THEN
    RAISE EXCEPTION 'FAIL: starter identity catalog is unexpectedly small (% rows)', v_identity_count;
  END IF;

  RAISE NOTICE 'PASS: Guess Who security smoke checks passed; % active identities are available.', v_identity_count;
END;
$$;

SELECT category, count(*) AS active_identities
FROM public.guesswho_identity_catalog
WHERE is_active = true
GROUP BY category
ORDER BY category;
