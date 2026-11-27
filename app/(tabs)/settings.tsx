/**
 * S7 — Settings, Data Ownership & Privacy (UMP Consent + Local JSON/CSV Backup)
 */

import React, { useState } from 'react';
import {
  Alert,
  Linking,
  ScrollView,
  Share,
  StyleSheet,
  Switch,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import {
  BellRing,
  ChevronRight,
  Download,
  ExternalLink,
  FileJson,
  Globe,
  Lock,
  Moon,
  RefreshCw,
  ShieldCheck,
  SlidersHorizontal,
} from 'lucide-react-native';
import { getRuntimeConfig } from '../../src/config/env';
import { SUPPORTED_CURRENCIES, type CurrencyCode } from '../../src/core/money';
import { useAppStore } from '../../src/state/AppStoreContext';
import {
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TYPOGRAPHY,
  type ThemePreference,
} from '../../src/theme/tokens';

const THEME_OPTIONS: readonly ThemePreference[] = ['light', 'dark', 'system'];

export default function SettingsScreen() {
  const router = useRouter();
  const {
    palette,
    locale,
    setLocale,
    themePreference,
    setThemePreference,
    baseCurrency,
    setBaseCurrency,
    biometricLockEnabled,
    setBiometricLockEnabled,
    eveningReminderEnabled,
    setEveningReminderEnabled,
    fxLookup,
    monetization,
    refreshFxRates,
    openUmpPrivacyOptions,
    generateJsonBackup,
    generateCsvExport,
    triggerHaptic,
    t,
  } = useAppStore();

  const [syncingFx, setSyncingFx] = useState(false);
  const cfg = getRuntimeConfig();

  const cycleBaseCurrency = () => {
    triggerHaptic('light');
    const idx = SUPPORTED_CURRENCIES.indexOf(baseCurrency);
    const next = SUPPORTED_CURRENCIES[(idx + 1) % SUPPORTED_CURRENCIES.length] as CurrencyCode;
    void setBaseCurrency(next);
  };

  const handleRefreshFx = async () => {
    if (syncingFx) return;
    setSyncingFx(true);
    try {
      const ok = await refreshFxRates();
      Alert.alert(
        t('settings.fxLastSynced'),
        ok
          ? locale === 'vi'
            ? 'Đã cập nhật tỷ giá mới nhất từ api.ecosy.pro.'
            : 'Latest FX rates synced from api.ecosy.pro.'
          : t('common.offline'),
      );
    } finally {
      setSyncingFx(false);
    }
  };

  const handleBackupJson = async () => {
    const payload = generateJsonBackup();
    await Share.share({
      title: 'ecosy-spend-backup.json',
      message: payload,
    });
  };

  const handleExportCsv = async () => {
    const csv = generateCsvExport();
    await Share.share({
      title: 'ecosy-spend-transactions.csv',
      message: csv,
    });
  };

  const handleUmpOptions = async () => {
    await openUmpPrivacyOptions();
    Alert.alert(
      t('settings.umpPrivacy'),
      t('settings.umpStatus', { status: monetization.umpStatus }),
    );
  };

  const fxSyncLabel = fxLookup.lastSyncedIso
    ? fxLookup.lastSyncedIso.slice(0, 16).replace('T', ' ')
    : 'Offline baseline';

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.canvas }]} edges={['top']}>
      <View style={styles.header}>
        <Text style={[TYPOGRAPHY.screenTitle, { color: palette.text.primary }]}>
          {t('settings.title')}
        </Text>
      </View>

      <ScrollView
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {/* Upgrade Banner Row */}
        <TouchableOpacity
          onPress={() => router.push('/paywall')}
          accessibilityRole="button"
          style={[
            styles.proBanner,
            {
              backgroundColor: palette.accent.primarySoft,
              borderColor: palette.accent.primary,
            },
          ]}
        >
          <ShieldCheck size={20} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
          <View style={styles.proBannerText}>
            <Text style={[TYPOGRAPHY.sectionTitle, { color: palette.accent.primary }]}>
              {monetization.isPro ? t('paywall.activeBanner') : t('settings.upgradePro')}
            </Text>
            <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
              {t('paywall.subtitle')}
            </Text>
          </View>
          <ChevronRight size={18} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
        </TouchableOpacity>

        {/* Preferences */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('settings.sectionPreferences')}
          </Text>
          <View
            style={[
              styles.groupCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <TouchableOpacity
              onPress={() => {
                triggerHaptic('light');
                void setLocale(locale === 'vi' ? 'en' : 'vi');
              }}
              accessibilityRole="button"
              style={styles.row}
            >
              <Globe size={18} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
              <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                {t('settings.language')}
              </Text>
              <Text style={[TYPOGRAPHY.caption, { color: palette.accent.primary }]}>
                {locale === 'vi' ? 'Tiếng Việt' : 'English'}
              </Text>
            </TouchableOpacity>

            <View
              style={[
                styles.themeRow,
                { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: palette.border.hairline },
              ]}
            >
              <View style={styles.rowHeaderInline}>
                <Moon size={18} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary }]}>
                  {t('settings.appearance')}
                </Text>
              </View>
              <View style={styles.themePills}>
                {THEME_OPTIONS.map((opt) => {
                  const active = themePreference === opt;
                  return (
                    <TouchableOpacity
                      key={opt}
                      onPress={() => {
                        triggerHaptic('light');
                        void setThemePreference(opt);
                      }}
                      accessibilityRole="button"
                      style={[
                        styles.themeChip,
                        {
                          backgroundColor: active
                            ? palette.accent.primary
                            : palette.bg.surfaceSubtle,
                        },
                      ]}
                    >
                      <Text
                        style={[
                          styles.themeChipText,
                          { color: active ? palette.accent.onPrimary : palette.text.secondary },
                        ]}
                      >
                        {t(`settings.appearance.${opt}`)}
                      </Text>
                    </TouchableOpacity>
                  );
                })}
              </View>
            </View>

            <TouchableOpacity
              onPress={cycleBaseCurrency}
              accessibilityRole="button"
              style={[
                styles.row,
                { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: palette.border.hairline },
              ]}
            >
              <SlidersHorizontal
                size={18}
                color={palette.text.secondary}
                strokeWidth={ICON_STROKE_WIDTH}
              />
              <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                {t('settings.baseCurrency')}
              </Text>
              <Text style={[TYPOGRAPHY.amount, { color: palette.accent.primary }]}>
                {baseCurrency}
              </Text>
            </TouchableOpacity>

            <TouchableOpacity
              onPress={() => void handleRefreshFx()}
              disabled={syncingFx}
              accessibilityRole="button"
              style={[
                styles.row,
                { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: palette.border.hairline },
              ]}
            >
              <RefreshCw size={18} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
              <View style={{ flex: 1 }}>
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary }]}>
                  {t('settings.syncFxNow')}
                </Text>
                <Text style={[TYPOGRAPHY.caption, { color: palette.text.tertiary }]}>
                  {t('settings.fxLastSynced')}: {fxSyncLabel}
                </Text>
              </View>
              <ChevronRight size={16} color={palette.text.tertiary} strokeWidth={ICON_STROKE_WIDTH} />
            </TouchableOpacity>
          </View>
        </View>

        {/* Privacy & Security */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('settings.sectionSecurity')}
          </Text>
          <View
            style={[
              styles.groupCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <View style={styles.row}>
              <Lock size={18} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
              <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                {t('settings.biometricLock')}
              </Text>
              <Switch
                value={biometricLockEnabled}
                onValueChange={(v) => void setBiometricLockEnabled(v)}
                trackColor={{ false: palette.border.strong, true: palette.accent.primary }}
              />
            </View>

            <View
              style={[
                styles.row,
                { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: palette.border.hairline },
              ]}
            >
              <BellRing size={18} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
              <View style={{ flex: 1 }}>
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary }]}>
                  {t('settings.smartReminders')}
                </Text>
                <Text style={[TYPOGRAPHY.caption, { color: palette.text.tertiary }]}>
                  {t('settings.quietHours')}
                </Text>
              </View>
              <Switch
                value={eveningReminderEnabled}
                onValueChange={(v) => void setEveningReminderEnabled(v)}
                trackColor={{ false: palette.border.strong, true: palette.accent.primary }}
              />
            </View>
          </View>
        </View>

        {/* 100% Local Data Ownership */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('settings.sectionData')}
          </Text>
          <View
            style={[
              styles.groupCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <TouchableOpacity
              onPress={() => void handleBackupJson()}
              accessibilityRole="button"
              style={styles.row}
            >
              <FileJson size={18} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
              <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                {t('settings.backupJson')}
              </Text>
              <ChevronRight size={16} color={palette.text.tertiary} strokeWidth={ICON_STROKE_WIDTH} />
            </TouchableOpacity>

            <TouchableOpacity
              onPress={() => void handleExportCsv()}
              accessibilityRole="button"
              style={[
                styles.row,
                { borderTopWidth: StyleSheet.hairlineWidth, borderTopColor: palette.border.hairline },
              ]}
            >
              <Download size={18} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
              <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                {t('settings.exportCsv')}
              </Text>
              <ChevronRight size={16} color={palette.text.tertiary} strokeWidth={ICON_STROKE_WIDTH} />
            </TouchableOpacity>
          </View>
        </View>

        {/* Ad Consent (UMP) & Legal */}
        <View style={styles.section}>
          <Text style={[TYPOGRAPHY.microLabel, { color: palette.text.tertiary }]}>
            {t('settings.sectionLegal')}
          </Text>
          <View
            style={[
              styles.groupCard,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <TouchableOpacity
              onPress={() => void handleUmpOptions()}
              accessibilityRole="button"
              style={styles.row}
            >
              <ShieldCheck
                size={18}
                color={palette.text.secondary}
                strokeWidth={ICON_STROKE_WIDTH}
              />
              <View style={{ flex: 1 }}>
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary }]}>
                  {t('settings.umpPrivacy')}
                </Text>
                <Text style={[TYPOGRAPHY.caption, { color: palette.text.tertiary }]}>
                  {t('settings.umpStatus', { status: monetization.umpStatus })}
                </Text>
              </View>
              <ChevronRight size={16} color={palette.text.tertiary} strokeWidth={ICON_STROKE_WIDTH} />
            </TouchableOpacity>

            {[
              { label: t('settings.support'), url: cfg.supportUrl },
              { label: t('settings.privacyPolicy'), url: cfg.privacyUrl },
              { label: t('settings.termsOfService'), url: cfg.termsUrl },
            ].map((link) => (
              <TouchableOpacity
                key={link.url}
                onPress={() => void Linking.openURL(link.url)}
                accessibilityRole="button"
                style={[
                  styles.row,
                  {
                    borderTopWidth: StyleSheet.hairlineWidth,
                    borderTopColor: palette.border.hairline,
                  },
                ]}
              >
                <ExternalLink
                  size={16}
                  color={palette.text.secondary}
                  strokeWidth={ICON_STROKE_WIDTH}
                />
                <Text style={[TYPOGRAPHY.body, { color: palette.text.primary, flex: 1 }]}>
                  {link.label}
                </Text>
                <ChevronRight
                  size={16}
                  color={palette.text.tertiary}
                  strokeWidth={ICON_STROKE_WIDTH}
                />
              </TouchableOpacity>
            ))}
          </View>
        </View>

        <Text style={[styles.versionStamp, { color: palette.text.tertiary }]}>
          {t('settings.version')}
        </Text>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  header: {
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.md,
  },
  scrollContent: {
    paddingHorizontal: SPACING.pageX,
    paddingBottom: SPACING.xxl,
    gap: SPACING.sectionGap,
  },
  proBanner: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
    borderWidth: 1,
    borderRadius: RADIUS.cardLg,
    padding: SPACING.base,
  },
  proBannerText: {
    flex: 1,
    gap: 2,
  },
  section: {
    gap: SPACING.sm,
  },
  groupCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    overflow: 'hidden',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
    paddingHorizontal: SPACING.base,
    paddingVertical: SPACING.md,
    minHeight: MIN_TOUCH_TARGET + 8,
  },
  themeRow: {
    paddingHorizontal: SPACING.base,
    paddingVertical: SPACING.md,
    gap: SPACING.sm,
  },
  rowHeaderInline: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
  },
  themePills: {
    flexDirection: 'row',
    gap: SPACING.sm,
  },
  themeChip: {
    flex: 1,
    minHeight: 34,
    borderRadius: RADIUS.pill,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 8,
  },
  themeChipText: {
    fontSize: 12,
    fontWeight: '600',
  },
  versionStamp: {
    fontSize: 12,
    textAlign: 'center',
    marginTop: SPACING.xs,
  },
});
