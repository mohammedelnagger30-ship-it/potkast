import {
  createContext, useCallback, useContext, useLayoutEffect, useMemo, useState, type ReactNode,
} from 'react';
import {
  contrastOn, getColorTheme, hexToChannels, readCustomColors, saveCustomColors,
  type ColorTheme, type ColorThemeId, type CustomColors,
} from '@/lib/colorThemes';

type Theme = 'light' | 'dark';

interface ThemeContextValue {
  theme: Theme;
  toggleTheme: () => void;
  setTheme: (theme: Theme) => void;
  colorTheme: ColorThemeId;
  setColorTheme: (id: ColorThemeId) => void;
  customColors: CustomColors;
  setCustomColors: (colors: CustomColors) => void;
  activeTheme: ColorTheme;
}

const ThemeContext = createContext<ThemeContextValue | undefined>(undefined);

export const THEME_KEY = 'sada-theme';
export const COLOR_KEY = 'sada-color-theme';
const LEGACY_THEME_KEY = 'nammy-theme';
const LEGACY_COLOR_KEY = 'nammy-color-theme';
const SHADES = [50, 100, 200, 300, 400, 500, 600, 700, 800, 900, 950];

/**
 * Light migration: prefer the new key, but adopt an existing `nammy-` value
 * once and persist it under the new name. The old key is left in place as a
 * safety net, and the new one always wins from then on.
 */
function readPreference(key: string, legacyKey: string): string | null {
  try {
    const current = localStorage.getItem(key);
    if (current !== null) return current;
    const legacy = localStorage.getItem(legacyKey);
    if (legacy === null) return null;
    localStorage.setItem(key, legacy);
    return legacy;
  } catch {
    // Storage may be blocked (private mode); in-memory state still works.
    return null;
  }
}

export function ThemeProvider({ children }: { children: ReactNode }) {
  const [theme, setThemeState] = useState<Theme>(() => {
    const stored = readPreference(THEME_KEY, LEGACY_THEME_KEY);
    if (stored === 'light' || stored === 'dark') return stored;
    return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  });

  const [colorTheme, setColorThemeState] = useState<ColorThemeId>(() => {
    const stored = readPreference(COLOR_KEY, LEGACY_COLOR_KEY);
    return getColorTheme(stored).id;
  });

  const [customColors, setCustomColorsState] = useState<CustomColors>(() => readCustomColors());
  const activeTheme = useMemo(
    () => getColorTheme(colorTheme, customColors),
    [colorTheme, customColors],
  );

  // useLayoutEffect applies everything before the browser paints — no flash of the wrong theme.
  useLayoutEffect(() => {
    const root = document.documentElement;
    root.classList.toggle('dark', theme === 'dark');
    root.style.colorScheme = theme;
    root.dataset.colorTheme = colorTheme;

    for (const shade of SHADES) {
      root.style.setProperty(`--primary-${shade}`, hexToChannels(activeTheme.primary[shade]));
      root.style.setProperty(`--accent-${shade}`, hexToChannels(activeTheme.accent[shade]));
    }
    for (const shade of [500, 600, 700, 800, 900] as const) {
      root.style.setProperty(
        `--primary-contrast-${shade}`,
        contrastOn(activeTheme.primary[shade]),
      );
      root.style.setProperty(
        `--accent-contrast-${shade}`,
        contrastOn(activeTheme.accent[shade]),
      );
    }
    root.style.setProperty('--primary-contrast', contrastOn(activeTheme.primary[600]));
    root.style.setProperty('--accent-contrast', contrastOn(activeTheme.accent[500]));

    // Keeps the Android status bar / browser toolbar in sync with the chosen theme.
    const meta = document.querySelector<HTMLMetaElement>('meta[name="theme-color"]');
    if (meta) meta.content = activeTheme.primary[theme === 'dark' ? 900 : 600];

    const cap = (window as Window & {
      Capacitor?: {
        isNativePlatform?: () => boolean;
        Plugins?: {
          SystemBars?: { setStyle?: (opts: { style: 'DARK' | 'LIGHT' }) => Promise<void> };
          SystemTheme?: { apply?: (opts: { dark: boolean; color: string }) => Promise<void> };
        };
      };
    }).Capacitor;
    if (cap?.isNativePlatform?.()) {
      const dark = theme === 'dark';
      if (cap.Plugins?.SystemTheme?.apply) {
        void cap.Plugins.SystemTheme.apply({
          dark,
          color: dark ? '#0A0A0A' : '#FAFAFA',
        }).catch(() => undefined);
      } else {
        void cap.Plugins?.SystemBars?.setStyle?.({
          style: dark ? 'DARK' : 'LIGHT',
        })?.catch(() => undefined);
      }
    }

    try {
      localStorage.setItem(THEME_KEY, theme);
      localStorage.setItem(COLOR_KEY, colorTheme);
    } catch {
      // Ignore storage failures — the theme is still applied for this session.
    }
  }, [theme, colorTheme, activeTheme]);

  const toggleTheme = useCallback(() => {
    setThemeState((prev) => (prev === 'light' ? 'dark' : 'light'));
  }, []);

  const setTheme = useCallback((next: Theme) => setThemeState(next), []);
  const setColorTheme = useCallback((id: ColorThemeId) => setColorThemeState(id), []);

  const setCustomColors = useCallback((colors: CustomColors) => {
    setCustomColorsState(colors);
    saveCustomColors(colors);
    setColorThemeState('custom');
  }, []);

  return (
    <ThemeContext.Provider value={{
      theme, toggleTheme, setTheme,
      colorTheme, setColorTheme,
      customColors, setCustomColors,
      activeTheme,
    }}
    >
      {children}
    </ThemeContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export function useTheme() {
  const ctx = useContext(ThemeContext);
  if (!ctx) throw new Error('useTheme must be used within ThemeProvider');
  return ctx;
}
