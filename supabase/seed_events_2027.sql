-- =====================================================
-- COMPÉTITIONS 2027 — SEED (Event Calendar 2027 HUB, onglet Events)
-- =====================================================
-- Source : Event_Calendar_2027_HUB_EN_04.12.27.xlsx (04.12.2026)
-- Règles appliquées :
--   - Seules les compétitions avec un Coef sont insérées (27 au total).
--   - Catégorie d'âge (codes C/J/S du calendrier) -> champ description.
--     Les événements « CLUB » sans code d'âge sont insérés sans mention.
--   - 3 événements sans date (« date still open ») -> date provisoire
--     31.12.2027 + mention « Date TBD » (à corriger dans l'admin).
--   - is_published = false (brouillons, publication manuelle).
--   - event_type : « Kyorugi (CH) » -> National, sinon International.
--     Exception : Austrian Open marqué (CH) dans le fichier mais à
--     Innsbruck (AT) -> International.
--   - info_url seulement si une page fiable existe déjà (3 cas) ;
--     les invitations 2027 ne sont pas encore publiées pour le reste.
--
-- Ré-exécutable sans doublons : chaque ligne n'est insérée que si aucun
-- événement du même nom n'existe déjà pour l'année 2027.
-- =====================================================

INSERT INTO events (name, event_date, location, year, event_type, coefficient, description, is_published, info_url)
SELECT
  v.name,
  v.event_date::date,
  v.location,
  2027,
  v.event_type,
  v.coefficient::numeric,
  v.description,
  false,
  v.info_url
FROM (VALUES
  -- name, event_date, location, event_type, coefficient, description, info_url
  ('Austrian Open Youth',           '2027-02-06', 'Innsbruck (AT)',      'International', 2, 'Age category: Cadets (Juniors optional)', NULL),
  ('Poissy Open E2',                '2027-02-06', 'Poissy (FR)',         'International', 2, 'Age category: Cadets', NULL),
  ('Italy Open',                    '2027-02-20', 'Busto Arsizio (IT)',  'International', 3, 'Age category: Juniors & Seniors', NULL),
  ('Insubria',                      '2027-02-20', 'Busto Arsizio (IT)',  'International', 1, 'Age category: Cadets', NULL),
  ('Dutch Open',                    '2027-03-13', 'Eindhoven (NL)',      'International', 4, 'Age category: Juniors & Seniors', NULL),
  ('Belgian Open',                  '2027-03-20', 'Lommel (BE)',         'International', 4, 'Age category: Juniors & Seniors', 'https://www.belgiantaekwondofederation.be/category/belgian-open'),
  ('Strasbourg Open',               '2027-03-20', 'Strasbourg (FR)',     'International', 1, 'Age category: Cadets', NULL),
  ('Schaffhausen Open',             '2027-04-03', 'Schaffhausen',        'International', 1, NULL, NULL),
  ('Kaiserwinkel ASKÖ Open',        '2027-04-24', 'Kössen (AT)',         'International', 1, 'Age category: Cadets', NULL),
  ('WT President''s Cup – Europe',  '2027-05-13', 'Bulgaria (city TBD)', 'International', 4, 'Seniors 13 May, Juniors 14 May (per WT calendar)', NULL),
  ('Austrian Open',                 '2027-05-15', 'Innsbruck (AT)',      'International', 3, 'Age category: Juniors & Seniors', NULL),
  ('Winterthur Trophy',             '2027-05-15', 'Winterthur',          'International', 1, NULL, NULL),
  ('Zurich Twist Open',             '2027-05-29', 'Zurich',              'International', 1, NULL, NULL),
  ('Luxembourg Open',               '2027-06-05', 'Luxembourg (LU)',     'International', 3, 'Age category: Juniors & Seniors', NULL),
  ('European Games 2027',           '2027-06-17', 'Istanbul (TR)',       'International', 5, 'Age category: Seniors · Taekwondo 17-20 June', 'https://en.wikipedia.org/wiki/2027_European_Games'),
  ('Int. Bodensee Cup',             '2027-07-03', 'Ravensburg (DE)',     'International', 1, 'Age category: Cadets', NULL),
  ('World Senior Championships',    '2027-07-07', 'Astana (KZ)',         'International', 6, 'Age category: Seniors · 7-13 July', 'https://allsportdb.com/Events/2027-World-Taekwondo-Championships-21024'),
  ('Swiss Open',                    '2027-09-04', 'St. Gallen',          'International', 3, 'Age category: Cadets, Juniors & Seniors', NULL),
  ('Wattwil Open',                  '2027-09-25', 'Wattwil',             'National',      1, NULL, NULL),
  ('European Junior Championships', '2027-10-13', 'Tbilisi (GE)',        'International', 5, 'Age category: Juniors · 13-15 October', NULL),
  ('Euregio',                       '2027-10-19', 'Innsbruck (AT)',      'International', 1, 'Age category: Cadets', NULL),
  ('German Open',                   '2027-11-06', 'Hamburg (DE)',        'International', 3, 'Status: tentative (per calendar)', NULL),
  ('Swiss Championship Kyorugi',    '2027-11-06', 'Aigle',               'National',      1, NULL, NULL),
  ('European Cadet Championships',  '2027-11-11', 'Samokov (BG)',        'International', 4, 'Age category: Cadets · 11-13 November', NULL),
  ('Geneva Open',                   '2027-12-31', 'Geneva',              'National',      1, 'Date TBD (provisional date, to be updated)', NULL),
  ('Krasniqi Open',                 '2027-12-31', 'Aigle',               'National',      1, 'Age category: Cadets & Juniors · Date TBD (provisional date, to be updated)', NULL),
  ('Krasniqi Open E2',              '2027-12-31', 'Aigle',               'National',      2, 'Age category: Cadets & Juniors · Date TBD (provisional date, to be updated)', NULL)
) AS v(name, event_date, location, event_type, coefficient, description, info_url)
WHERE NOT EXISTS (
  SELECT 1 FROM events e
  WHERE e.name = v.name AND e.year = 2027
);

-- Contrôle : les 27 événements 2027 et leurs coefficients
SELECT name, event_date, location, event_type, coefficient, is_published
FROM events
WHERE year = 2027
ORDER BY event_date, name;
