-- =====================================================================
-- SÉCURITÉ : FERMER LES FONCTIONS ET VUES INTERNES AU PUBLIC
-- =====================================================================
-- Par défaut, Supabase laisse les visiteurs non connectés appeler les
-- fonctions et lire les vues. Certaines sont réservées à l'admin, dont
-- cleanup_test_data(), qui efface TOUTES les données (outil de test).
-- Ce script retire ces droits. Aucune donnée n'est modifiée, le site public
-- et l'admin continuent de fonctionner. Relançable.
-- =====================================================================
BEGIN;

-- 1. Outils de test et de maintenance : plus appelables depuis le site
DO $$
DECLARE f RECORD;
BEGIN
  FOR f IN SELECT p.oid::regprocedure AS sig FROM pg_proc p
           WHERE p.pronamespace = 'public'::regnamespace
             AND p.proname IN ('cleanup_test_data','seed_initial_data','recalculate_all_points')
  LOOP EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f.sig); END LOOP;

  -- 2. Fonctions d'administration : utilisateurs connectés seulement
  FOR f IN SELECT p.oid::regprocedure AS sig FROM pg_proc p
           WHERE p.pronamespace = 'public'::regnamespace
             AND p.proname IN ('generate_ranking_snapshot','admin_regenerate_snapshot','compare_snapshots',
                               'get_athlete_statistics','check_data_integrity')
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f.sig);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f.sig);
  END LOOP;

  -- 3. Vues internes (dont les notes de sélection)
  FOR f IN SELECT c.relname AS sig FROM pg_class c
           WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'v'
             AND c.relname IN ('selection_eligibility_summary','athlete_ranking_details','global_statistics',
                               'ranking_by_category','ranking_live','athlete_category_info','admin_points_overview_global')
  LOOP EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon', f.sig); END LOOP;
END $$;

-- 4. Création d'un classement : contrôle du rôle dans la fonction elle-même
CREATE OR REPLACE FUNCTION fill_ranking_snapshot(p_snapshot_id UUID, p_season INT, p_until DATE, p_label TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  -- depuis le site : admin et selector uniquement (auth.uid() est vide dans l'éditeur SQL)
  IF auth.uid() IS NOT NULL AND COALESCE((SELECT role FROM profiles WHERE id = auth.uid()), '') NOT IN ('admin','selector') THEN
    RAISE EXCEPTION 'Réservé aux administrateurs.';
  END IF;
  IF p_season <> current_ranking_season() THEN
    RAISE EXCEPTION 'Le classement % ne peut plus être recalculé : la saison active est %.', p_season, current_ranking_season();
  END IF;
  IF NOT (SELECT hub_confirmed FROM ranking_season) THEN
    RAISE EXCEPTION 'La liste HUB % n''est pas encore confirmée (étape 4 du passage de saison).', p_season;
  END IF;

  INSERT INTO ranking_calculation_audit (athlete_id, snapshot_id, birth_year, last_year_pts, age_category, is_first_year,
                                         eligible_points, carryover_rate, carryover_applied, calculation_reason)
  SELECT s.athlete_id, p_snapshot_id, s.birth_year, s.last_year_pts, a.age_category, s.is_first_year,
         s.eligible_points, s.carryover_rate, s.carry_over_points, p_label || ' | HUB bonus: ' || s.hub_bonus_points
  FROM season_ranking_rows(p_season, p_until) s JOIN athletes a ON a.id = s.athlete_id;

  INSERT INTO ranking_snapshot_data (
    snapshot_id, athlete_id, athlete_name, athlete_age_category, athlete_weight_category, athlete_gender, athlete_club,
    athlete_photo_url, athlete_hub_level, current_year_points, last_year_pts, carry_over_points, hub_bonus_points,
    total_points, tournaments_count, age_category, weight_category, gender, club, last_event_date,
    best_result_rank, best_result_event, ranking_position, rank_position)
  SELECT p_snapshot_id, a.id, a.first_name || ' ' || a.last_name, a.age_category, a.weight_category, a.gender, a.club,
         a.photo_url, s.hub_level, s.current_year_points, s.last_year_pts, s.carry_over_points, s.hub_bonus_points,
         s.total_points, s.tournaments_count, a.age_category, a.weight_category, a.gender, a.club, s.last_event_date,
         s.best_result_rank, s.best_result_event, q.rk, q.rk
  FROM season_ranking_rows(p_season, p_until) s
  JOIN athletes a ON a.id = s.athlete_id
  JOIN (SELECT s2.athlete_id, RANK() OVER (PARTITION BY a2.age_category
                 ORDER BY s2.total_points DESC, a2.first_name || ' ' || a2.last_name) AS rk
        FROM season_ranking_rows(p_season, p_until) s2 JOIN athletes a2 ON a2.id = s2.athlete_id) q ON q.athlete_id = a.id;
END $$;
REVOKE ALL ON FUNCTION fill_ranking_snapshot(UUID, INT, DATE, TEXT) FROM PUBLIC, anon, authenticated;

COMMIT;

-- Contrôle : aucune ligne ne doit afficher « A FERMER »
SELECT CASE WHEN has_function_privilege('anon', p.oid, 'EXECUTE') AND p.provolatile = 'v' AND p.prorettype <> 'trigger'::regtype AND p.proname <> 'get_user_role'
            THEN 'A FERMER' WHEN has_function_privilege('anon', p.oid, 'EXECUTE') THEN 'public, lecture seule' ELSE 'fermé au public' END AS acces,
       p.oid::regprocedure::TEXT AS fonction
FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.prosecdef
ORDER BY 1, 2;
