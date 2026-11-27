import fs from 'node:fs';
import path from 'node:path';
import type { ConfigContext, ExpoConfig } from 'expo/config';

const ROOT_DIR = __dirname;
const ANDROID_FIREBASE_FILE = path.join(ROOT_DIR, 'config', 'google-services.json');
const IOS_FIREBASE_FILE = path.join(ROOT_DIR, 'config', 'GoogleService-Info.plist');

const hasAndroidFirebase = fs.existsSync(ANDROID_FIREBASE_FILE);
const hasIosFirebase = fs.existsSync(IOS_FIREBASE_FILE);

export default ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: 'Ecosy Spend',
  slug: 'ecosy-spend',
  scheme: 'ecosyspend',
  version: '1.0.0',
  orientation: 'portrait',
  icon: './assets/icon.png',
  userInterfaceStyle: 'automatic',
  ios: {
    bundleIdentifier: 'pro.ecosy.spend',
    supportsTablet: false,
    ...(hasIosFirebase ? { googleServicesFile: './config/GoogleService-Info.plist' } : {}),
    infoPlist: {
      ITSAppUsesNonExemptEncryption: false,
      NSUserTrackingUsageDescription:
        'Ecosy Spend uses this identifier only to deliver more relevant, non-intrusive ads and keep the core expense ledger free. Your financial transactions never leave your device.',
      NSFaceIDUsageDescription:
        'Use Face ID to lock and protect your private expense ledger on this device.',
    },
    privacyManifests: {
      NSPrivacyTracking: false,
      NSPrivacyTrackingDomains: [],
      NSPrivacyCollectedDataTypes: [],
      NSPrivacyAccessedAPITypes: [
        {
          NSPrivacyAccessedAPIType: 'NSPrivacyAccessedAPICategoryUserDefaults',
          NSPrivacyAccessedAPITypeReasons: ['CA92.1'],
        },
        {
          NSPrivacyAccessedAPIType: 'NSPrivacyAccessedAPICategoryFileTimestamp',
          NSPrivacyAccessedAPITypeReasons: ['C617.1'],
        },
        {
          NSPrivacyAccessedAPIType: 'NSPrivacyAccessedAPICategorySystemBootTime',
          NSPrivacyAccessedAPITypeReasons: ['35F9.1'],
        },
        {
          NSPrivacyAccessedAPIType: 'NSPrivacyAccessedAPICategoryDiskSpace',
          NSPrivacyAccessedAPITypeReasons: ['E174.1'],
        },
      ],
    },
  },
  android: {
    package: 'pro.ecosy.spend',
    ...(hasAndroidFirebase ? { googleServicesFile: './config/google-services.json' } : {}),
    adaptiveIcon: {
      foregroundImage: './assets/adaptive-icon.png',
      backgroundColor: '#0F766E',
    },
    permissions: [
      'android.permission.VIBRATE',
      'android.permission.POST_NOTIFICATIONS',
    ],
  },
  plugins: [
    'expo-router',
    'expo-sqlite',
    [
      'expo-build-properties',
      {
        android: {
          compileSdkVersion: 36,
          targetSdkVersion: 36,
          minSdkVersion: 24,
        },
        ios: {
          deploymentTarget: '16.4',
        },
      },
    ],
  ],
  experiments: {
    typedRoutes: true,
  },
  extra: {
    appId: 'pro.ecosy.spend',
    studioUrl: process.env.EXPO_PUBLIC_STUDIO_URL ?? 'https://ecosy.pro',
    apiBaseUrl: process.env.EXPO_PUBLIC_API_BASE_URL ?? 'https://api.ecosy.pro/v1/spend',
    privacyUrl: 'https://ecosy.pro/privacy',
    termsUrl: 'https://ecosy.pro/terms',
    supportUrl: 'https://ecosy.pro/support',
    firebaseConfigured: {
      android: hasAndroidFirebase,
      ios: hasIosFirebase,
    },
  },
});
