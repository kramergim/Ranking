-- =====================================================
-- CADET EURO SELECTION — v4 : COMPTAGE DES MÉDAILLES
-- =====================================================
-- Ajoute gold_medals / silver_medals / bronze_medals aux deux fonctions
-- (nombre de places 1 / 2 / 3 obtenues cette année, dans le même périmètre
-- que les points affichés) :
--   - cadet_selection_points  : médailles dans les 3 catégories (cible + voisines)
--   - cadet_points_overview   : médailles toutes catégories Cadets confondues
--
-- La signature de retour change -> DROP puis recréation. Reste additif.
-- À exécuter APRÈS les migrations v1/v2/v3.
-- =====================================================

-- -----------------------------------------------------
-- 1. cadet_selection_points (par catégorie cible) + médailles
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_selection_points(TEXT, TEXT, INTEGER);

CREATE OR REPLACE FUNCTION cadet_selection_points(
  p_gender TEXT,
  p_target_weight TEXT,
  p_year INTEGER DEFAULT NULL
)
RETURNS TABLE (
  athlete_id UUID,
  athlete_name TEXT,
  club TEXT,
  weight_category TEXT,
  target_category_points NUMERIC,
  competition_points NUMERIC,
  hub_bonus_points NUMERIC,
  total_points NUMERIC,
  gold_medals INTEGER,
  silver_medals INTEGER,
  bronze_medals INTEGER,
  is_eligible BOOLEAN,
  rank_position BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH params AS (
    SELECT
      COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER) AS year,
      regexp_replace(lower(p_target_weight), '\s|kg', '', 'g') AS norm_target
  ),
  target AS (
    SELECT position
    FROM cadet_weight_ladder
    WHERE gender = p_gender
      AND weight_category = p_target_weight
  ),
  window_cats AS (
    SELECT regexp_replace(lower(wl.weight_category), '\s|kg', '', 'g') AS norm_cat
    FROM cadet_weight_ladder wl, target t
    WHERE wl.gender = p_gender
      AND wl.position BETWEEN t.position - 1 AND t.position + 1
  ),
  points AS (
    SELECT
      r.athlete_id,
      SUM(r.points_earned) AS competition_points,
      SUM(
        CASE
          WHEN regexp_replace(lower(r.weight_category), '\s|kg', '', 'g') = params.norm_target
          THEN r.points_earned ELSE 0
        END
      ) AS target_category_points,
      COUNT(*) FILTER (WHERE r.final_rank = 1)::INTEGER AS gold_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 2)::INTEGER AS silver_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 3)::INTEGER AS bronze_medals
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
      AND regexp_replace(lower(r.weight_category), '\s|kg', '', 'g')
          IN (SELECT norm_cat FROM window_cats)
    GROUP BY r.athlete_id
  ),
  computed AS (
    SELECT
      a.id AS athlete_id,
      (a.first_name || ' ' || a.last_name) AS athlete_name,
      a.club,
      a.weight_category,
      COALESCE(p.target_category_points, 0) AS target_category_points,
      COALESCE(p.competition_points, 0) AS competition_points,
      COALESCE(p.gold_medals, 0) AS gold_medals,
      COALESCE(p.silver_medals, 0) AS silver_medals,
      COALESCE(p.bronze_medals, 0) AS bronze_medals,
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
    c.target_category_points,
    c.competition_points,
    c.hub_bonus_points,
    (c.competition_points + c.hub_bonus_points) AS total_points,
    c.gold_medals,
    c.silver_medals,
    c.bronze_medals,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.target_category_points DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

GRANT EXECUTE ON FUNCTION cadet_selection_points(TEXT, TEXT, INTEGER) TO anon, authenticated;

-- -----------------------------------------------------
-- 2. cadet_points_overview (toutes catégories) + médailles
-- -----------------------------------------------------

DROP FUNCTION IF EXISTS cadet_points_overview(TEXT, INTEGER);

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
  gold_medals INTEGER,
  silver_medals INTEGER,
  bronze_medals INTEGER,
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
      SUM(r.points_earned) AS competition_points,
      COUNT(*) FILTER (WHERE r.final_rank = 1)::INTEGER AS gold_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 2)::INTEGER AS silver_medals,
      COUNT(*) FILTER (WHERE r.final_rank = 3)::INTEGER AS bronze_medals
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
      COALESCE(p.gold_medals, 0) AS gold_medals,
      COALESCE(p.silver_medals, 0) AS silver_medals,
      COALESCE(p.bronze_medals, 0) AS bronze_medals,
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
    c.gold_medals,
    c.silver_medals,
    c.bronze_medals,
    (c.competition_points + c.hub_bonus_points) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.competition_points + c.hub_bonus_points) DESC,
               c.athlete_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

GRANT EXECUTE ON FUNCTION cadet_points_overview(TEXT, INTEGER) TO anon, authenticated;

-- =====================================================
-- FIN v4
-- =====================================================
