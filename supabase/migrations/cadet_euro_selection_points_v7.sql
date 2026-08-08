-- =====================================================
-- CADET EURO SELECTION — v7 : "ALL CATEGORIES" ALIGNÉE SUR LA RÈGLE
-- =====================================================
-- La vue « All categories » affiche désormais les mêmes colonnes que la
-- vue par catégorie : chaque athlète est évalué PAR RAPPORT À SA PROPRE
-- catégorie de poids actuelle (In category + voisines +1/-1 + Hub = Total,
-- éligible si Total >= 45).
--
-- Conséquence : le Total n'est plus « tous les points cadets confondus »
-- mais le total selon la règle (catégorie + voisines). Les points gagnés
-- dans des catégories plus éloignées ne comptent pas.
--
-- Cas limite : si la catégorie actuelle d'un athlète ne correspond à
-- aucune entrée de l'échelle officielle, tous ses points sont comptés
-- (fallback), pour ne rien masquer.
--
-- La signature de retour change -> DROP puis recréation. Reste additif.
-- À exécuter APRÈS les migrations v1..v6.
-- =====================================================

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
  target_category_points NUMERIC,   -- points dans SA catégorie actuelle
  competition_points NUMERIC,       -- points dans sa catégorie + les 2 voisines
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
  ladder AS (
    SELECT wl.position,
           regexp_replace(lower(wl.weight_category), '\s|kg', '', 'g') AS norm_cat
    FROM cadet_weight_ladder wl
    WHERE wl.gender = p_gender
  ),
  ath AS (
    SELECT a.id,
           (a.first_name || ' ' || a.last_name) AS full_name,
           a.club AS club_name,
           a.weight_category AS current_cat,
           a.hub_level,
           l.position AS own_position,
           regexp_replace(lower(COALESCE(a.weight_category, '')), '\s|kg', '', 'g') AS norm_own
    FROM athletes a
    LEFT JOIN ladder l
      ON l.norm_cat = regexp_replace(lower(COALESCE(a.weight_category, '')), '\s|kg', '', 'g')
    WHERE a.gender = p_gender
      AND a.is_active = true
  ),
  res AS (
    SELECT r.athlete_id AS aid,
           regexp_replace(lower(r.weight_category), '\s|kg', '', 'g') AS norm_res,
           r.points_earned,
           r.final_rank
    FROM results r
    JOIN events e ON e.id = r.event_id
    CROSS JOIN params
    WHERE r.points_earned IS NOT NULL
      AND r.age_category ILIKE 'cadet%'
      AND EXTRACT(YEAR FROM e.event_date) = params.year
  ),
  -- Résultats retenus : dans la fenêtre [catégorie propre -1 ; +1].
  -- Fallback : si la catégorie de l'athlète est inconnue de l'échelle,
  -- on garde tous ses résultats.
  scoped AS (
    SELECT ath.id AS aid,
           res.points_earned,
           res.final_rank,
           (res.norm_res = ath.norm_own) AS in_own_cat
    FROM ath
    JOIN res ON res.aid = ath.id
    LEFT JOIN ladder lr ON lr.norm_cat = res.norm_res
    WHERE ath.own_position IS NULL
       OR (lr.position IS NOT NULL
           AND lr.position BETWEEN ath.own_position - 1 AND ath.own_position + 1)
  ),
  agg AS (
    SELECT s.aid,
           SUM(s.points_earned) AS competition_points,
           SUM(CASE WHEN s.in_own_cat THEN s.points_earned ELSE 0 END) AS target_pts,
           COUNT(*) FILTER (WHERE s.final_rank = 1)::INTEGER AS gold_medals,
           COUNT(*) FILTER (WHERE s.final_rank = 2)::INTEGER AS silver_medals,
           COUNT(*) FILTER (WHERE s.final_rank = 3)::INTEGER AS bronze_medals
    FROM scoped s
    GROUP BY s.aid
  ),
  computed AS (
    SELECT ath.id AS aid,
           ath.full_name,
           ath.club_name,
           ath.current_cat,
           COALESCE(g.target_pts, 0) AS target_pts,
           COALESCE(g.competition_points, 0) AS comp_pts,
           COALESCE(g.gold_medals, 0) AS gold_medals,
           COALESCE(g.silver_medals, 0) AS silver_medals,
           COALESCE(g.bronze_medals, 0) AS bronze_medals,
           CASE
             WHEN ath.hub_level IS NOT NULL
                  AND ath.hub_level <> ''
                  AND ath.hub_level <> '-'
                  AND ath.hub_level NOT LIKE '%--%'
             THEN 5 ELSE 0
           END AS hub_pts
    FROM agg g
    JOIN ath ON ath.id = g.aid
  )
  SELECT
    c.aid,
    c.full_name,
    c.club_name,
    c.current_cat,
    c.target_pts,
    c.comp_pts,
    c.hub_pts::NUMERIC,
    (c.comp_pts + c.hub_pts) AS total_points,
    c.gold_medals,
    c.silver_medals,
    c.bronze_medals,
    (c.comp_pts + c.hub_pts) >= 45 AS is_eligible,
    ROW_NUMBER() OVER (
      ORDER BY (c.comp_pts + c.hub_pts) DESC,
               c.target_pts DESC,
               c.full_name ASC
    ) AS rank_position
  FROM computed c
  ORDER BY rank_position;
$$;

COMMENT ON FUNCTION cadet_points_overview(TEXT, INTEGER) IS 'Vue globale Cadets : chaque athlète évalué par rapport à sa propre catégorie de poids (points catégorie + voisines +1/-1 + bonus Hub), éligible si total >= 45.';

GRANT EXECUTE ON FUNCTION cadet_points_overview(TEXT, INTEGER) TO anon, authenticated;

-- =====================================================
-- FIN v7
-- =====================================================
