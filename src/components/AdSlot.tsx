/**
 * Ecosy Spend — Policy-Compliant AdMob Banner & Native Ad Slots
 *
 * Strictly enforces:
 * - Hairline separation & 8pt breathing room above Tab Bar (zero accidental clicks).
 * - Explicit bordered "Ad" + AdChoices Info icon on Native cards.
 * - Automatically hidden for Pro users, Day 0 (<3 tx), and S3 Quick-Log Sheet.
 */

import React from 'react';
import { StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Info, ShieldCheck } from 'lucide-react-native';
import { ICON_STROKE_WIDTH, RADIUS, SPACING, type ColorPalette } from '../theme/tokens';

export interface AnchoredBannerSlotProps {
  readonly visible: boolean;
  readonly adUnitId: string;
  readonly isTestMode: boolean;
  readonly adLabel: string;
  readonly palette: ColorPalette;
  readonly onUpgradePress?: () => void;
}

export function AnchoredBannerSlot({
  visible,
  adUnitId,
  isTestMode,
  adLabel,
  palette,
  onUpgradePress,
}: AnchoredBannerSlotProps) {
  if (!visible) return null;

  return (
    <View
      style={[
        styles.bannerWrapper,
        {
          backgroundColor: palette.bg.canvas,
          borderTopColor: palette.border.hairline,
        },
      ]}
    >
      <View
        style={[
          styles.bannerFrame,
          {
            backgroundColor: palette.bg.surface,
            borderColor: palette.border.hairline,
          },
        ]}
      >
        <View style={styles.bannerLeft}>
          <View
            style={[
              styles.adBadge,
              {
                borderColor: palette.border.strong,
                backgroundColor: palette.bg.surfaceSubtle,
              },
            ]}
          >
            <Text style={[styles.adBadgeText, { color: palette.text.secondary }]}>{adLabel}</Text>
          </View>
          <View style={styles.bannerCopy}>
            <Text
              numberOfLines={1}
              style={[styles.bannerTitle, { color: palette.text.primary }]}
            >
              {isTestMode ? 'Google Mobile Ads · Adaptive Banner' : 'Sponsored'}
            </Text>
            <Text
              numberOfLines={1}
              style={[styles.bannerSub, { color: palette.text.tertiary }]}
            >
              {isTestMode ? `Test Unit ${adUnitId.slice(-10)}` : 'Privacy-safe UMP banner'}
            </Text>
          </View>
        </View>
        {onUpgradePress ? (
          <TouchableOpacity
            onPress={onUpgradePress}
            accessibilityRole="button"
            style={[styles.removeBtn, { backgroundColor: palette.accent.primarySoft }]}
          >
            <Text style={[styles.removeBtnText, { color: palette.accent.primary }]}>Pro</Text>
          </TouchableOpacity>
        ) : null}
      </View>
    </View>
  );
}

export interface NativeAdCardProps {
  readonly visible: boolean;
  readonly adUnitId: string;
  readonly isTestMode: boolean;
  readonly adLabel: string;
  readonly palette: ColorPalette;
  readonly onRemoveAdsPress?: () => void;
}

export function NativeAdCard({
  visible,
  adUnitId,
  isTestMode,
  adLabel,
  palette,
  onRemoveAdsPress,
}: NativeAdCardProps) {
  if (!visible) return null;

  return (
    <View
      style={[
        styles.nativeCard,
        {
          backgroundColor: palette.bg.surface,
          borderColor: palette.border.hairline,
        },
      ]}
    >
      <View style={styles.nativeHeader}>
        <View style={styles.nativeHeaderLeft}>
          <View
            style={[
              styles.adBadge,
              {
                borderColor: palette.border.strong,
                backgroundColor: palette.bg.surfaceSubtle,
              },
            ]}
          >
            <Text style={[styles.adBadgeText, { color: palette.text.secondary }]}>{adLabel}</Text>
          </View>
          <Text style={[styles.nativeMeta, { color: palette.text.tertiary }]}>
            {isTestMode ? `AdMob Test · ${adUnitId.slice(-10)}` : 'Sponsored Partner'}
          </Text>
        </View>
        <View style={styles.adChoicesRow}>
          <Info size={14} color={palette.text.tertiary} strokeWidth={ICON_STROKE_WIDTH} />
        </View>
      </View>

      <View style={styles.nativeBody}>
        <View
          style={[
            styles.nativeIconBox,
            { backgroundColor: palette.bg.surfaceSubtle, borderColor: palette.border.hairline },
          ]}
        >
          <ShieldCheck size={18} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
        </View>
        <View style={styles.nativeTextCol}>
          <Text style={[styles.nativeTitle, { color: palette.text.primary }]}>
            {isTestMode ? 'AdMob Native Compact Slot Ready' : 'Financial Tools'}
          </Text>
          <Text style={[styles.nativeDesc, { color: palette.text.secondary }]}>
            {isTestMode
              ? 'Strictly separated from organic rows with AdChoices compliance.'
              : 'Curated partner offer respecting your UMP privacy preferences.'}
          </Text>
        </View>
      </View>

      {onRemoveAdsPress ? (
        <TouchableOpacity
          onPress={onRemoveAdsPress}
          accessibilityRole="button"
          style={[styles.nativeAction, { borderTopColor: palette.border.hairline }]}
        >
          <Text style={[styles.nativeActionText, { color: palette.accent.primary }]}>
            Remove ads forever with Ecosy Pro
          </Text>
        </TouchableOpacity>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  bannerWrapper: {
    borderTopWidth: StyleSheet.hairlineWidth,
    paddingHorizontal: SPACING.pageX,
    paddingTop: SPACING.sm,
    paddingBottom: SPACING.sm,
  },
  bannerFrame: {
    height: 52,
    borderRadius: RADIUS.control,
    borderWidth: 1,
    paddingHorizontal: SPACING.md,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  bannerLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    flex: 1,
    gap: SPACING.sm,
  },
  bannerCopy: {
    flex: 1,
  },
  bannerTitle: {
    fontSize: 12,
    fontWeight: '600',
  },
  bannerSub: {
    fontSize: 11,
  },
  adBadge: {
    borderWidth: 1,
    borderRadius: 4,
    paddingHorizontal: 5,
    paddingVertical: 1,
  },
  adBadgeText: {
    fontSize: 10,
    fontWeight: '700',
    letterSpacing: 0.4,
    textTransform: 'uppercase',
  },
  removeBtn: {
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderRadius: RADIUS.pill,
  },
  removeBtnText: {
    fontSize: 11,
    fontWeight: '700',
  },
  nativeCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    overflow: 'hidden',
  },
  nativeHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.base,
    paddingTop: SPACING.md,
    paddingBottom: SPACING.sm,
  },
  nativeHeaderLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
  },
  nativeMeta: {
    fontSize: 11,
    fontWeight: '500',
  },
  adChoicesRow: {
    padding: 2,
  },
  nativeBody: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.md,
    paddingHorizontal: SPACING.base,
    paddingBottom: SPACING.md,
  },
  nativeIconBox: {
    width: 38,
    height: 38,
    borderRadius: RADIUS.control,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  nativeTextCol: {
    flex: 1,
    gap: 2,
  },
  nativeTitle: {
    fontSize: 14,
    fontWeight: '600',
  },
  nativeDesc: {
    fontSize: 12,
    lineHeight: 16,
  },
  nativeAction: {
    borderTopWidth: StyleSheet.hairlineWidth,
    paddingHorizontal: SPACING.base,
    paddingVertical: 10,
  },
  nativeActionText: {
    fontSize: 12,
    fontWeight: '600',
  },
});
