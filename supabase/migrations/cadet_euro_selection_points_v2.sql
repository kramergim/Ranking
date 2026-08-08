-- =====================================================
-- CADET EURO SELECTION — v2 : VUE GLOBALE + DÉTAIL ATHLÈTE
-- =====================================================
-- Ajouts additifs (à exécuter APRÈS cadet_euro_selection_points.sql) :
--   1. cadet_points_overview(gender)      -> tous les cadets d'un genre,
--                                            toutes catégories confondues.
--   2. cadet_athlete_competitions(id)     -> détail des compétitions d'un
--                                            athlète (pour le panneau au clic).
-- Ne modifie AUCUN objet existant.
-- =====================================================

-- -----------------------------------------------------
-- 1. Vue globale : tous les cadets d'un genre
--    total = points de l'année (catégorie Cadets, toutes catégories de
--    poids) + bonus Performance Hub. is_eligible = total >= 45.
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION cadet_points_overview(
  p_gender TEXT,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,
  competition_points NUMERIC,
  hub_bonus_points NUMERIC,
  total_points NUMERIC,
  is_eligible BOOLEAN,
  rank_position BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year
  ),
  points AS (
    SELECT
      r.athlete_id,
      SUM(r.points_earned) AS competition_points
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
    GROUP BY r.athlete_id
  ),
  computed AS (
    SELECT
      a.id AS athlete_id,
      (a.first_name || ' ' || a.last_name) AS athlete_name,
      a.club,
      a.weight_category,
      COALESCE(p.competition_points, 0) AS competition_points,
      CASE
        WHEN a.hub_level IS NOT NULL
             AND a.hub_level <> ''
             AND a.hub_level <> '-'
             AND a.hub_level NOT LIKE '%--%'
        THEN 5 ELSE 0
      END AS hub_bonus_points
    FROM points p
    JOIN athletes a ON a.id = p.athlete_id
    WHERE a.gender = p_gender
      AND a.is_active = true
  )
  SELECT
    c.athlete_id,
    c.athlete_name,
    c.club,
    c.weight_category,
    c.competition_points,
    c.hub_bonus_points,
    (c.competition_points + c.hub_bonus_points) AS total_points,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

COMMENT ON FUNCTION cadet_points_overview(TEXT, INTEGER) IS 'Vue globale : tous les cadets actifs d''un genre avec leur total de points de l''année (catégorie Cadets, toutes catégories de poids) + bonus Hub.';

GRANT EXECUTE ON FUNCTION cadet_points_overview(TEXT, INTEGER) TO anon, authenticated;

-- -----------------------------------------------------
-- 2. Détail des compétitions d'un athlète (année en cours, Cadets)
--    Utilisé par le panneau qui s'ouvre au clic sur un athlète.
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION cadet_athlete_competitions(
  p_athlete_id UUID,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  event_name TEXT,
  event_date DATE,
  age_category TEXT,
  weight_category TEXT,
  final_rank INTEGER,
  matches_won INTEGER,
  points_earned NUMERIC,
  coefficient NUMERIC
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year
  )
  SELECT
    e.name AS event_name,
    e.event_date,
    r.age_category,
    r.weight_category,
    r.final_rank,
    r.matches_won,
    r.points_earned,
    e.coefficient
  FROM results r
  JOIN events e ON e.id = r.event_id
  CROSS JOIN params
  WHERE r.athlete_id = p_athlete_id
    AND r.points_earned IS NOT NULL
    AND r.age_category ILIKE 'cadet%'
    AND EXTRACT(YEAR FROM e.event_date) = params.year
  ORDER BY e.event_date DESC;
$$;

COMMENT ON FUNCTION cadet_athlete_competitions(UUID, INTEGER) IS 'Détail des compétitions Cadets de l''année pour un athlète (événement, date, catégorie, place, points).';

GRANT EXECUTE ON FUNCTION cadet_athlete_competitions(UUID, INTEGER) TO anon, authenticated;

-- =====================================================
-- FIN v2
-- =====================================================
