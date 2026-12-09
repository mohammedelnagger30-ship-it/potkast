/**
 * Normalise podcast audio URLs before they reach an <audio> element, the
 * downloader or the Android notification.
 *
 * Public RSS feeds regularly advertise plain `http://` files even when the
 * same bytes are served over TLS. On the https web app the browser blocks
 * those as mixed content, and the Android WebView blocks them as cleartext
 * (we disable cleartext in network_security_config.xml), so a play button
 * would spin forever with no explanation. Very few publishers actually need
 * cleartext, and the hosts we verified (app.mixfm-sa.com, dts.podtrac.com)
 * answer `206 Partial Content` over https, so upgrading is the safe default.
 */

const HTML_ENTITIES: Array<[RegExp, string]> = [
  [/&amp;amp;/gi, '&'],
  [/&amp;/gi, '&'],
  [/&#38;/gi, '&'],
  [/&#x26;/gi, '&'],
];

export function normalizeAudioUrl(url?: string | null): string {
  let value = (url || '').trim();
  for (const [pattern, replacement] of HTML_ENTITIES) {
    value = value.replace(pattern, replacement);
  }
  if (!value) return '';
  if (/^http:\/\//i.test(value)) return `https://${value.slice('http://'.length)}`;
  return value;
}

/** True when the stored URL would be blocked on a secure page or WebView. */
export function isInsecureAudioUrl(url?: string | null): boolean {
  return /^http:\/\//i.test((url || '').trim());
}

/**
 * Turn a protocol-relative or whitespace-padded URL into something the player
 * can use, without touching already local (capacitor/blob/file) sources.
 */
export function isPlayableAudioUrl(url?: string | null): boolean {
  const value = normalizeAudioUrl(url);
  if (!value) return false;
  return /^(https|blob|data|file|content):/i.test(value)
    || value.startsWith('/')
    || value.startsWith('_capacitor_');
}
