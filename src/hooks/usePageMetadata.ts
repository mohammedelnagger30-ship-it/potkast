import { useEffect } from 'react';
import { isWebApp } from '@/lib/platform';

function setMeta(attribute: 'name' | 'property', key: string, content: string): void {
  let meta = document.querySelector<HTMLMetaElement>(`meta[${attribute}="${key}"]`);
  if (!meta) {
    meta = document.createElement('meta');
    meta.setAttribute(attribute, key);
    document.head.appendChild(meta);
  }
  meta.content = content;
}

/**
 * Route-aware title and social metadata. The website is a public product, so
 * tabs, bookmarks and link previews must describe the page that is actually
 * open. VITE_SITE_URL is optional; when absent the live web origin is used.
 */
export function usePageMetadata(title: string, description: string): void {
  useEffect(() => {
    const fullTitle = `${title} | صدى`;
    document.title = fullTitle;
    setMeta('name', 'description', description);
    setMeta('property', 'og:title', fullTitle);
    setMeta('property', 'og:description', description);
    setMeta('name', 'twitter:title', fullTitle);
    setMeta('name', 'twitter:description', description);

    if (!isWebApp) return;

    const configured = import.meta.env.VITE_SITE_URL;
    const origin = String(configured || window.location.origin).replace(/\/+$/, '');
    const pageUrl = `${origin}${window.location.pathname}`;

    let canonical = document.querySelector<HTMLLinkElement>('link[rel="canonical"]');
    if (!canonical) {
      canonical = document.createElement('link');
      canonical.rel = 'canonical';
      document.head.appendChild(canonical);
    }
    canonical.href = pageUrl;

    setMeta('property', 'og:url', pageUrl);
    setMeta('property', 'og:image', `${origin}/icon-512.png`);
    setMeta('name', 'twitter:image', `${origin}/icon-512.png`);
  }, [title, description]);
}
