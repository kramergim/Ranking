'use client';

import { Plus, Trash2 } from 'lucide-react';
import { DrawLink } from '@/lib/draws';

export default function DrawsField({ value, onChange }: { value: DrawLink[]; onChange: (rows: DrawLink[]) => void }) {
  const rows = value.length > 0 ? value : [{ label: '', url: '' }];
  const update = (index: number, change: Partial<DrawLink>) =>
    onChange(rows.map((row, i) => (i === index ? { ...row, ...change } : row)));

  return (
    <div className="md:col-span-2">
      <span className="block text-sm font-medium text-gray-700 mb-1">Draws</span>
      <datalist id="draw-labels">
        {['Cadets', 'Juniors', 'Seniors', 'Cadets & Juniors', 'Juniors & Seniors', 'Day 1', 'Day 2'].map((label) => (
          <option key={label} value={label} />
        ))}
      </datalist>
      <div className="space-y-2">
        {rows.map((row, index) => (
          <div key={index} className="flex flex-col sm:flex-row gap-2">
            <input
              type="text"
              list="draw-labels"
              value={row.label}
              onChange={(e) => update(index, { label: e.target.value })}
              placeholder="Cadets, Juniors, Day 1..."
              aria-label={`Nom du draw ${index + 1}`}
              className="sm:w-48 px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
            />
            <input
              type="url"
              pattern="https?://.*"
              value={row.url}
              onChange={(e) => update(index, { url: e.target.value })}
              placeholder="https://..."
              aria-label={`Lien du draw ${index + 1}`}
              className="flex-1 px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
            />
            <button
              type="button"
              onClick={() => onChange(rows.filter((_, i) => i !== index))}
              className="self-start sm:self-auto p-2 text-gray-500 hover:text-red-700"
              aria-label={`Retirer le draw ${index + 1}`}
            >
              <Trash2 className="w-4 h-4" />
            </button>
          </div>
        ))}
      </div>
      <button
        type="button"
        onClick={() => onChange([...rows, { label: '', url: '' }])}
        className="mt-2 inline-flex items-center text-sm font-medium text-blue-600 hover:text-blue-800"
      >
        <Plus className="w-4 h-4 mr-1" />
        Ajouter un draw
      </button>
    </div>
  );
}
