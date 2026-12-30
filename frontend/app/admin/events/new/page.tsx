'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { supabase } from '@/lib/supabase/client';
import { AGE_GROUPS, CIRCUITS, CURRENT_SEASON } from '@/lib/season';
import { DrawLink, cleanDraws } from '@/lib/draws';
import DrawsField from '../DrawsField';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';

export default function NewEventPage() {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [formData, setFormData] = useState({
    name: '',
    start_date: '',
    end_date: '',
    date_tbd: false,
    city: '',
    country: '',
    event_type: 'Tournoi',
    level: '',
    circuit: '',
    age_groups: '',
    coefficient: 1,
    description: '',
    info_url: '',
    draws: [] as DrawLink[],
    is_published: false,
  });

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);

    try {
      // The database needs a date for the season: 31 December while it is unknown
      const eventDate = formData.date_tbd ? `${CURRENT_SEASON}-12-31` : formData.start_date;
      const year = new Date(eventDate).getFullYear();
      const draws = cleanDraws(formData.draws);

      const { error: insertError } = await supabase.from('events').insert([
        {
          name: formData.name,
          start_date: formData.date_tbd ? null : formData.start_date,
          end_date: formData.date_tbd ? null : formData.end_date || formData.start_date,
          event_date: eventDate, // Keep for compatibility
          city: formData.city || null,
          country: formData.country || null,
          event_type: formData.event_type,
          level: formData.level || null,
          ...(formData.circuit ? { circuit: formData.circuit } : {}),
          ...(formData.age_groups ? { age_groups: formData.age_groups } : {}),
          coefficient: Math.round(formData.coefficient),
          description: formData.description || null,
          info_url: formData.info_url || null,
          draws_url: draws[0]?.url || null,
          ...(draws.length > 1 || draws[0]?.label ? { draws_links: draws } : {}),
          is_published: formData.is_published,
          year,
        },
      ]);

      if (insertError) throw insertError;

      router.push('/admin/events');
      router.refresh();
    } catch (err: any) {
      setError(err.message || 'Erreur lors de la création');
      setLoading(false);
    }
  };

  return (
    <div>
      <div className="mb-6">
        <Link
          href="/admin/events"
          className="inline-flex items-center text-sm text-gray-600 hover:text-gray-900"
        >
          <ArrowLeft className="w-4 h-4 mr-1" />
          Retour à la liste
        </Link>
        <h1 className="text-3xl font-bold text-gray-900 mt-2">
          Nouvel événement
        </h1>
      </div>

      <div className="bg-white rounded-lg shadow p-6">
        <form onSubmit={handleSubmit} className="space-y-6">
          {error && (
            <div className="rounded-md bg-red-50 p-4">
              <p className="text-sm text-red-800">{error}</p>
            </div>
          )}

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="md:col-span-2">
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Nom de l'événement *
              </label>
              <input
                type="text"
                required
                value={formData.name}
                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div className="md:col-span-2 flex items-center">
              <input
                type="checkbox"
                id="date_tbd"
                checked={formData.date_tbd}
                onChange={(e) => setFormData({ ...formData, date_tbd: e.target.checked })}
                className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
              />
              <label htmlFor="date_tbd" className="ml-2 block text-sm text-gray-700">
                Date à confirmer (le site affiche « Date to be confirmed »)
              </label>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Date de début *
              </label>
              <input
                type="date"
                required={!formData.date_tbd}
                disabled={formData.date_tbd}
                value={formData.date_tbd ? '' : formData.start_date}
                onChange={(e) => setFormData({ ...formData, start_date: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Date de fin
              </label>
              <input
                type="date"
                disabled={formData.date_tbd}
                value={formData.date_tbd ? '' : formData.end_date}
                onChange={(e) => setFormData({ ...formData, end_date: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
              <p className="text-xs text-gray-500 mt-1">Si vide, utilisera la date de début</p>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Ville
              </label>
              <input
                type="text"
                value={formData.city}
                onChange={(e) => setFormData({ ...formData, city: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Pays
              </label>
              <input
                type="text"
                value={formData.country}
                onChange={(e) => setFormData({ ...formData, country: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Type d'événement *
              </label>
              <select
                required
                value={formData.event_type}
                onChange={(e) => setFormData({ ...formData, event_type: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              >
                <option value="Tournoi">Tournoi</option>
                <option value="Championnat">Championnat</option>
                <option value="Coupe">Coupe</option>
                <option value="Open">Open</option>
              </select>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Niveau
              </label>
              <select
                value={formData.level}
                onChange={(e) => setFormData({ ...formData, level: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              >
                <option value="">-- Sélectionner --</option>
                <option value="National">National</option>
                <option value="International">International</option>
                <option value="G1">G1</option>
                <option value="G2">G2</option>
                <option value="G3">G3</option>
                <option value="G4">G4</option>
                <option value="G8">G8</option>
                <option value="G10">G10</option>
                <option value="G12">G12</option>
                <option value="E1">E1</option>
                <option value="E2">E2</option>
                <option value="E3">E3</option>
                <option value="E4">E4</option>
                <option value="E5">E5</option>
                <option value="E6">E6</option>
              </select>
            </div>

            <div>
              <span className="block text-sm font-medium text-gray-700 mb-1">Catégories d&apos;âge</span>
              <div className="flex gap-4 py-2">
                {AGE_GROUPS.map((g) => (
                  <label key={g.code} className="inline-flex items-center gap-2 text-sm text-gray-700">
                    <input
                      type="checkbox"
                      checked={formData.age_groups.includes(g.code)}
                      onChange={(e) =>
                        setFormData({
                          ...formData,
                          age_groups: AGE_GROUPS.map((x) => x.code)
                            .filter((code) => (code === g.code ? e.target.checked : formData.age_groups.includes(code)))
                            .join(''),
                        })
                      }
                      className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                    />
                    {g.label}
                  </label>
                ))}
              </div>
              <p className="text-xs text-gray-500">Affiche les carrés C / J / S et complète la description</p>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Type pour la participation
              </label>
              <select
                value={formData.circuit}
                onChange={(e) => setFormData({ ...formData, circuit: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              >
                <option value="">-- Sélectionner --</option>
                {CIRCUITS.map((c) => (
                  <option key={c.value} value={c.value}>{c.label}</option>
                ))}
              </select>
              <p className="text-xs text-gray-500 mt-1">Sans effet sur les points</p>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Coefficient *
              </label>
              <input
                type="number"
                step="1"
                min="1"
                required
                value={formData.coefficient}
                onChange={(e) => setFormData({ ...formData, coefficient: parseInt(e.target.value) })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
              <p className="text-xs text-gray-500 mt-1">Nombre entier uniquement</p>
            </div>

            <div className="md:col-span-2">
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Description
              </label>
              <textarea
                rows={3}
                value={formData.description}
                onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Competition Information URL
              </label>
              <input
                type="url"
                value={formData.info_url}
                onChange={(e) => setFormData({ ...formData, info_url: e.target.value })}
                placeholder="https://..."
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <DrawsField value={formData.draws} onChange={(draws) => setFormData({ ...formData, draws })} />

            <div className="flex items-center">
              <input
                type="checkbox"
                id="is_published"
                checked={formData.is_published}
                onChange={(e) => setFormData({ ...formData, is_published: e.target.checked })}
                className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
              />
              <label htmlFor="is_published" className="ml-2 block text-sm text-gray-700">
                Publier l'événement
              </label>
            </div>
          </div>

          <div className="flex justify-end space-x-3 pt-4 border-t">
            <Link
              href="/admin/events"
              className="px-4 py-2 border border-gray-300 rounded-lg text-gray-700 hover:bg-gray-50"
            >
              Annuler
            </Link>
            <button
              type="submit"
              disabled={loading}
              className="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 disabled:opacity-50"
            >
              {loading ? 'Création...' : 'Créer l\'événement'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
