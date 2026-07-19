# CLAUDE.md

Guide de contexte pour Claude Code sur le projet **Swiss Taekwondo — Ranking & Sélection**.
Pour la description complète et à jour, voir **`PROJECT_CONTEXT.md`** (source de vérité).

## En une phrase
Plateforme web (Next.js + Supabase) de gestion du ranking national et des sélections d'athlètes pour Swiss Taekwondo : saisie de résultats, calcul automatique de points, snapshots mensuels publiés, gestion des sélections.

## Stack
- **Backend** : Supabase (PostgreSQL + Auth + RLS + Storage + Edge Functions Deno). La logique métier vit surtout en SQL (vues + fonctions).
- **Frontend** (`frontend/`) : Next.js 14 (App Router) + TypeScript + TailwindCSS + TanStack Query + `@supabase/auth-helpers-nextjs`. Icônes `lucide-react`, partage image `html2canvas`.

## Repères de code
- Frontend : `frontend/app/` — routes publiques dans `(public)/` (rankings, competitions, selections), admin dans `admin/` (athletes, events, results, rankings=snapshots, selections, banners, settings, points-overview).
- Auth admin : `frontend/middleware.ts` (protège `/admin`, vérifie session + rôle).
- Accès Supabase : `frontend/lib/supabase/{client,server}.ts`.
- SQL : schéma/vues/policies dans `supabase/`, migrations dans `supabase/migrations/`.

## Règle de calcul des points (autoritative)
Fichier : `supabase/migrations/final_points_calculation.sql`.
```
total_points = current_year_points + carry_over_points + hub_bonus_points
```
- **carry_over** = 40 % de `last_year_pts` (ou 20 % en 1re année de catégorie si ≥ 5 pts en tournois coef ≥ 2, sinon 0 %).
- **hub_bonus** = +5 si `hub_level` valide.
- `points_earned` par résultat = base(place) + matchs_gagnés × bonus, × coefficient ; médaille invalidée si < 3 victoires.

## Rôles & sécurité
`public` (lecture des données publiées uniquement) · `selector` (+ ranking live) · `admin` (tout). RLS Supabase : le public ne voit que `is_published = true`.

## Conventions & pièges
- **Le code fait foi.** Les `README.md` / `ARCHITECTURE.md` d'origine sont obsolètes (mentionnent Vite / frontend non créé) — ne pas s'y fier.
- Nombreux scripts `fix_*` / `diagnose_*` à la racine = itérations de débogage historiques, pas la source de vérité.
- `USER_GUIDE.md` dit « Swiss Judo » par erreur : c'est bien du Taekwondo.
- Tests d'intégrité : `SELECT * FROM check_data_integrity();`

## Commandes utiles
```bash
cd frontend && npm run dev      # lancer le frontend
cd frontend && npm run build    # build de prod
supabase db push                # appliquer les migrations
```
