-- =====================================================================
-- PASSAGE 2027 — RETOUR ARRIÈRE (uniquement en cas de problème)
-- =====================================================================
-- Remet l'état 2026 depuis la dernière sauvegarde faite en saison 2026 :
-- points de l'année précédente, catégories d'âge, poids, HUB, statut actif
-- et fonctions de calcul d'origine. Les résultats et compétitions ne sont pas touchés.
-- Un athlète créé depuis la sauvegarde est conservé.
-- =====================================================================
BEGIN;
DO $$
DECLARE v_lot INT; d RECORD;
BEGIN
  SELECT MAX(id) INTO v_lot FROM sauvegarde.lots WHERE saison = 2026;
  IF v_lot IS NULL THEN RAISE EXCEPTION 'STOP : aucune sauvegarde 2026 trouvée. Rien n''a été modifié.'; END IF;

  IF to_regclass('public.ranking_season') IS NOT NULL THEN
    UPDATE ranking_season SET current_season = 2026, hub_confirmed = true WHERE id;
  END IF;
  FOR d IN SELECT definition FROM sauvegarde.definitions WHERE lot_id = v_lot AND genre = 'fonction' LOOP
    EXECUTE d.definition;
  END LOOP;

  UPDATE athletes a
  SET last_year_pts = COALESCE((l.ligne->>'last_year_pts')::NUMERIC, 0),
      age_category = l.ligne->>'age_category',
      weight_category = l.ligne->>'weight_category',
      hub_level = l.ligne->>'hub_level',
      is_active = (l.ligne->>'is_active')::BOOLEAN
  FROM sauvegarde.lignes l
  WHERE l.lot_id = v_lot AND l.table_name = 'athletes' AND (l.ligne->>'id')::UUID = a.id;
END $$;
COMMIT;

SELECT COUNT(*) AS athletes_controles,
       COUNT(*) FILTER (WHERE a.last_year_pts IS NOT DISTINCT FROM (l.ligne->>'last_year_pts')::NUMERIC
                          AND a.age_category IS NOT DISTINCT FROM l.ligne->>'age_category'
                          AND a.weight_category IS NOT DISTINCT FROM l.ligne->>'weight_category'
                          AND a.hub_level IS NOT DISTINCT FROM l.ligne->>'hub_level'
                          AND a.is_active IS NOT DISTINCT FROM (l.ligne->>'is_active')::BOOLEAN) AS identiques_a_la_sauvegarde,
       (SELECT COUNT(*) FROM ranking_snapshots WHERE snapshot_year = 2027) AS classements_2027_a_supprimer
FROM sauvegarde.lignes l JOIN athletes a ON a.id = (l.ligne->>'id')::UUID
WHERE l.table_name = 'athletes' AND l.lot_id = (SELECT MAX(id) FROM sauvegarde.lots WHERE saison = 2026);
