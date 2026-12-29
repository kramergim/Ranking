import { supabase } from '@/lib/supabase/client';

// Shows or hides a selection on the public site. Athletes and decisions are kept.
export async function setSelectionPublished(id: string, isPublished: boolean) {
  const { data, error } = await supabase
    .from('selection_events')
    .update(isPublished ? { is_published: true, published_at: new Date().toISOString() } : { is_published: false })
    .eq('id', id)
    .select('id');

  if (error) throw error;
  // Without the right role, the database updates nothing and returns no error
  if (!data || data.length === 0) throw new Error('Modification refusée : vérifie que tu es connecté.');
}
