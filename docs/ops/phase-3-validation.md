# Phase 3 validation

## Automated checks

Run after every production build:

```bash
npm run lint
npm run typecheck
npm run build
npm run check:performance
npm run test:e2e -- --workers=1
npm run release:check
```

The Playwright suite covers:

- 320px and 1920px layouts.
- Horizontal overflow.
- Signup labels and live error announcements.
- Mobile navigation and search.
- Nested interactive links.
- 200% text scaling.

## Browser measurements

Run on the deployed public URL for the lowest-publication device profile:

- Lighthouse mobile, `/` and `/progress`.
- Record LCP, CLS, INP, TTFB and FCP.
- Repeat three times and keep the median.
- Compare against the Performance and Accessibility categories.

The app also records LCP, CLS, INP, FCP and TTFB locally in `sessionStorage`
without cookies or a third-party analytics endpoint. These values are diagnostic
and must not replace a Lighthouse or real-device field measurement.

## Real-device checklist

Test with Arabic RTL enabled on at least:

- One 320–360px Android screen.
- One modern iPhone.
- One Android WebView with text scaling enabled.
- One desktop 1920px display.
- VoiceOver or TalkBack for signup and navigation.

Verify signup, account menu, filters, podcast cards, playback, dark mode,
text scaling, safe-area padding and bottom navigation. Record failures with
device model, OS version, browser/WebView version and viewport size.
