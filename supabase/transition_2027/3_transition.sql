-- =====================================================================
-- PASSAGE 2027 — ÉTAPE 3 : TRANSITION
-- =====================================================================
-- Prérequis : sauvegarde du jour (étape 1) et classement de décembre 2026.
-- Tout se fait en une fois : à la moindre erreur, rien n'est modifié.
--
-- Ce que fait le script :
--   1. la saison devient un réglage (plus d'années écrites dans le code)
--   2. athletes.last_year_pts = points gagnés en tournoi en 2026
--   3. catégories d'âge 2027
--   4. top 8 / 10 / 12 résultats comptés dès 2027 (Cadet / Junior / Senior)
--   5. bloque les classements 2027 tant que la liste HUB 2027 n'est pas
--      confirmée (étape 4)
-- Aucun résultat, aucune compétition et aucun classement publié n'est touché.
-- Relançable : le résultat reste le même.
-- =====================================================================
BEGIN;

-- ---------- Contrôles avant de commencer ----------
DO $$
DECLARE v_deja BOOLEAN := false;
BEGIN
  IF to_regclass('public.ranking_season') IS NOT NULL THEN
    EXECUTE 'SELECT current_season >= 2027 FROM public.ranking_season' INTO v_deja;
  END IF;
  IF COALESCE(v_deja, false) THEN RETURN; END IF;

  IF to_regclass('sauvegarde.lots') IS NULL THEN
    RAISE EXCEPTION 'STOP : aucune sauvegarde trouvée. Lance d''abord 1_sauvegarde.sql. Rien n''a été modifié.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM sauvegarde.lots WHERE cree_le > now() - INTERVAL '24 hours') THEN
    RAISE EXCEPTION 'STOP : la dernière sauvegarde a plus de 24 h. Relance 1_sauvegarde.sql. Rien n''a été modifié.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM ranking_snapshots s JOIN ranking_snapshot_data d ON d.snapshot_id = s.id
    WHERE s.snapshot_year = 2026 AND s.snapshot_month = 12) THEN
    RAISE EXCEPTION 'STOP : le classement de décembre 2026 n''existe pas encore. Crée-le dans l''admin. Rien n''a été modifié.';
  END IF;
END $$;

