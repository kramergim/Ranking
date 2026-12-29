-- =====================================================================
-- ÉTAPE 8 : RENOMMER / MASQUER UN CLASSEMENT DEPUIS L'ADMIN
-- =====================================================================
-- Ajoute la fonction utilisée par les boutons « Renommer » et « Masquer ».
-- Réservée aux administrateurs. Ne touche jamais aux points.
-- Ne modifie aucune donnée au moment où on lance ce script.
-- =====================================================================
CREATE OR REPLACE FUNCTION admin_update_snapshot(p_snapshot_id UUID, p_title TEXT, p_is_published BOOLEAN)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin') THEN
    RAISE EXCEPTION 'Réservé aux administrateurs.';
  END IF;
  IF COALESCE(btrim(p_title), '') = '' OR p_is_published IS NULL THEN
    RAISE EXCEPTION 'Le titre est obligatoire.';
  END IF;
  PERFORM set_config('app.bypass_snapshot_lock', 'on', true);
  UPDATE ranking_snapshots
  SET title = btrim(p_title), is_published = p_is_published,
      published_at = CASE WHEN p_is_published THEN COALESCE(published_at, now()) ELSE published_at END
  WHERE id = p_snapshot_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Classement introuvable.'; END IF;
  PERFORM set_config('app.bypass_snapshot_lock', 'off', true);
END $$;
REVOKE ALL ON FUNCTION admin_update_snapshot(UUID, TEXT, BOOLEAN) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION admin_update_snapshot(UUID, TEXT, BOOLEAN) TO authenticated;

SELECT 'OK : les boutons Renommer et Masquer peuvent être utilisés' AS resultat;
