-- =====================================================================
-- ÉTAPE 7 : MASQUER LES ANCIENS CLASSEMENTS (sans rien supprimer)
-- =====================================================================
-- - décembre 2026 reste visible et s'appelle « 2026 - Final Ranking »
-- - tous les classements antérieurs passent en brouillon (invisibles)
-- Les points ne changent pas. Pour réafficher : voir tout en bas.
-- =====================================================================
BEGIN;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ranking_snapshots WHERE snapshot_year = 2026 AND snapshot_month = 12 AND is_published) THEN
    RAISE EXCEPTION 'STOP : le classement de décembre 2026 n''est pas publié. Rien n''a été modifié.';
  END IF;
  PERFORM set_config('app.bypass_snapshot_lock', 'on', true);  -- autorise la modification, uniquement ici
  UPDATE ranking_snapshots SET title = '2026 - Final Ranking' WHERE snapshot_year = 2026 AND snapshot_month = 12;
  UPDATE ranking_snapshots SET is_published = false WHERE snapshot_date < DATE '2026-12-01' AND is_published;
END $$;
COMMIT;

SELECT title AS classement, snapshot_date AS date, CASE WHEN is_published THEN 'Visible' ELSE 'Masqué' END AS statut,
       (SELECT COUNT(*) FROM ranking_snapshot_data d WHERE d.snapshot_id = s.id) AS athletes_conserves
FROM ranking_snapshots s ORDER BY snapshot_date DESC;

-- Pour tout réafficher plus tard, exécuter seulement cette ligne (sans les --) :
-- UPDATE ranking_snapshots SET is_published = true WHERE snapshot_date < DATE '2026-12-01';
