-- =====================================================================
-- ÉTAPE 12 : CATÉGORIES D'ÂGE AU CALENDRIER, EURO CADETS, ÉGALITÉS
-- =====================================================================
-- 1. carrés C / J / S par compétition (source : calendrier 2027 de Peer,
--    complété par tes choix : tournois suisses = C J S)
-- 2. la description commence toujours par la même information que les carrés
-- 3. Euro Cadets 2027 : coefficient 5, comme les Euros 2026
-- 4. égalité de points : départage par le meilleur résultat au coefficient
--    le plus élevé, sinon même rang. Rangs 2027 mis à jour, points inchangés.
-- Relançable. En cas d'erreur, rien n'est modifié.
-- =====================================================================
BEGIN;

-- ---------- 1. Catégories d'âge ----------
ALTER TABLE events ADD COLUMN IF NOT EXISTS age_groups TEXT;
ALTER TABLE events DROP CONSTRAINT IF EXISTS events_age_groups_check;
ALTER TABLE events ADD CONSTRAINT events_age_groups_check CHECK (age_groups IN ('C','J','S','CJ','JS','CS','CJS'));

-- ---------- 2. Description toujours alignée sur les carrés ----------
CREATE OR REPLACE FUNCTION sync_event_age_description() RETURNS TRIGGER
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE v_reste TEXT;
BEGIN
  IF NEW.age_groups IS NULL THEN RETURN NEW; END IF;
  v_reste := COALESCE(btrim(NEW.description), '');
  v_reste := regexp_replace(v_reste, '^Age category:[^·]*(·\s*)?', '', 'i');
  v_reste := regexp_replace(v_reste, '^(cadets?|juniors?|seniors?|all categories)\s*(·\s*|$)', '', 'i');
  NEW.description := 'Age category: ' || CASE NEW.age_groups
      WHEN 'C' THEN 'Cadets' WHEN 'J' THEN 'Juniors' WHEN 'S' THEN 'Seniors'
      WHEN 'CJ' THEN 'Cadets & Juniors' WHEN 'JS' THEN 'Juniors & Seniors' WHEN 'CS' THEN 'Cadets & Seniors'
      ELSE 'Cadets, Juniors & Seniors' END
    || CASE WHEN v_reste <> '' THEN ' · ' || v_reste ELSE '' END;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trigger_sync_event_age_description ON events;
CREATE TRIGGER trigger_sync_event_age_description
  BEFORE INSERT OR UPDATE OF age_groups, description ON events
  FOR EACH ROW EXECUTE FUNCTION sync_event_age_description();

-- Un choix déjà fait dans l'admin n'est pas remplacé
UPDATE events e SET age_groups = v.g
FROM (VALUES
  ('Poissy Open E2','C'), ('Insubria','C'), ('Strasbourg Open','C'), ('Kaiserwinkel ASKÖ Open','C'),
  ('Int. Bodensee Cup','C'), ('Euregio','C'), ('European Cadet Championships','C'),
  ('Italy Open','JS'), ('Dutch Open','JS'), ('Belgian Open','JS'), ('Austrian Open','JS'), ('Luxembourg Open','JS'),
  ('WT President''s Cup – Europe','JS'),
  ('European Junior Championships','J'),
  ('European Games 2027','S'), ('World Senior Championships','S'), ('Portugal Open','S'), ('Albanian Open','S'),
  ('Krasniqi Open E2','CJ'),
  ('Swiss Open','CJS'), ('Krasniqi Open','CJS'), ('Schaffhausen Open','CJS'), ('Winterthur Trophy','CJS'),
  ('Zurich Twist Open','CJS'), ('Wattwil Open','CJS'), ('Geneva Open','CJS'), ('Swiss Challenge','CJS'), ('Swiss Championship','CJS')
) v(nom, g)
WHERE btrim(e.name) = v.nom AND e.year = 2027 AND e.age_groups IS NULL;

-- 2026 : catégories dans lesquelles des Suisses ont combattu
UPDATE events e SET age_groups = q.g
FROM (SELECT r.event_id,
             CASE WHEN bool_or(r.age_category ILIKE 'cadet%') THEN 'C' ELSE '' END
          || CASE WHEN bool_or(r.age_category ILIKE 'junior%') THEN 'J' ELSE '' END
          || CASE WHEN bool_or(r.age_category ILIKE 'senior%') THEN 'S' ELSE '' END AS g
      FROM results r GROUP BY r.event_id) q
WHERE q.event_id = e.id AND e.year = 2026 AND e.age_groups IS NULL AND q.g <> '';

-- ---------- 3. Euro Cadets 2027 : même coefficient que les Euros 2026 ----------
UPDATE events SET coefficient = 5 WHERE name = 'European Cadet Championships' AND year = 2027 AND coefficient <> 5;

-- ---------- 4. Égalités ----------
-- Pour chaque athlète : son coefficient le plus élevé avec des points comptés,
-- puis sa meilleure place à ce coefficient.
CREATE OR REPLACE FUNCTION season_tiebreak(p_season INT, p_until DATE)
RETURNS TABLE (athlete_id UUID, best_coefficient NUMERIC, best_rank INT)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT DISTINCT ON (c.athlete_id) c.athlete_id, c.coefficient, r.final_rank
  FROM season_result_counting(p_season, p_until) c JOIN results r ON r.id = c.result_id
  WHERE c.is_counted AND c.points > 0
  ORDER BY c.athlete_id, c.coefficient DESC, r.final_rank
$$;
REVOKE ALL ON FUNCTION season_tiebreak(INT, DATE) FROM PUBLIC, anon, authenticated;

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
                 ORDER BY s2.total_points DESC, t.best_coefficient DESC NULLS LAST, t.best_rank ASC NULLS LAST) AS rk
        FROM season_ranking_rows(p_season, p_until) s2 JOIN athletes a2 ON a2.id = s2.athlete_id
        LEFT JOIN season_tiebreak(p_season, p_until) t ON t.athlete_id = s2.athlete_id) q ON q.athlete_id = a.id;
END $$;
REVOKE ALL ON FUNCTION fill_ranking_snapshot(UUID, INT, DATE, TEXT) FROM PUBLIC, anon, authenticated;

-- Rangs des classements 2027 déjà créés
DO $$
BEGIN
  PERFORM set_config('app.bypass_snapshot_lock', 'on', true);  -- autorise la correction, uniquement ici
  UPDATE ranking_snapshot_data d SET ranking_position = q.rk, rank_position = q.rk
  FROM (SELECT d2.id, RANK() OVER (PARTITION BY d2.snapshot_id, d2.age_category
                 ORDER BY d2.total_points DESC, t.best_coefficient DESC NULLS LAST, t.best_rank ASC NULLS LAST) AS rk
        FROM ranking_snapshot_data d2
        JOIN ranking_snapshots s ON s.id = d2.snapshot_id
        LEFT JOIN LATERAL (SELECT * FROM season_tiebreak(s.snapshot_year, s.snapshot_date) x WHERE x.athlete_id = d2.athlete_id) t ON true
        WHERE s.snapshot_year = 2027) q
  WHERE q.id = d.id AND d.ranking_position IS DISTINCT FROM q.rk;
END $$;

COMMIT;

-- Contrôle : compétitions 2027
SELECT to_char(event_date, 'DD.MM.YYYY') AS date, name AS competition, COALESCE(age_groups, 'A COMPLETER') AS categories, coefficient, description
FROM events WHERE year = 2027 ORDER BY (age_groups IS NULL) DESC, event_date;
