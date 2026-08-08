-- =====================================================
-- CADET EURO SELECTION — v5 : DÉTAIL ATHLÈTE ENRICHI
-- =====================================================
-- Pour reproduire la vue « performance » au clic sur un athlète :
--   1. cadet_athlete_competitions : ajoute event_level (niveau du tournoi).
--   2. cadet_athlete_info : infos athlète (photo, hub, catégories) pour l'en-tête.
-- Additif. À exécuter APRÈS les migrations v1..v4.
-- =====================================================

-- -----------------------------------------------------
-- 1. Détail des compétitions + niveau de l'événement
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_athlete_competitions(UUID, INTEGER);

CREATE OR REPLACE FUNCTION cadet_athlete_competitions(
  p_athlete_id UUID,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  event_name TEXT,
  event_date DATE,
  event_level TEXT,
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
    e.level AS event_level,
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

GRANT EXECUTE ON FUNCTION cadet_athlete_competitions(UUID, INTEGER) TO anon, authenticated;

-- -----------------------------------------------------
-- 2. Infos athlète pour l'en-tête du panneau
-- -----------------------------------------------------

CREATE OR REPLACE FUNCTION cadet_athlete_info(p_athlete_id UUID)
RETURNS TABLE (
  full_name TEXT,
  club TEXT,
  gender TEXT,
  age_category TEXT,
  weight_category TEXT,
  photo_url TEXT,
  hub_level TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    (a.first_name || ' ' || a.last_name) AS full_name,
    a.club,
    a.gender,
    a.age_category,
    a.weight_category,
    a.photo_url,
    a.hub_level
  FROM athletes a
  WHERE a.id = p_athlete_id;
$$;

GRANT EXECUTE ON FUNCTION cadet_athlete_info(UUID) TO anon, authenticated;

-- =====================================================
-- FIN v5
-- =====================================================
