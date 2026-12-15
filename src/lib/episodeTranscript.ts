export interface EpisodeTranscriptSegment {
  start_ms: number;
  end_ms: number;
  content: string;
}

const MAX_TRANSCRIPT_BYTES = 4 * 1024 * 1024;
const MAX_TRANSCRIPT_SEGMENTS = 30000;
const MAX_SEGMENT_TEXT_LENGTH = 3000;

function parseTimestamp(value: string): number | null {
  const parts = value.trim().replace(',', '.').split(':');
  if (parts.length < 2 || parts.length > 3) return null;

  const secondsPart = parts.pop() || '';
  const [wholeSeconds, fraction = ''] = secondsPart.split('.');
  const seconds = Number(wholeSeconds);
  const minutes = Number(parts.pop());
  const hours = parts.length === 1 ? Number(parts[0]) : 0;
  if (
    !Number.isInteger(seconds)
    || seconds < 0
    || seconds >= 60
    || !Number.isInteger(minutes)
    || minutes < 0
    || minutes >= 60
    || !Number.isInteger(hours)
    || hours < 0
    || (fraction && !/^\d{1,3}$/.test(fraction))
  ) return null;

  const milliseconds = Number(fraction.padEnd(3, '0') || 0);
  return ((hours * 60 + minutes) * 60 + seconds) * 1000 + milliseconds;
}

export function parseEpisodeTranscript(raw: string, durationSeconds?: number): EpisodeTranscriptSegment[] {
  if (new TextEncoder().encode(raw).byteLength > MAX_TRANSCRIPT_BYTES) {
    throw new Error('حجم ملف التفريغ يتجاوز الحد المسموح (4 ميجابايت).');
  }

  const blocks = raw.replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n').split(/\n\s*\n/);
  const segments: EpisodeTranscriptSegment[] = [];

  for (const block of blocks) {
    const lines = block.split('\n');
    const timingLineIndex = lines.findIndex((line) => line.includes('-->'));
    if (timingLineIndex < 0) continue;

    const timing = lines[timingLineIndex].split('-->');
    const startToken = timing[0]?.trim();
    const endToken = timing[1]?.trim().split(/\s+/)[0];
    const startMs = startToken ? parseTimestamp(startToken) : null;
    const endMs = endToken ? parseTimestamp(endToken) : null;
    const content = lines
      .slice(timingLineIndex + 1)
      .join(' ')
      .replace(/<[^>]*>/g, '')
      .replace(/&nbsp;/gi, ' ')
      .replace(/&amp;/gi, '&')
      .replace(/&lt;/gi, '<')
      .replace(/&gt;/gi, '>')
      .replace(/&quot;/gi, '"')
      .replace(/&#39;/gi, "'")
      .replace(/\s+/g, ' ')
      .trim();

    if (startMs === null || endMs === null || endMs <= startMs) {
      throw new Error(`توقيت غير صالح في المقطع ${segments.length + 1}.`);
    }
    if (durationSeconds && durationSeconds > 0 && endMs > durationSeconds * 1000) {
      throw new Error(`نهاية المقطع ${segments.length + 1} تتجاوز مدة الحلقة.`);
    }
    if (!content || content.length > MAX_SEGMENT_TEXT_LENGTH) {
      throw new Error(`نص المقطع ${segments.length + 1} فارغ أو أطول من المسموح.`);
    }
    segments.push({ start_ms: startMs, end_ms: endMs, content });
    if (segments.length > MAX_TRANSCRIPT_SEGMENTS) {
      throw new Error('عدد المقاطع يتجاوز الحد المسموح.');
    }
  }

  if (segments.length === 0) {
    throw new Error('لم يتم العثور على مقاطع بتوقيتات صالحة في ملف VTT أو SRT.');
  }

  segments.sort((left, right) => left.start_ms - right.start_ms);
  if (segments.some((segment, index) => index > 0 && segment.start_ms === segments[index - 1].start_ms)) {
    throw new Error('يوجد أكثر من مقطع يبدأ في التوقيت نفسه.');
  }
  return segments;
}

export function normalizeTranscriptSearch(value: string): string {
  return value
    .normalize('NFKC')
    .replace(/[\u064B-\u065F\u0670]/g, '')
    .replace(/[إأآ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/\s+/g, ' ')
    .trim()
    .toLocaleLowerCase('ar');
}

function formatTimestamp(milliseconds: number): string {
  const hours = Math.floor(milliseconds / 3600000);
  const minutes = Math.floor((milliseconds % 3600000) / 60000);
  const seconds = Math.floor((milliseconds % 60000) / 1000);
  const remainder = milliseconds % 1000;
  return `${String(hours).padStart(2, '0')}:${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}.${String(remainder).padStart(3, '0')}`;
}

export function formatEpisodeTranscript(segments: EpisodeTranscriptSegment[]): string {
  return `WEBVTT\n\n${segments.map((segment) => (
    `${formatTimestamp(segment.start_ms)} --> ${formatTimestamp(segment.end_ms)}\n${segment.content}`
  )).join('\n\n')}`;
}
