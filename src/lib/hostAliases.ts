/**
 * Duplicate presenter rows created by older seed scripts.
 *
 * Each alias points to the row that actually owns the imported episodes. This
 * only merges identical names; it never moves فاهم / بدون ورق or any other
 * distinct show to a different presenter.
 */
const HOST_ALIASES: Record<string, string> = {
  'tareq-alsuwaidan': 'tareq-al-suwaidan',
  'yasser-alhazimi': 'yasser-hizimi',
  'yasser-hazimi': 'yasser-hizimi',
  'mustafa-mahmoud': 'mostafa-mahmoud',
  'ahmad-al-shugairi': 'ahmed-al-shugairi',
};

export const REMOVED_HOST_SLUGS = new Set(['abdulhamid-almuhajir']);

export function isRemovedHostSlug(slug?: string | null) {
  return REMOVED_HOST_SLUGS.has((slug || '').toLowerCase());
}

export function canonicalHostSlug(slug?: string | null): string {
  if (!slug) return '';
  return HOST_ALIASES[slug] || slug;
}

