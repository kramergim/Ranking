-- =====================================================
-- KRASNIQI OPEN PRIMES, 20.12.2026 (coef 1) : saisie des résultats
-- Source : draw officiel, 83 athlètes (82 SUI + Warrick Galland)
-- - Seuls les athlètes actifs déjà présents dans la base sont saisis.
-- - Aucun athlète créé, aucun résultat existant modifié ou supprimé.
-- - Peut être relancé sans créer de doublon.
-- - Free rounds non comptés. Les points sont calculés par le site.
-- =====================================================

-- 1. Saisie
WITH draw (nom, prenom, age, genre, poids, place, victoires, nom_site) AS (
  VALUES
    ('Fleury', 'Timeo', 'Cadet', 'M', '-53kg', 1, 1, NULL),
    ('Rosset', 'Lenny', 'Cadet', 'M', '-53kg', 2, 0, NULL),
    ('Huter', 'Enael', 'Cadet', 'M', '-45kg', 1, 1, NULL),
    ('Pashe', 'Benjamin', 'Cadet', 'M', '-45kg', 2, 1, NULL),
    ('Kana', 'Ylan', 'Cadet', 'M', '-45kg', 3, 0, NULL),
    ('Villanova', 'Diego', 'Cadet', 'M', '-41kg', 2, 0, NULL),
    ('Ikhouane', 'Adam', 'Cadet', 'M', '-37kg', 1, 1, NULL),
    ('Sfez', 'Adi', 'Cadet', 'M', '-37kg', 2, 0, NULL),
    ('Jeddi', 'Isrâa Ines', 'Cadet', 'F', '-59kg', 2, 1, NULL),
    ('Nikolic', 'Jovana', 'Cadet', 'F', '-59kg', 3, 0, NULL),
    ('Akbari', 'Masha', 'Cadet', 'F', '-55kg', 2, 1, NULL),
    ('Worku', 'Tesit Assefa', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Brigginshaw', 'Eloisa', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Baasanbat', 'Munhjin', 'Cadet', 'F', '-51kg', 2, 1, NULL),
    ('Harrouche', 'Nelya', 'Cadet', 'F', '-51kg', 3, 0, NULL),
    ('Aktas', 'Amara', 'Cadet', 'F', '-44kg', 1, 1, NULL),
    ('Sfez', 'Emmanuelle', 'Cadet', 'F', '-44kg', 2, 0, NULL),
    ('Davyskyba', 'Roman', 'Cadet', 'M', '-61kg', 3, 0, NULL),
    ('König', 'Eric', 'Cadet', 'M', '-57kg', 1, 2, NULL),
    ('Awad', 'Younes', 'Cadet', 'M', '-57kg', 2, 1, 'Younes Awad'),
    ('Leal', 'Santiago', 'Cadet', 'M', '-49kg', 2, 1, NULL),
    ('Saidi', 'Ahmed', 'Cadet', 'M', '-49kg', 3, 0, NULL),
    ('Tanner', 'Julian', 'Cadet', 'M', '-45kg', 5, 0, 'Julian Tanner'),
    ('Zuberi', 'Mohamed', 'Cadet', 'M', '-41kg', 2, 2, 'Zuberi Mohamed'),
    ('Korniev', 'Oleksii', 'Cadet', 'M', '-37kg', 5, 0, 'Oleksii Korniev'),
    ('Mahoud', 'Romaissa', 'Cadet', 'F', '-59kg', 2, 0, NULL),
    ('Ghorbani', 'Marziyeh', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Ruiz', 'Nayru', 'Cadet', 'F', '-55kg', 5, 0, 'Nayru Ruiz Lopez Araiza'),
    ('Öztekin', 'Melin', 'Cadet', 'F', '-51kg', 1, 2, 'Melin Öztekin'),
    ('Stefanovic', 'Helena', 'Cadet', 'F', '-47kg', 1, 2, 'Helena Stefanovic'),
    ('Jugovic', 'Emna', 'Cadet', 'F', '-47kg', 3, 0, NULL),
    ('Reusser', 'Freya', 'Cadet', 'F', '-44kg', 1, 3, 'Reusser Freya'),
    ('Almeida', 'Leana', 'Cadet', 'F', '-44kg', 5, 0, NULL),
    ('Lafourcade', 'Eleanor', 'Cadet', 'F', '-41kg', 5, 0, 'Eléanore Lafourcade'),
    ('Tounekti', 'Hind', 'Cadet', 'F', '-37kg', 3, 1, NULL),
    ('Belhaj', 'Inès', 'Cadet', 'F', '+59kg', 1, 1, NULL),
    ('Rajaonarison', 'Jill', 'Cadet', 'F', '+59kg', 2, 0, NULL),
    ('Nouri', 'Haron', 'Junior', 'M', '-73kg', 3, 1, NULL),
    ('Ouiharra', 'Ali', 'Junior', 'M', '-73kg', 5, 0, NULL),
    ('Natavan', 'Alireza', 'Junior', 'M', '-73kg', 5, 0, NULL),
    ('Ruiz', 'Quimek', 'Junior', 'M', '-55kg', 5, 0, 'Quimek Ruiz'),
    ('Uezmez', 'Kubilay Kaan', 'Junior', 'M', '-55kg', 5, 0, 'Kubilay Kaan Üzmez'),
    ('Ristic', 'Nemanja', 'Junior', 'M', '-48kg', 1, 3, 'Nemanja Ristic'),
    ('Lewis', 'Sophie', 'Junior', 'F', '-63kg', 1, 2, 'Sophie Lewis'),
    ('Stevanovic', 'Elena', 'Junior', 'F', '-63kg', 2, 2, 'Elena Stevanovic'),
    ('Morina', 'Leona', 'Junior', 'F', '-63kg', 5, 0, NULL),
    ('Fazlia', 'Dioreta', 'Junior', 'F', '-63kg', 5, 0, 'Dioreta Fazliaj'),
    ('Russo', 'Rosetta', 'Junior', 'F', '-55kg', 5, 0, NULL),
    ('Zegarra', 'Elisa', 'Junior', 'F', '-55kg', 5, 1, NULL),
    ('Vychalkovskaya', 'Eli', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Vychalkovskaya', 'Ana', 'Junior', 'F', '-55kg', 5, 1, NULL),
    ('Aweys', 'Sana', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Graff', 'Léa', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Mahmoudi', 'Nasim', 'Junior', 'F', '-49kg', 9, 0, 'Nassim Mahmoudi'),
    ('Pellegatta', 'Alice', 'Junior', 'F', '-49kg', 5, 0, NULL),
    ('Peter', 'Duvaraka', 'Junior', 'F', '-44kg', 2, 2, 'Peter Aloysus Duvaraka'),
    ('Kilic', 'Deniz', 'Junior', 'F', '-44kg', 3, 0, 'Deniz Kilic'),
    ('Farfan', 'Agustina', 'Junior', 'F', '-44kg', 3, 0, NULL),
    ('Almeida', 'Ines', 'Junior', 'F', '-44kg', 5, 0, NULL),
    ('Dacic', 'Leyla', 'Junior', 'F', '+63kg', 1, 2, 'Leyla Dacic'),
    ('Khomenko', 'Anastasiia', 'Junior', 'F', '+63kg', 3, 0, NULL),
    ('Shaini', 'Zerina', 'Junior', 'F', '+63kg', 5, 0, 'Zerina Shaini'),
    ('Adib', 'Ali', 'Junior', 'M', '-73kg', 3, 0, NULL),
    ('Galland', 'Warrick', 'Senior', 'M', '-80kg', 3, 2, 'Warrwick Galland'),
    ('Noori', 'Rashed', 'Senior', 'M', '-80kg', 9, 0, 'Rasheed Noori'),
    ('Ghanbari', 'Abbas', 'Senior', 'M', '-80kg', 9, 0, NULL),
    ('Azizi', 'Alisina', 'Senior', 'M', '-68kg', 1, 3, 'Ali Sina Azizi'),
    ('Bourhalla', 'Nour', 'Senior', 'M', '-68kg', 3, 1, 'Nour Bourhalla'),
    ('Akhlagi', 'Mohammad', 'Senior', 'M', '-68kg', 9, 0, 'Mohammad Asif Akhlaqi'),
    ('Nawrozi', 'Sawlat Ali', 'Senior', 'M', '-68kg', 5, 1, 'Sawlat Ali Nawrozi'),
    ('Aden', 'Zakarya', 'Senior', 'M', '-68kg', 5, 1, NULL),
    ('Pirrottina', 'Mattia', 'Senior', 'M', '-68kg', 9, 0, 'Mattia Pirrottina'),
    ('Garcia', 'Angel Jesus', 'Senior', 'M', '-58kg', 3, 1, 'Angel-Jesus Garcia'),
    ('Aghakhani', 'Sadaf', 'Senior', 'F', '-57kg', 3, 1, NULL),
    ('Mahler', 'Karen', 'Senior', 'F', '-57kg', 5, 0, NULL),
    ('Nouri', 'Sarah', 'Senior', 'F', '-57kg', 5, 0, NULL),
    ('Heldner', 'Laura', 'Senior', 'F', '+67kg', 1, 1, 'Laura Heldner'),
    ('Torres', 'Olivier', 'Senior', 'M', '-80kg', 2, 2, NULL),
    ('Amakhe', 'Nurullah', 'Senior', 'M', '-80kg', 3, 0, NULL),
    ('Ayoubi', 'Shakir', 'Senior', 'M', '-68kg', 1, 1, NULL),
    ('Saidajan', 'Sahak', 'Senior', 'M', '-68kg', 2, 0, NULL),
    ('Brunon', 'Ambre', 'Senior', 'F', '-57kg', 2, 0, NULL),
    ('Orlova', 'Alevtina', 'Senior', 'F', '-57kg', 3, 0, NULL)
), ev AS (
  SELECT id FROM events
  WHERE name = 'Krasniqi Open Primes' AND event_date = DATE '2026-12-20'
), ath AS (
  SELECT id, gender, is_active, btrim(first_name) || ' ' || btrim(last_name) AS nom_affiche,
         ' ' || btrim(regexp_replace(lower(translate(first_name || ' ' || last_name, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) || ' ' AS n
  FROM athletes
), d AS (
  SELECT draw.*, btrim(regexp_replace(lower(translate(nom, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_nom, btrim(regexp_replace(lower(translate(split_part(prenom, ' ', 1), 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_prenom,
         btrim(regexp_replace(lower(translate(nom_site, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_site
  FROM draw
), paires AS (
  SELECT d.nom, d.prenom, a.id AS athlete_id, a.nom_affiche,
         count(*) OVER (PARTITION BY d.nom, d.prenom) AS nb
  FROM d JOIN ath a ON a.is_active AND a.gender = d.genre AND (
       (d.nom_site IS NOT NULL AND a.n = ' ' || d.n_site || ' ')
    OR (d.nom_site IS NULL AND a.n LIKE '% ' || d.n_nom || ' %' AND a.n LIKE '% ' || d.n_prenom || '%'))
), m AS (
  SELECT d.*, p.athlete_id, p.nom_affiche
  FROM d LEFT JOIN paires p ON p.nom = d.nom AND p.prenom = d.prenom AND p.nb = 1
)
INSERT INTO results (athlete_id, event_id, age_category, weight_category, final_rank, matches_won)
SELECT m.athlete_id, ev.id, m.age, m.poids, m.place, m.victoires
FROM m CROSS JOIN ev
WHERE m.athlete_id IS NOT NULL
  AND (SELECT count(*) FROM ev) = 1
  AND NOT EXISTS (SELECT 1 FROM results r WHERE r.athlete_id = m.athlete_id AND r.event_id = ev.id);

-- 2. Compte rendu : une ligne par athlète du draw
WITH draw (nom, prenom, age, genre, poids, place, victoires, nom_site) AS (
  VALUES
    ('Fleury', 'Timeo', 'Cadet', 'M', '-53kg', 1, 1, NULL),
    ('Rosset', 'Lenny', 'Cadet', 'M', '-53kg', 2, 0, NULL),
    ('Huter', 'Enael', 'Cadet', 'M', '-45kg', 1, 1, NULL),
    ('Pashe', 'Benjamin', 'Cadet', 'M', '-45kg', 2, 1, NULL),
    ('Kana', 'Ylan', 'Cadet', 'M', '-45kg', 3, 0, NULL),
    ('Villanova', 'Diego', 'Cadet', 'M', '-41kg', 2, 0, NULL),
    ('Ikhouane', 'Adam', 'Cadet', 'M', '-37kg', 1, 1, NULL),
    ('Sfez', 'Adi', 'Cadet', 'M', '-37kg', 2, 0, NULL),
    ('Jeddi', 'Isrâa Ines', 'Cadet', 'F', '-59kg', 2, 1, NULL),
    ('Nikolic', 'Jovana', 'Cadet', 'F', '-59kg', 3, 0, NULL),
    ('Akbari', 'Masha', 'Cadet', 'F', '-55kg', 2, 1, NULL),
    ('Worku', 'Tesit Assefa', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Brigginshaw', 'Eloisa', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Baasanbat', 'Munhjin', 'Cadet', 'F', '-51kg', 2, 1, NULL),
    ('Harrouche', 'Nelya', 'Cadet', 'F', '-51kg', 3, 0, NULL),
    ('Aktas', 'Amara', 'Cadet', 'F', '-44kg', 1, 1, NULL),
    ('Sfez', 'Emmanuelle', 'Cadet', 'F', '-44kg', 2, 0, NULL),
    ('Davyskyba', 'Roman', 'Cadet', 'M', '-61kg', 3, 0, NULL),
    ('König', 'Eric', 'Cadet', 'M', '-57kg', 1, 2, NULL),
    ('Awad', 'Younes', 'Cadet', 'M', '-57kg', 2, 1, 'Younes Awad'),
    ('Leal', 'Santiago', 'Cadet', 'M', '-49kg', 2, 1, NULL),
    ('Saidi', 'Ahmed', 'Cadet', 'M', '-49kg', 3, 0, NULL),
    ('Tanner', 'Julian', 'Cadet', 'M', '-45kg', 5, 0, 'Julian Tanner'),
    ('Zuberi', 'Mohamed', 'Cadet', 'M', '-41kg', 2, 2, 'Zuberi Mohamed'),
    ('Korniev', 'Oleksii', 'Cadet', 'M', '-37kg', 5, 0, 'Oleksii Korniev'),
    ('Mahoud', 'Romaissa', 'Cadet', 'F', '-59kg', 2, 0, NULL),
    ('Ghorbani', 'Marziyeh', 'Cadet', 'F', '-55kg', 3, 0, NULL),
    ('Ruiz', 'Nayru', 'Cadet', 'F', '-55kg', 5, 0, 'Nayru Ruiz Lopez Araiza'),
    ('Öztekin', 'Melin', 'Cadet', 'F', '-51kg', 1, 2, 'Melin Öztekin'),
    ('Stefanovic', 'Helena', 'Cadet', 'F', '-47kg', 1, 2, 'Helena Stefanovic'),
    ('Jugovic', 'Emna', 'Cadet', 'F', '-47kg', 3, 0, NULL),
    ('Reusser', 'Freya', 'Cadet', 'F', '-44kg', 1, 3, 'Reusser Freya'),
    ('Almeida', 'Leana', 'Cadet', 'F', '-44kg', 5, 0, NULL),
    ('Lafourcade', 'Eleanor', 'Cadet', 'F', '-41kg', 5, 0, 'Eléanore Lafourcade'),
    ('Tounekti', 'Hind', 'Cadet', 'F', '-37kg', 3, 1, NULL),
    ('Belhaj', 'Inès', 'Cadet', 'F', '+59kg', 1, 1, NULL),
    ('Rajaonarison', 'Jill', 'Cadet', 'F', '+59kg', 2, 0, NULL),
    ('Nouri', 'Haron', 'Junior', 'M', '-73kg', 3, 1, NULL),
    ('Ouiharra', 'Ali', 'Junior', 'M', '-73kg', 5, 0, NULL),
    ('Natavan', 'Alireza', 'Junior', 'M', '-73kg', 5, 0, NULL),
    ('Ruiz', 'Quimek', 'Junior', 'M', '-55kg', 5, 0, 'Quimek Ruiz'),
    ('Uezmez', 'Kubilay Kaan', 'Junior', 'M', '-55kg', 5, 0, 'Kubilay Kaan Üzmez'),
    ('Ristic', 'Nemanja', 'Junior', 'M', '-48kg', 1, 3, 'Nemanja Ristic'),
    ('Lewis', 'Sophie', 'Junior', 'F', '-63kg', 1, 2, 'Sophie Lewis'),
    ('Stevanovic', 'Elena', 'Junior', 'F', '-63kg', 2, 2, 'Elena Stevanovic'),
    ('Morina', 'Leona', 'Junior', 'F', '-63kg', 5, 0, NULL),
    ('Fazlia', 'Dioreta', 'Junior', 'F', '-63kg', 5, 0, 'Dioreta Fazliaj'),
    ('Russo', 'Rosetta', 'Junior', 'F', '-55kg', 5, 0, NULL),
    ('Zegarra', 'Elisa', 'Junior', 'F', '-55kg', 5, 1, NULL),
    ('Vychalkovskaya', 'Eli', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Vychalkovskaya', 'Ana', 'Junior', 'F', '-55kg', 5, 1, NULL),
    ('Aweys', 'Sana', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Graff', 'Léa', 'Junior', 'F', '-55kg', 9, 0, NULL),
    ('Mahmoudi', 'Nasim', 'Junior', 'F', '-49kg', 9, 0, 'Nassim Mahmoudi'),
    ('Pellegatta', 'Alice', 'Junior', 'F', '-49kg', 5, 0, NULL),
    ('Peter', 'Duvaraka', 'Junior', 'F', '-44kg', 2, 2, 'Peter Aloysus Duvaraka'),
    ('Kilic', 'Deniz', 'Junior', 'F', '-44kg', 3, 0, 'Deniz Kilic'),
    ('Farfan', 'Agustina', 'Junior', 'F', '-44kg', 3, 0, NULL),
    ('Almeida', 'Ines', 'Junior', 'F', '-44kg', 5, 0, NULL),
    ('Dacic', 'Leyla', 'Junior', 'F', '+63kg', 1, 2, 'Leyla Dacic'),
    ('Khomenko', 'Anastasiia', 'Junior', 'F', '+63kg', 3, 0, NULL),
    ('Shaini', 'Zerina', 'Junior', 'F', '+63kg', 5, 0, 'Zerina Shaini'),
    ('Adib', 'Ali', 'Junior', 'M', '-73kg', 3, 0, NULL),
    ('Galland', 'Warrick', 'Senior', 'M', '-80kg', 3, 2, 'Warrwick Galland'),
    ('Noori', 'Rashed', 'Senior', 'M', '-80kg', 9, 0, 'Rasheed Noori'),
    ('Ghanbari', 'Abbas', 'Senior', 'M', '-80kg', 9, 0, NULL),
    ('Azizi', 'Alisina', 'Senior', 'M', '-68kg', 1, 3, 'Ali Sina Azizi'),
    ('Bourhalla', 'Nour', 'Senior', 'M', '-68kg', 3, 1, 'Nour Bourhalla'),
    ('Akhlagi', 'Mohammad', 'Senior', 'M', '-68kg', 9, 0, 'Mohammad Asif Akhlaqi'),
    ('Nawrozi', 'Sawlat Ali', 'Senior', 'M', '-68kg', 5, 1, 'Sawlat Ali Nawrozi'),
    ('Aden', 'Zakarya', 'Senior', 'M', '-68kg', 5, 1, NULL),
    ('Pirrottina', 'Mattia', 'Senior', 'M', '-68kg', 9, 0, 'Mattia Pirrottina'),
    ('Garcia', 'Angel Jesus', 'Senior', 'M', '-58kg', 3, 1, 'Angel-Jesus Garcia'),
    ('Aghakhani', 'Sadaf', 'Senior', 'F', '-57kg', 3, 1, NULL),
    ('Mahler', 'Karen', 'Senior', 'F', '-57kg', 5, 0, NULL),
    ('Nouri', 'Sarah', 'Senior', 'F', '-57kg', 5, 0, NULL),
    ('Heldner', 'Laura', 'Senior', 'F', '+67kg', 1, 1, 'Laura Heldner'),
    ('Torres', 'Olivier', 'Senior', 'M', '-80kg', 2, 2, NULL),
    ('Amakhe', 'Nurullah', 'Senior', 'M', '-80kg', 3, 0, NULL),
    ('Ayoubi', 'Shakir', 'Senior', 'M', '-68kg', 1, 1, NULL),
    ('Saidajan', 'Sahak', 'Senior', 'M', '-68kg', 2, 0, NULL),
    ('Brunon', 'Ambre', 'Senior', 'F', '-57kg', 2, 0, NULL),
    ('Orlova', 'Alevtina', 'Senior', 'F', '-57kg', 3, 0, NULL)
), ev AS (
  SELECT id FROM events
  WHERE name = 'Krasniqi Open Primes' AND event_date = DATE '2026-12-20'
), ath AS (
  SELECT id, gender, is_active, btrim(first_name) || ' ' || btrim(last_name) AS nom_affiche,
         ' ' || btrim(regexp_replace(lower(translate(first_name || ' ' || last_name, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) || ' ' AS n
  FROM athletes
), d AS (
  SELECT draw.*, btrim(regexp_replace(lower(translate(nom, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_nom, btrim(regexp_replace(lower(translate(split_part(prenom, ' ', 1), 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_prenom,
         btrim(regexp_replace(lower(translate(nom_site, 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ-’.', 'aaaaaaceeeeiiiinooooouuuuyyaaaaaaceeeeiiiinooooouuuuy   ')), '\s+', ' ', 'g')) AS n_site
  FROM draw
), paires AS (
  SELECT d.nom, d.prenom, a.id AS athlete_id, a.nom_affiche,
         count(*) OVER (PARTITION BY d.nom, d.prenom) AS nb
  FROM d JOIN ath a ON a.is_active AND a.gender = d.genre AND (
       (d.nom_site IS NOT NULL AND a.n = ' ' || d.n_site || ' ')
    OR (d.nom_site IS NULL AND a.n LIKE '% ' || d.n_nom || ' %' AND a.n LIKE '% ' || d.n_prenom || '%'))
), m AS (
  SELECT d.*, p.athlete_id, p.nom_affiche
  FROM d LEFT JOIN paires p ON p.nom = d.nom AND p.prenom = d.prenom AND p.nb = 1
)
SELECT
  CASE
    WHEN (SELECT count(*) FROM ev) <> 1 THEN '0. EVENEMENT INTROUVABLE'
    WHEN r.id IS NOT NULL AND (r.age_category, r.weight_category, r.final_rank, r.matches_won)
         IS DISTINCT FROM (m.age, m.poids, m.place, m.victoires) THEN '1. ECART, NON MODIFIE'
    WHEN r.id IS NOT NULL THEN '3. SAISI'
    WHEN m.nom_site IS NOT NULL OR c.proches IS NOT NULL THEN '2. A VERIFIER'
    ELSE '4. Absent de la base'
  END AS statut,
  m.nom || ' ' || m.prenom AS draw,
  m.nom_affiche AS athlete_site,
  m.age || ' ' || m.genre || ' ' || m.poids AS categorie,
  m.place, m.victoires, r.points_earned AS points,
  CASE WHEN r.id IS NULL THEN c.proches END AS noms_proches
FROM m
LEFT JOIN ev ON true
LEFT JOIN results r ON r.athlete_id = m.athlete_id AND r.event_id = ev.id
LEFT JOIN LATERAL (
  SELECT string_agg(a.nom_affiche || CASE WHEN a.is_active THEN '' ELSE ' (inactif)' END, ', ') AS proches
  FROM ath a WHERE a.gender = m.genre AND a.n LIKE '% ' || left(m.n_nom, 5) || '%'
) c ON true
ORDER BY 1, m.age, m.genre, m.poids, m.place;