-- ---------- 1. Réglages de saison ----------
CREATE TABLE IF NOT EXISTS ranking_season (
  id BOOLEAN PRIMARY KEY DEFAULT true CHECK (id),
  current_season INT NOT NULL,
  hub_confirmed BOOLEAN NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS ranking_season_rules (
  season INT NOT NULL,
  age_category TEXT NOT NULL,
  max_results INT NOT NULL CHECK (max_results > 0),
  PRIMARY KEY (season, age_category)
);
ALTER TABLE ranking_season ENABLE ROW LEVEL SECURITY;
ALTER TABLE ranking_season_rules ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ranking_season_read ON ranking_season;
CREATE POLICY ranking_season_read ON ranking_season FOR SELECT USING (true);
DROP POLICY IF EXISTS ranking_season_rules_read ON ranking_season_rules;
CREATE POLICY ranking_season_rules_read ON ranking_season_rules FOR SELECT USING (true);

INSERT INTO ranking_season_rules VALUES (2027,'Cadet',8),(2027,'Junior',10),(2027,'Senior',12)
ON CONFLICT DO NOTHING;

INSERT INTO ranking_season (id, current_season, hub_confirmed) VALUES (true, 2027, false)
ON CONFLICT (id) DO UPDATE
SET hub_confirmed = ranking_season.hub_confirmed AND ranking_season.current_season = 2027,
    current_season = 2027;

CREATE OR REPLACE FUNCTION current_ranking_season() RETURNS INT
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT current_season FROM ranking_season
$$;

-- ---------- 2. Catégories d'âge selon la saison ----------
-- 2026 : Cadet 2012-2014, Junior 2009-2011, Senior <= 2008
-- 2027 : Cadet 2013-2015, Junior 2010-2012, Senior <= 2009
CREATE OR REPLACE FUNCTION age_category_for_season(p_birth_year INT, p_season INT) RETURNS TEXT
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    WHEN p_birth_year BETWEEN p_season - 14 AND p_season - 12 THEN 'Cadet'
    WHEN p_birth_year BETWEEN p_season - 17 AND p_season - 15 THEN 'Junior'
    WHEN p_birth_year <= p_season - 18 THEN 'Senior'
    ELSE 'Unknown' END
$$;

CREATE OR REPLACE FUNCTION compute_age_category(p_birth_year INT) RETURNS TEXT
LANGUAGE plpgsql STABLE SET search_path = public AS $$
BEGIN
  RETURN age_category_for_season(p_birth_year, current_ranking_season());
END $$;

CREATE OR REPLACE FUNCTION is_first_year_in_category(p_birth_year INT, p_age_category TEXT) RETURNS BOOLEAN
LANGUAGE plpgsql STABLE SET search_path = public AS $$
DECLARE v_age INT := current_ranking_season() - p_birth_year;
BEGIN
  RETURN COALESCE((p_age_category = 'Cadet'  AND v_age = 12)
               OR (p_age_category = 'Junior' AND v_age = 15)
               OR (p_age_category = 'Senior' AND v_age = 18), false);
END $$;

-- ---------- 3. Quels résultats comptent (top 8 / 10 / 12) ----------
-- Saison sans ligne dans ranking_season_rules (2026 et avant) = tout compte.
CREATE OR REPLACE FUNCTION season_result_counting(p_season INT, p_until DATE)
RETURNS TABLE (result_id UUID, athlete_id UUID, event_id UUID, points NUMERIC, coefficient NUMERIC, is_counted BOOLEAN)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT x.id, x.athlete_id, x.event_id, x.points_earned, x.coefficient,
         (x.max_results IS NULL OR x.rn <= x.max_results)
  FROM (
    SELECT r.id, r.athlete_id, r.event_id, r.points_earned, e.coefficient, sr.max_results,
           ROW_NUMBER() OVER (PARTITION BY r.athlete_id
                              ORDER BY r.points_earned DESC, e.event_date, r.id) AS rn
    FROM results r
    JOIN events e ON e.id = r.event_id
    JOIN athletes a ON a.id = r.athlete_id
    LEFT JOIN ranking_season_rules sr
      ON sr.season = p_season
     AND sr.age_category = age_category_for_season(EXTRACT(YEAR FROM a.date_of_birth)::INT, p_season)
    WHERE EXTRACT(YEAR FROM e.event_date) = p_season
      AND e.event_date <= p_until
      AND r.points_earned IS NOT NULL
  ) x
$$;
REVOKE ALL ON FUNCTION season_result_counting(INT, DATE) FROM PUBLIC, anon, authenticated;

-- ---------- 4. Report des points et nouvelles catégories ----------
UPDATE athletes a
SET last_year_pts = COALESCE((SELECT SUM(c.points) FROM season_result_counting(2026, DATE '2026-12-31') c
                              WHERE c.athlete_id = a.id AND c.is_counted), 0),
    age_category = CASE WHEN a.date_of_birth IS NULL THEN a.age_category
                        ELSE compute_age_category(EXTRACT(YEAR FROM a.date_of_birth)::INT) END;

-- ---------- 5. Calcul du classement ----------
CREATE OR REPLACE FUNCTION season_ranking_rows(p_season INT, p_until DATE)
RETURNS TABLE (athlete_id UUID, birth_year INT, is_first_year BOOLEAN, eligible_points NUMERIC, carryover_rate NUMERIC,
               hub_level TEXT, last_year_pts NUMERIC, current_year_points NUMERIC, carry_over_points NUMERIC,
               hub_bonus_points NUMERIC, total_points NUMERIC, tournaments_count INT, last_event_date DATE,
               best_result_rank INT, best_result_event TEXT)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  WITH c AS (
    SELECT s.*, r.final_rank, e.event_date, e.name AS event_name
    FROM season_result_counting(p_season, p_until) s
    JOIN results r ON r.id = s.result_id JOIN events e ON e.id = s.event_id
  ), g AS (
    SELECT c.athlete_id,
           SUM(c.points) FILTER (WHERE c.is_counted) AS pts,
           SUM(c.points) FILTER (WHERE c.coefficient >= 2) AS elig,   -- condition des 5 points : tous les résultats
           COUNT(DISTINCT c.event_id)::INT AS nb, MAX(c.event_date) AS last_date, MIN(c.final_rank) AS best_rank,
           (ARRAY_AGG(c.event_name ORDER BY c.final_rank, c.event_date))[1] AS best_event
    FROM c GROUP BY c.athlete_id
  ), b AS (
    SELECT a.id, EXTRACT(YEAR FROM a.date_of_birth)::INT AS by_, COALESCE(a.last_year_pts,0) AS lyp,
           is_first_year_in_category(EXTRACT(YEAR FROM a.date_of_birth)::INT, a.age_category) AS fy,
           CASE WHEN a.hub_level IS NULL OR a.hub_level IN ('','-') OR a.hub_level LIKE '%--%' THEN NULL ELSE a.hub_level END AS hub
    FROM athletes a
    WHERE a.is_active = true AND a.date_of_birth IS NOT NULL AND a.age_category IS NOT NULL
  ), z AS (
    SELECT b.*, COALESCE(g.pts,0) AS pts, COALESCE(g.elig,0) AS elig, COALESCE(g.nb,0) AS nb, g.last_date, g.best_rank, g.best_event,
           CASE WHEN NOT b.fy THEN 0.40 WHEN COALESCE(g.elig,0) >= 5 THEN 0.20 ELSE 0 END AS rate,
           CASE WHEN b.hub IS NOT NULL THEN 5 ELSE 0 END AS bonus
    FROM b LEFT JOIN g ON g.athlete_id = b.id
  )
  SELECT id, by_, fy, elig, rate, hub, lyp, pts, ROUND(lyp * rate, 2), bonus,
         pts + ROUND(lyp * rate, 2) + bonus, nb, last_date, best_rank, best_event
  FROM z
$$;
REVOKE ALL ON FUNCTION season_ranking_rows(INT, DATE) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION fill_ranking_snapshot(p_snapshot_id UUID, p_season INT, p_until DATE, p_label TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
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

CREATE OR REPLACE FUNCTION generate_ranking_snapshot(p_snapshot_month INT, p_snapshot_year INT, p_title TEXT DEFAULT NULL)
RETURNS UUID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_id UUID;
  v_date DATE := (make_date(p_snapshot_year, p_snapshot_month, 1) + INTERVAL '1 month - 1 day')::DATE;
BEGIN
  INSERT INTO ranking_snapshots (snapshot_date, snapshot_month, snapshot_year, title, is_published)
  VALUES (v_date, p_snapshot_month, p_snapshot_year, p_title, false) RETURNING id INTO v_id;
  PERFORM fill_ranking_snapshot(v_id, p_snapshot_year, v_date, 'Snapshot ' || p_snapshot_year || '-' || p_snapshot_month);
  RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION generate_ranking_snapshot(p_snapshot_id UUID)
RETURNS TABLE (athletes_count INTEGER, max_points DECIMAL, min_points DECIMAL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE s RECORD;
BEGIN
  SELECT * INTO s FROM ranking_snapshots WHERE id = p_snapshot_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Snapshot % not found', p_snapshot_id; END IF;
  DELETE FROM ranking_snapshot_data WHERE snapshot_id = p_snapshot_id;
  PERFORM fill_ranking_snapshot(p_snapshot_id, s.snapshot_year, s.snapshot_date, 'Recalcul ' || s.snapshot_year || '-' || s.snapshot_month);
  RETURN QUERY SELECT COUNT(*)::INTEGER, COALESCE(MAX(d.total_points),0), COALESCE(MIN(d.total_points),0)
               FROM ranking_snapshot_data d WHERE d.snapshot_id = p_snapshot_id;
END $$;

-- ---------- 6. Pour le site : résultats non comptés d'un classement publié ----------
CREATE OR REPLACE FUNCTION public_uncounted_results(p_snapshot_id UUID, p_athlete_id UUID)
RETURNS TABLE (result_id UUID) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT c.result_id
  FROM ranking_snapshots s, LATERAL season_result_counting(s.snapshot_year, s.snapshot_date) c
  WHERE s.id = p_snapshot_id AND s.is_published = true
    AND c.athlete_id = p_athlete_id AND NOT c.is_counted AND c.points > 0
$$;
GRANT EXECUTE ON FUNCTION public_uncounted_results(UUID, UUID) TO anon, authenticated;

COMMIT;

-- ---------- Compte rendu ----------
SELECT CASE WHEN f THEN '1. CHANGE DE CATEGORIE' ELSE '2. MEME CATEGORIE' END AS cas,
       regexp_replace(first_name || ' ' || last_name, '\s+', ' ', 'g') AS athlete, ne AS naissance,
       age_category_for_season(ne, 2026) AS categorie_2026, age_category AS categorie_2027,
       last_year_pts AS points_2026,
       CASE WHEN f THEN 0 ELSE ROUND(last_year_pts * 0.4, 2) END AS report_au_depart,
       CASE WHEN f THEN ROUND(last_year_pts * 0.2, 2) END AS report_apres_5_points,
       weight_category AS poids_actuel,
       CASE WHEN f THEN 'Vérifier la catégorie de poids pour 2027' END AS remarque
FROM (SELECT a.*, EXTRACT(YEAR FROM a.date_of_birth)::INT AS ne,
             is_first_year_in_category(EXTRACT(YEAR FROM a.date_of_birth)::INT, a.age_category) AS f
      FROM athletes a WHERE a.is_active = true) z
ORDER BY cas, categorie_2027, points_2026 DESC, athlete;
