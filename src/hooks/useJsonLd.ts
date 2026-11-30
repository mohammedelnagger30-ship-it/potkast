import { useEffect } from 'react';

/** Keeps a single, route-owned JSON-LD block in <head> without duplicate tags. */
export function useJsonLd(id: string, data: Record<string, unknown>): void {
  useEffect(() => {
    let script = document.getElementById(id) as HTMLScriptElement | null;
    if (!script) {
      script = document.createElement('script');
      script.type = 'application/ld+json';
      script.id = id;
      document.head.appendChild(script);
    }
    script.textContent = JSON.stringify(data);
    return () => {
      script?.remove();
    };
  }, [id, data]);
}
