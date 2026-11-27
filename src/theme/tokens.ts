/**
 * Ecosy Spend — Studio Design Tokens (Apple HIG × Material 3 Editorial Finance)
 *
 * Light Mode: Warm Paper (#F8F7F4) + Deep Forest Teal (#0F766E)
 * Dark Mode:  Obsidian Ink (#0B0D10) + Crisp Mint Teal (#2DD4BF)
 * Strict Anti-AI-Slop: Zero purple-pink gradients, zero emojis, tabular-nums mandatory.
 */

import type { TextStyle } from 'react-native';

export type ThemePreference = 'system' | 'light' | 'dark';
export type ResolvedThemeMode = 'light' | 'dark';

export interface ColorPalette {
  readonly mode: ResolvedThemeMode;
  readonly bg: {
    readonly canvas: string;
    readonly surface: string;
    readonly surfaceSubtle: string;
    readonly warningSoft: string;
    readonly dangerSoft: string;
    readonly incomeSoft: string;
  };
  readonly border: {
    readonly hairline: string;
    readonly strong: string;
  };
  readonly text: {
    readonly primary: string;
    readonly secondary: string;
    readonly tertiary: string;
    readonly inverse: string;
  };
  readonly accent: {
    readonly primary: string;
    readonly primarySoft: string;
    readonly onPrimary: string;
  };
  readonly semantic: {
    readonly expense: string;
    readonly income: string;
    readonly warning: string;
    readonly danger: string;
  };
}

export const LIGHT_PALETTE: ColorPalette = {
  mode: 'light',
  bg: {
    canvas: '#F8F7F4',
    surface: '#FFFFFF',
    surfaceSubtle: '#F1EFEA',
    warningSoft: '#FEF3C7',
    dangerSoft: '#FEE2E2',
    incomeSoft: '#DCFCE7',
  },
  border: {
    hairline: '#E6E3DC',
    strong: '#D1CCC2',
  },
  text: {
    primary: '#111418',
    secondary: '#5B6270',
    tertiary: '#8A92A0',
    inverse: '#FFFFFF',
  },
  accent: {
    primary: '#0F766E',
    primarySoft: '#E6F4F1',
    onPrimary: '#FFFFFF',
  },
  semantic: {
    expense: '#C2410C',
    income: '#15803D',
    warning: '#B45309',
    danger: '#B91C1C',
  },
};

export const DARK_PALETTE: ColorPalette = {
  mode: 'dark',
  bg: {
    canvas: '#0B0D10',
    surface: '#14171D',
    surfaceSubtle: '#1C2029',
    warningSoft: '#2A2210',
    dangerSoft: '#2C1517',
    incomeSoft: '#11291B',
  },
  border: {
    hairline: '#262B36',
    strong: '#384050',
  },
  text: {
    primary: '#F4F5F7',
    secondary: '#949CA9',
    tertiary: '#636B78',
    inverse: '#0B0D10',
  },
  accent: {
    primary: '#2DD4BF',
    primarySoft: '#112A28',
    onPrimary: '#0B0D10',
  },
  semantic: {
    expense: '#FB923C',
    income: '#4ADE80',
    warning: '#FBBF24',
    danger: '#F87171',
  },
};

export function getPalette(mode: ResolvedThemeMode): ColorPalette {
  return mode === 'dark' ? DARK_PALETTE : LIGHT_PALETTE;
}

export const SPACING = {
  xs: 4,
  sm: 8,
  md: 12,
  base: 16,
  pageX: 20,
  sectionGap: 20,
  xl: 24,
  xxl: 32,
} as const;

export const RADIUS = {
  control: 10,
  cardSm: 12,
  cardLg: 16,
  sheetTop: 24,
  pill: 9999,
} as const;

export const MIN_TOUCH_TARGET = 44;
export const ICON_STROKE_WIDTH = 1.75;

export const TABULAR_NUMS_STYLE: Pick<TextStyle, 'fontVariant'> = {
  fontVariant: ['tabular-nums'],
};

export const TYPOGRAPHY: Readonly<Record<string, TextStyle>> = {
  heroBalance: {
    fontSize: 34,
    lineHeight: 40,
    fontWeight: '700',
    letterSpacing: -0.9,
    fontVariant: ['tabular-nums'],
  },
  screenTitle: {
    fontSize: 24,
    lineHeight: 30,
    fontWeight: '700',
    letterSpacing: -0.5,
  },
  sectionTitle: {
    fontSize: 16,
    lineHeight: 22,
    fontWeight: '600',
  },
  body: {
    fontSize: 15,
    lineHeight: 20,
    fontWeight: '500',
  },
  bodyRegular: {
    fontSize: 15,
    lineHeight: 21,
    fontWeight: '400',
  },
  amount: {
    fontSize: 15,
    lineHeight: 20,
    fontWeight: '600',
    fontVariant: ['tabular-nums'],
  },
  caption: {
    fontSize: 12,
    lineHeight: 16,
    fontWeight: '500',
  },
  microLabel: {
    fontSize: 11,
    lineHeight: 15,
    fontWeight: '600',
    letterSpacing: 0.6,
    textTransform: 'uppercase',
  },
};
