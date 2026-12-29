-- =====================================================================
-- ÉTAPE 14 : PLUSIEURS DRAWS PAR COMPÉTITION
-- =====================================================================
-- Ajoute une liste de draws (nom + lien) à chaque compétition, par exemple
-- un draw Cadets et un draw Juniors. Le lien déjà enregistré est conservé.
-- Relançable, aucune donnée n'est supprimée.
-- =====================================================================
ALTER TABLE events ADD COLUMN IF NOT EXISTS draws_links JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE events DROP CONSTRAINT IF EXISTS events_draws_links_check;
ALTER TABLE events ADD CONSTRAINT events_draws_links_check CHECK (jsonb_typeof(draws_links) = 'array');

SELECT 'OK : ' || COUNT(*) || ' compétitions, dont ' || COUNT(draws_url) || ' avec un draw déjà enregistré' AS resultat FROM events;
