// A competition can have several draws (one per age category, one per day...).
export interface DrawLink {
  label: string;
  url: string;
}

const isWebLink = (url: unknown): url is string => typeof url === 'string' && /^https?:\/\//i.test(url);

// Uses events.draws_links, or the older single events.draws_url as a fallback.
export const getDraws = (event: { draws_links?: unknown; draws_url?: string | null }): DrawLink[] => {
  const links = Array.isArray(event.draws_links)
    ? event.draws_links
        .filter((d: any) => isWebLink(d?.url))
        .map((d: any) => ({ label: String(d.label || '').trim(), url: d.url }))
    : [];
  if (links.length > 0) return links;
  return isWebLink(event.draws_url) ? [{ label: '', url: event.draws_url }] : [];
};

// Rows of the admin form, without the empty ones.
export const cleanDraws = (rows: DrawLink[]): DrawLink[] =>
  rows.map((d) => ({ label: d.label.trim(), url: d.url.trim() })).filter((d) => d.url);
