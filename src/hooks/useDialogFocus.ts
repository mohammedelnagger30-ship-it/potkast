import { useEffect, useRef } from 'react';

/**
 * Small, dependency-free focus trap for a single conditionally rendered dialog.
 *
 * - Keeps Tab/Shift+Tab inside the dialog while `open` is true.
 * - Moves focus into the dialog on open and back to the opener on close.
 * - Calls `onEscape` unless the event was already handled by a child.
 * - Makes background siblings `inert` (never an ancestor of the dialog), so
 *   screen readers and pointer/tab navigation cannot reach the page behind it.
 * - Uses `preventScroll` when the OS asks for reduced motion, avoiding the
 *   smooth-scroll animation that focus() otherwise triggers.
 */
interface UseDialogFocusOptions {
  open: boolean;
  onEscape?: () => void;
}

const FOCUSABLE_SELECTOR = [
  'a[href]',
  'button:not([disabled])',
  'input:not([disabled]):not([type="hidden"])',
  'select:not([disabled])',
  'textarea:not([disabled])',
  '[tabindex]:not([tabindex="-1"])',
  '[contenteditable="true"]',
].join(',');

function focusableIn(root: HTMLElement): HTMLElement[] {
  return Array.from(root.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR))
    .filter((element) => (
      !element.hasAttribute('inert')
      && !element.closest('[inert]')
      && element.getClientRects().length > 0
    ));
}

/** Inert every sibling on the way up to <body>, leaving the dialog's own chain alone. */
function inertBackground(dialog: HTMLElement): () => void {
  const marked: Element[] = [];
  let node: HTMLElement | null = dialog;

  while (node && node !== document.body) {
    const parent: HTMLElement | null = node.parentElement;
    if (!parent) break;
    for (const sibling of Array.from(parent.children) as HTMLElement[]) {
      if (sibling === node || sibling.hasAttribute('inert')) continue;
      sibling.setAttribute('inert', '');
      marked.push(sibling);
    }
    node = parent;
  }

  return () => {
    for (const element of marked) element.removeAttribute('inert');
  };
}

export function useDialogFocus({ open, onEscape }: UseDialogFocusOptions) {
  const dialogRef = useRef<HTMLDivElement | null>(null);
  const openerRef = useRef<HTMLElement | null>(null);
  // Keep the callback fresh without re-running the effect (and re-focusing)
  // on every parent render — callers usually pass an inline function.
  const onEscapeRef = useRef(onEscape);
  onEscapeRef.current = onEscape;

  useEffect(() => {
    if (!open) return undefined;
    const dialog = dialogRef.current;
    if (!dialog) return undefined;

    const active = document.activeElement;
    if (active instanceof HTMLElement && !dialog.contains(active)) openerRef.current = active;

    const reducedMotion = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ?? false;
    const focusOptions: FocusOptions = { preventScroll: reducedMotion };
    // A fallback target keeps Tab trapped even when the dialog has no controls.
    const hadTabIndex = dialog.hasAttribute('tabindex');
    if (!hadTabIndex) dialog.setAttribute('tabindex', '-1');

    const undoInert = inertBackground(dialog);
    (focusableIn(dialog)[0] ?? dialog).focus(focusOptions);

    const onKeyDown = (event: KeyboardEvent) => {
      // A child that already handled the key wins (React handlers run before
      // this document-level listener because they bubble through #root first).
      if (event.defaultPrevented) return;

      if (event.key === 'Escape') {
        event.preventDefault();
        onEscapeRef.current?.();
        return;
      }
      if (event.key !== 'Tab') return;

      const items = focusableIn(dialog);
      const current = document.activeElement;
      if (items.length === 0) {
        event.preventDefault();
        dialog.focus(focusOptions);
        return;
      }
      const first = items[0];
      const last = items[items.length - 1];
      if (!current || !dialog.contains(current)) {
        event.preventDefault();
        (event.shiftKey ? last : first).focus(focusOptions);
      } else if (event.shiftKey && current === first) {
        event.preventDefault();
        last.focus(focusOptions);
      } else if (!event.shiftKey && current === last) {
        event.preventDefault();
        first.focus(focusOptions);
      }
    };
    // Bubble phase: a control inside the dialog may handle Escape itself.
    document.addEventListener('keydown', onKeyDown);

    return () => {
      document.removeEventListener('keydown', onKeyDown);
      undoInert();
      if (!hadTabIndex) dialog.removeAttribute('tabindex');
      const opener = openerRef.current;
      openerRef.current = null;
      if (opener?.isConnected) opener.focus(focusOptions);
    };
  }, [open]);

  return dialogRef;
}
