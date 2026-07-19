# PROJECT_CONTEXT — Swiss Taekwondo · Ranking & Sélection

> Document de référence décrivant l'**état réel actuel** du projet (pas la vision d'origine).
> À relire en début de chaque nouvelle session pour reprendre le contexte instantanément.
> Dernière mise à jour : 2026-07-19.

---

## 1. À quoi sert l'application

Plateforme web (pensée mobile / PWA) pour **Swiss Taekwondo** permettant de :

- saisir les résultats de tournois (place finale + matchs gagnés + détail des matchs) ;
- **calculer automatiquement des points** selon des règles configurables et versionnées ;
- afficher un **ranking live** temps réel (interne) et publier des **snapshots mensuels** figés et officiels ;
- gérer les **sélections** d'athlètes pour les grandes compétitions (critères d'éligibilité → évaluation → décisions).

### Rôles utilisateurs
| Rôle | Peut faire |
|------|-----------|
| **public** (anonyme) | Lecture des snapshots publiés, profils athlètes, sélections publiées |
| **selector** | + voir le ranking live (données temps réel non publiées) |
| **admin** | Accès total : athlètes, événements, résultats, règles, snapshots, sélections, réglages |

Sécurité : le public ne voit **que** ce qui a `is_published = true`. Tout repose sur les policies **RLS** de Supabase + le `middleware.ts` côté frontend qui protège `/admin`.

---

## 2. Stack technique réelle

> ⚠️ Les anciens `README.md` / `ARCHITECTURE.md` datent des débuts et mentionnent Vite / « frontend à créer ». **C'est obsolète.** L'état réel est ci-dessous.

**Backend — Supabase**
- PostgreSQL (~13 tables) + Auth + Row Level Security + Storage (photos, PDF) + Edge Functions (Deno).
- Toute la logique de calcul vit en SQL (vues + fonctions), pas seulement dans les Edge Functions.

**Frontend — `frontend/`**
- **Next.js 14** (App Router) + **TypeScript**
- **TailwindCSS** (accent Swiss Red `#DC2626`)
- **TanStack Query** (`@tanstack/react-query`) pour le cache Supabase
- `@supabase/supabase-js` + `@supabase/auth-helpers-nextjs`
- `lucide-react` (icônes), `html2canvas` (export/partage d'images)
- Auth admin via `middleware.ts` (matcher `/admin/:path*`) : vérifie la session puis le rôle (`admin`/`selector`).

---

## 3. Modèle de données (tables principales)

`profiles` (rôle) · `athletes` · `events` (tournois, `coefficient`) · `results` (place + matchs gagnés + `points_earned`) · `matches` (détail) · `scoring_rules` (formule JSONB versionnée) · `ranking_snapshots` + `ranking_snapshot_data` (figés/immuables) · `selection_events` + `eligibility_criteria` + `eligible_athletes` + `selection_decisions` · `audit_log`.

Colonnes ajoutées au fil de l'évolution : `athletes.hub_level`, `athletes.last_year_pts`, `athletes.photo_url`, `athletes.birth_year` ; `ranking_snapshot_data.carry_over_points`, `.hub_bonus_points`, `.photo_url`, `.hub_level` ; table `hero_banners`.

---

## 4. Cœur métier : le calcul des points (RÈGLE ACTUELLE)

Fichier faisant autorité : `supabase/migrations/final_points_calculation.sql` (remplace les versions plus anciennes).

```
total_points = current_year_points + carry_over_points + hub_bonus_points
```

- **current_year_points** — somme des `points_earned` sur les événements de l'année en cours.
- **points_earned** (par résultat) = points de base selon la place finale + (matchs gagnés × bonus) × coefficient du tournoi ; règle « médaille invalidée si < 3 victoires ». Coefficients de 1 à ~6 selon le niveau du tournoi.
- **carry_over_points** (report de l'an dernier, sur `last_year_pts`) :
  - **40 %** si l'athlète n'est **pas** dans sa première année de catégorie ;
  - **20 %** si première année **et** ≥ 5 pts gagnés en tournois coefficient ≥ 2 ;
  - **0 %** sinon.
  - (`is_first_year_in_category(birth_year, age_category)` est une fonction SQL dédiée.)
- **hub_bonus_points** — **+5** si `hub_level` est renseigné et valide (non nul, ≠ '', ≠ '-', pas de '--').

Le ranking global est un `ROW_NUMBER()` trié par `total_points` décroissant (vue `ranking_live`).

---

## 5. Structure du frontend (`frontend/app/`)

**Public — `(public)/`**
- `rankings/` — classement publié + filtres (âge/poids/genre/club), sélecteur de snapshot, partage (`ShareButtonsPanel`), popup d'explication carryover.
- `rankings/[athleteId]/` — page profil athlète (hero points, photo, historique compétitions, breakdown des points).
- `competitions/` — liste publique des compétitions + panneau de résultats.
- `selections/` + `selections/[id]/` — sélections publiées, critères, table d'allocation de points.

**Admin — `admin/`** (protégé par middleware)
- `athletes/` (+ `new`, `[id]/edit`, `upload` import) · `events/` · `results/` · `rankings/` (= gestion des snapshots) · `selections/` · `banners/` (bannières hero) · `settings/`.
- `points-overview/` — **vue matrice** (athlètes × compétitions, heatmap couleur) avec modes Matrix / Athletes / Competitions et un drawer de détail par athlète.

**Auth** — `auth/login/` + `api/auth/login/route.ts`.
**Lib** — `lib/supabase/{client,server}.ts`, `lib/auth/{serverAuth,rateLimit}.ts`, `lib/design-tokens.ts`.

---

## 6. Fonctionnalités ajoutées depuis la conception initiale

Report de points 40 %/20 % (carryover) · bonus « Performance Hub » (+5) · calcul/mise à jour automatique de la catégorie d'âge · photos d'athlètes (Supabase Storage) · bannières hero configurables · vue matrice points-overview · boutons de partage (image via html2canvas) · page publique compétitions · import d'athlètes · coefficients étendus (jusqu'à ~6).

---

## 7. Points d'attention / dette technique

- **Docs d'origine obsolètes** : se fier à CE document + au code, pas au `README`/`ARCHITECTURE.md` d'origine.
- **Beaucoup de fichiers SQL `fix_*` / `diagnose_*` à la racine** : ce sont des scripts d'itération/débogage (surtout autour des fonctions de snapshot et du calcul de points). Les migrations « propres » sont dans `supabase/migrations/`. Un nettoyage/consolidation serait bénéfique.
- Le fichier `USER_GUIDE.md` parle par erreur de « Swiss Judo » (template) — le projet est bien Taekwondo.
- Plusieurs versions successives de la vue `ranking_live` existent dans l'historique SQL ; la logique de points de référence est celle de la section 4.

---

## 8. Comment reprendre le travail (pour Claude, chaque session)

1. Se faire reconnecter le dossier `ranking` (bouton « Add folder » côté app, ou demander l'accès au dossier).
2. Lire ce `PROJECT_CONTEXT.md` en premier.
3. Pour toute question de calcul de points → `supabase/migrations/final_points_calculation.sql`.
4. Pour l'UI → `frontend/app/` (routes ci-dessus).
5. En cas de doute entre doc et code → **le code fait foi**.
