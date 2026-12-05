/**
 * Tiny hand-off between the audio player and the YouTube video player.
 *
 * Only one medium should be audible at a time. The providers do not import each
 * other (that would create a cycle), so they announce playback with DOM events.
 */
export const AUDIO_STARTED_EVENT = 'sada:audio-started';
export const VIDEO_STARTED_EVENT = 'sada:video-started';

export function announceAudioStarted(): void {
  window.dispatchEvent(new Event(AUDIO_STARTED_EVENT));
}

export function announceVideoStarted(): void {
  window.dispatchEvent(new Event(VIDEO_STARTED_EVENT));
}
