-- =====================================================================
-- PASSAGE 2027 — ÉTAPE 1 : SAUVEGARDE
-- =====================================================================
-- Copie athlètes, compétitions, résultats, classements et fonctions de
-- calcul dans un espace séparé ("sauvegarde"), invisible depuis le site.
-- Ne modifie AUCUNE donnée du site. Peut être relancé : chaque exécution
-- crée une nouvelle sauvegarde, les anciennes sont conservées.
-- À lancer juste avant l'étape 3.
-- =====================================================================
BEGIN;

CREATE SCHEMA IF NOT EXISTS sauvegarde;
REVOKE ALL ON SCHEMA sauvegarde FROM PUBLIC, anon, authenticated;

CREATE TABLE IF NOT EXISTS sauvegarde.lots (
  id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  cree_le TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
  saison INT NOT NULL
);
CREATE TABLE IF NOT EXISTS sauvegarde.lignes (
  lot_id INT NOT NULL REFERENCES sauvegarde.lots(id),
  table_name TEXT NOT NULL,
  ligne JSONB NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_sauvegarde_lignes ON sauvegarde.lignes(lot_id, table_name);
CREATE TABLE IF NOT EXISTS sauvegarde.definitions (
  lot_id INT NOT NULL REFERENCES sauvegarde.lots(id),
  genre TEXT NOT NULL,       -- 'fonction' ou 'vue'
  nom TEXT NOT NULL,
  definition TEXT NOT NULL
);
REVOKE ALL ON ALL TABLES IN SCHEMA sauvegarde FROM PUBLIC, anon, authenticated;

DO $$
DECLARE
  v_lot INT;
  v_saison INT := 2026;
  t TEXT;
BEGIN
  IF to_regclass('public.ranking_season') IS NOT NULL THEN
    EXECUTE 'SELECT current_season FROM public.ranking_season' INTO v_saison;
  END IF;
  INSERT INTO sauvegarde.lots(saison) VALUES (v_saison) RETURNING id INTO v_lot;

  FOREACH t IN ARRAY ARRAY['athletes','events','results','ranking_snapshots',
                           'ranking_snapshot_data','ranking_calculation_audit'] LOOP
    IF to_regclass('public.' || t) IS NOT NULL THEN
      EXECUTE format('INSERT INTO sauvegarde.lignes SELECT %s, %L, to_jsonb(x) FROM public.%I x', v_lot, t, t);
    END IF;
  END LOOP;

  INSERT INTO sauvegarde.definitions
  SELECT v_lot, 'fonction', p.oid::regprocedure::text, pg_get_functiondef(p.oid)
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN ('compute_age_category','is_first_year_in_category','update_age_category',
                      'generate_ranking_snapshot','admin_regenerate_snapshot',
                      'calculate_result_points','trigger_calculate_result_points');

  INSERT INTO sauvegarde.definitions
  SELECT v_lot, 'vue', c.relname, pg_get_viewdef(c.oid)
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relkind = 'v';
END $$;

COMMIT;

-- Contrôle : chaque ligne doit afficher OK
WITH l AS (SELECT MAX(id) AS id FROM sauvegarde.lots)
SELECT 'Sauvegarde n° ' || l.id AS sauvegarde, x.table_name AS contenu, x.n AS sauvegarde_lignes, x.reel AS lignes_site,
       CASE WHEN x.n = x.reel THEN 'OK' ELSE 'PROBLEME' END AS controle
FROM l, LATERAL (
  SELECT 'athletes' AS table_name, (SELECT COUNT(*) FROM sauvegarde.lignes s WHERE s.lot_id=l.id AND s.table_name='athletes') AS n, (SELECT COUNT(*) FROM athletes) AS reel
  UNION ALL SELECT 'events', (SELECT COUNT(*) FROM sauvegarde.lignes s WHERE s.lot_id=l.id AND s.table_name='events'), (SELECT COUNT(*) FROM events)
  UNION ALL SELECT 'results', (SELECT COUNT(*) FROM sauvegarde.lignes s WHERE s.lot_id=l.id AND s.table_name='results'), (SELECT COUNT(*) FROM results)
  UNION ALL SELECT 'ranking_snapshots', (SELECT COUNT(*) FROM sauvegarde.lignes s WHERE s.lot_id=l.id AND s.table_name='ranking_snapshots'), (SELECT COUNT(*) FROM ranking_snapshots)
  UNION ALL SELECT 'ranking_snapshot_data', (SELECT COUNT(*) FROM sauvegarde.lignes s WHERE s.lot_id=l.id AND s.table_name='ranking_snapshot_data'), (SELECT COUNT(*) FROM ranking_snapshot_data)
  UNION ALL SELECT 'fonctions de calcul (6 attendues au minimum)', (SELECT COUNT(*) FROM sauvegarde.definitions d WHERE d.lot_id=l.id AND d.genre='fonction'), GREATEST(6,(SELECT COUNT(*) FROM sauvegarde.definitions d WHERE d.lot_id=l.id AND d.genre='fonction'))
) x;
