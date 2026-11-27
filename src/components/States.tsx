/**
 * Ecosy Spend — Polished Empty, Skeleton Loading & Offline Banner States
 */

import React from 'react';
import { StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { WifiOff } from 'lucide-react-native';
import { ICON_STROKE_WIDTH, MIN_TOUCH_TARGET, RADIUS, SPACING, type ColorPalette } from '../theme/tokens';
import { CategoryIcon } from './CategoryIcon';

export interface EmptyStateCardProps {
  readonly iconKey: string;
  readonly title: string;
  readonly subtitle: string;
  readonly ctaLabel?: string;
  readonly onCtaPress?: () => void;
  readonly palette: ColorPalette;
}

export function EmptyStateCard({
  iconKey,
  title,
  subtitle,
  ctaLabel,
  onCtaPress,
  palette,
}: EmptyStateCardProps) {
  return (
    <View
      style={[
        styles.emptyCard,
        {
          backgroundColor: palette.bg.surface,
          borderColor: palette.border.hairline,
        },
      ]}
    >
      <View
        style={[
          styles.emptyIconCircle,
          { backgroundColor: palette.accent.primarySoft },
        ]}
      >
        <CategoryIcon iconKey={iconKey} size={22} color={palette.accent.primary} />
      </View>
      <Text style={[styles.emptyTitle, { color: palette.text.primary }]}>{title}</Text>
      <Text style={[styles.emptySub, { color: palette.text.secondary }]}>{subtitle}</Text>
      {ctaLabel && onCtaPress ? (
        <TouchableOpacity
          onPress={onCtaPress}
          accessibilityRole="button"
          style={[styles.emptyCta, { backgroundColor: palette.accent.primary }]}
        >
          <Text style={[styles.emptyCtaText, { color: palette.accent.onPrimary }]}>
            {ctaLabel}
          </Text>
        </TouchableOpacity>
      ) : null}
    </View>
  );
}

export function SkeletonCard({ palette }: { readonly palette: ColorPalette }) {
  return (
    <View
      style={[
        styles.skeletonCard,
        {
          backgroundColor: palette.bg.surface,
          borderColor: palette.border.hairline,
        },
      ]}
    >
      <View style={[styles.skelLineShort, { backgroundColor: palette.bg.surfaceSubtle }]} />
      <View style={[styles.skelLineHero, { backgroundColor: palette.bg.surfaceSubtle }]} />
      <View style={[styles.skelBar, { backgroundColor: palette.bg.surfaceSubtle }]} />
    </View>
  );
}

export function OfflineNoticeBanner({
  visible,
  message,
  palette,
}: {
  readonly visible: boolean;
  readonly message: string;
  readonly palette: ColorPalette;
}) {
  if (!visible) return null;
  return (
    <View
      style={[
        styles.offlineBanner,
        {
          backgroundColor: palette.bg.surfaceSubtle,
          borderColor: palette.border.hairline,
        },
      ]}
    >
      <WifiOff size={14} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
      <Text style={[styles.offlineText, { color: palette.text.secondary }]}>{message}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  emptyCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.xl,
    alignItems: 'center',
    gap: SPACING.sm,
  },
  emptyIconCircle: {
    width: 48,
    height: 48,
    borderRadius: 24,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: SPACING.xs,
  },
  emptyTitle: {
    fontSize: 16,
    fontWeight: '600',
    textAlign: 'center',
  },
  emptySub: {
    fontSize: 13,
    lineHeight: 19,
    textAlign: 'center',
    maxWidth: 280,
  },
  emptyCta: {
    marginTop: SPACING.sm,
    minHeight: MIN_TOUCH_TARGET,
    paddingHorizontal: SPACING.xl,
    borderRadius: RADIUS.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  emptyCtaText: {
    fontSize: 14,
    fontWeight: '600',
  },
  skeletonCard: {
    borderRadius: RADIUS.cardLg,
    borderWidth: 1,
    padding: SPACING.base,
    gap: SPACING.md,
  },
  skelLineShort: {
    width: 120,
    height: 12,
    borderRadius: 6,
  },
  skelLineHero: {
    width: 190,
    height: 32,
    borderRadius: 8,
  },
  skelBar: {
    width: '100%',
    height: 8,
    borderRadius: 4,
  },
  offlineBanner: {
    borderRadius: RADIUS.control,
    borderWidth: 1,
    paddingHorizontal: SPACING.md,
    paddingVertical: SPACING.sm,
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
  },
  offlineText: {
    fontSize: 12,
    flex: 1,
  },
});
