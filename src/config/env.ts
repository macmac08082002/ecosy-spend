/**
 * Ecosy Spend — Safe Runtime Configuration (AdMob, Firebase, RevenueCat, Studio API)
 *
 * Strictly falls back to Google Official Test Ad Unit IDs whenever production IDs
 * are not configured or APP_ENV !== 'production', protecting against AdMob Invalid Traffic strikes.
 */

export type AppEnvironment = 'development' | 'staging' | 'production';
export type TargetPlatform = 'ios' | 'android' | 'web';

/**
 * Google Mobile Ads Official Test Ad Unit IDs (safe for emulator & USB real-device testing).
 * Source: https://developers.google.com/admob/android/test-ads & /ios/test-ads
 */
export const GOOGLE_OFFICIAL_TEST_AD_UNITS = {
  android: {
    banner: 'ca-app-pub-3940256099942544/6300978111',
    native: 'ca-app-pub-3940256099942544/2247696110',
    rewarded: 'ca-app-pub-3940256099942544/5224354917',
  },
  ios: {
    banner: 'ca-app-pub-3940256099942544/2934735716',
    native: 'ca-app-pub-3940256099942544/3986624511',
    rewarded: 'ca-app-pub-3940256099942544/1712485313',
  },
} as const;

export interface ResolvedAdMobUnits {
  readonly banner: string;
  readonly native: string;
  readonly rewarded: string;
  readonly isUsingTestUnits: boolean;
}

export interface AppRuntimeConfig {
  readonly appId: 'pro.ecosy.spend';
  readonly env: AppEnvironment;
  readonly studioUrl: string;
  readonly apiBaseUrl: string;
  readonly privacyUrl: string;
  readonly termsUrl: string;
  readonly supportUrl: string;
  readonly revenueCat: {
    readonly iosApiKey: string;
    readonly androidApiKey: string;
    readonly isConfigured: boolean;
  };
  readonly firebase: {
    readonly enabled: boolean;
    readonly measurementId: string;
  };
}

function readEnv(key: string): string {
  if (typeof process !== 'undefined' && process.env && typeof process.env[key] === 'string') {
    return process.env[key]!.trim();
  }
  return '';
}

function parseAppEnv(raw: string): AppEnvironment {
  if (raw === 'production' || raw === 'staging' || raw === 'development') {
    return raw;
  }
  return 'development';
}

export function getRuntimeConfig(): AppRuntimeConfig {
  const env = parseAppEnv(readEnv('EXPO_PUBLIC_APP_ENV'));
  const studioUrl = readEnv('EXPO_PUBLIC_STUDIO_URL') || 'https://ecosy.pro';
  const apiBaseUrl = readEnv('EXPO_PUBLIC_API_BASE_URL') || 'https://api.ecosy.pro/v1/spend';

  const rcIos = readEnv('EXPO_PUBLIC_REVENUECAT_IOS_KEY');
  const rcAndroid = readEnv('EXPO_PUBLIC_REVENUECAT_ANDROID_KEY');

  return {
    appId: 'pro.ecosy.spend',
    env,
    studioUrl,
    apiBaseUrl,
    privacyUrl: `${studioUrl.replace(/\/$/, '')}/privacy`,
    termsUrl: `${studioUrl.replace(/\/$/, '')}/terms`,
    supportUrl: `${studioUrl.replace(/\/$/, '')}/support`,
    revenueCat: {
      iosApiKey: rcIos,
      androidApiKey: rcAndroid,
      isConfigured: Boolean(rcIos || rcAndroid),
    },
    firebase: {
      enabled: readEnv('EXPO_PUBLIC_FIREBASE_ENABLED') === 'true',
      measurementId: readEnv('EXPO_PUBLIC_FIREBASE_MEASUREMENT_ID'),
    },
  };
}

/**
 * Resolves AdMob ad unit IDs safely:
 * - Always returns Google Official Test Ad Unit IDs unless APP_ENV === 'production'
 *   AND valid production unit IDs are supplied via EXPO_PUBLIC_ADMOB_* env vars.
 */
export function resolveAdMobUnits(
  platform: TargetPlatform,
  overrides?: {
    env?: AppEnvironment;
    bannerProdId?: string;
    nativeProdId?: string;
    rewardedProdId?: string;
  },
): ResolvedAdMobUnits {
  const target: 'ios' | 'android' = platform === 'ios' ? 'ios' : 'android';
  const testDefaults = GOOGLE_OFFICIAL_TEST_AD_UNITS[target];
  const env = overrides?.env ?? getRuntimeConfig().env;

  const prodBanner =
    overrides?.bannerProdId ??
    readEnv(target === 'ios' ? 'EXPO_PUBLIC_ADMOB_BANNER_IOS' : 'EXPO_PUBLIC_ADMOB_BANNER_ANDROID');
  const prodNative =
    overrides?.nativeProdId ??
    readEnv(target === 'ios' ? 'EXPO_PUBLIC_ADMOB_NATIVE_IOS' : 'EXPO_PUBLIC_ADMOB_NATIVE_ANDROID');
  const prodRewarded =
    overrides?.rewardedProdId ??
    readEnv(
      target === 'ios' ? 'EXPO_PUBLIC_ADMOB_REWARDED_IOS' : 'EXPO_PUBLIC_ADMOB_REWARDED_ANDROID',
    );

  const canUseLive =
    env === 'production' && Boolean(prodBanner) && Boolean(prodNative) && Boolean(prodRewarded);

  if (!canUseLive) {
    return {
      banner: testDefaults.banner,
      native: testDefaults.native,
      rewarded: testDefaults.rewarded,
      isUsingTestUnits: true,
    };
  }

  return {
    banner: prodBanner,
    native: prodNative,
    rewarded: prodRewarded,
    isUsingTestUnits: false,
  };
}
