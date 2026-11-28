import { supabase } from './supabase';
import type { Category, Host, HostSocialLinks } from '@/types/podcast';

/**
 * One aggregated read for /hosts, cached across navigations and page reloads
 * within the same browser tab. The old nested PostgREST query cost ~2.3 s of
 * database time and was repeated every time the page mounted.
 */
export interface HostCatalogRow extends Host {
  podcasts_count: number;
  episodes_count: number;
  total_plays: number;
  avg_rating: number;
  categories: string[];
}

type CacheEntry = { at: number; rows: HostCatalogRow[] };

const CACHE_KEY = 'sada:host-catalog:v1';
const TTL_MS = 5 * 60 * 1000;

let memoryCache: CacheEntry | null = null;
let inFlight: Promise<HostCatalogRow[]> | null = null;

const isFresh = (entry: CacheEntry | null): entry is CacheEntry =>
  !!entry && Date.now() - entry.at < TTL_MS;

function readCache(): HostCatalogRow[] | null {
  if (isFresh(memoryCache)) return memoryCache.rows;
  try {
    const raw = sessionStorage.getItem(CACHE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as CacheEntry;
      if (isFresh(parsed)) {
        memoryCache = parsed;
        return parsed.rows;
      }
    }
  } catch {
    // Corrupt or unavailable sessionStorage must never block the page.
  }
  return null;
}

function writeCache(rows: HostCatalogRow[]) {
  memoryCache = { at: Date.now(), rows };
  try {
    sessionStorage.setItem(CACHE_KEY, JSON.stringify(memoryCache));
  } catch {
    // Storage quota/private mode: in-memory cache still works.
  }
}

export function clearHostCatalogCache() {
  memoryCache = null;
  try {
    sessionStorage.removeItem(CACHE_KEY);
  } catch {
    // ignore
  }
}

export async function loadHostCatalog(): Promise<HostCatalogRow[]> {
  const cached = readCache();
  if (cached) return cached;
  if (inFlight) return inFlight;

  inFlight = (async () => {
    const { data, error } = await supabase.rpc('host_catalog');
    if (error) throw error;

    const rows = ((data || []) as unknown as Record<string, unknown>[]).map(
      (raw): HostCatalogRow => ({
        ...(raw as unknown as Host),
        category: (raw.category as Category | null) || undefined,
        social_links: (raw.social_links as HostSocialLinks | null) || {},
        categories: Array.isArray(raw.categories)
          ? raw.categories.filter((value): value is string => typeof value === 'string')
          : [],
        podcasts_count: Number(raw.podcasts_count) || 0,
        episodes_count: Number(raw.episodes_count) || 0,
        total_plays: Number(raw.total_plays) || 0,
        avg_rating: Number(raw.avg_rating) || 0,
      })
    );

    writeCache(rows);
    return rows;
  })();

  try {
    return await inFlight;
  } finally {
    inFlight = null;
  }
}
