/**
 * Ecosy Spend — Editorial Vector Charts (Thin SVG Donut & 6-Month Trend Bars)
 *
 * Crisp flat geometry, tabular-nums labels, zero cheesy 3D effects.
 */

import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import Svg, { Circle, Rect } from 'react-native-svg';
import { SPACING, TABULAR_NUMS_STYLE, type ColorPalette } from '../theme/tokens';

export interface DonutSlice {
  readonly id: string;
  readonly label: string;
  readonly amountMinor: number;
  readonly formattedAmount: string;
  readonly color: string;
  readonly percent: number;
}

export function CategoryDonutChart({
  slices,
  centerLabel,
  centerValue,
  palette,
}: {
  readonly slices: readonly DonutSlice[];
  readonly centerLabel: string;
  readonly centerValue: string;
  readonly palette: ColorPalette;
}) {
  const size = 156;
  const strokeWidth = 14;
  const radius = (size - strokeWidth) / 2;
  const circumference = 2 * Math.PI * radius;

  const total = slices.reduce((acc, s) => acc + s.amountMinor, 0);
  let cumulativeOffset = 0;

  return (
    <View style={styles.donutContainer}>
      <View style={styles.donutSvgWrap}>
        <Svg width={size} height={size}>
          <Circle
            cx={size / 2}
            cy={size / 2}
            r={radius}
            stroke={palette.bg.surfaceSubtle}
            strokeWidth={strokeWidth}
            fill="none"
          />
          {total > 0
            ? slices.map((slice) => {
                const fraction = slice.amountMinor / total;
                const dashLen = Math.max(0, fraction * circumference - 2);
                const offset = -cumulativeOffset;
                cumulativeOffset += fraction * circumference;
                return (
                  <Circle
                    key={slice.id}
                    cx={size / 2}
                    cy={size / 2}
                    r={radius}
                    stroke={slice.color}
                    strokeWidth={strokeWidth}
                    strokeDasharray={`${dashLen} ${circumference}`}
                    strokeDashoffset={offset}
                    strokeLinecap="butt"
                    fill="none"
                    rotation={-90}
                    origin={`${size / 2}, ${size / 2}`}
                  />
                );
              })
            : null}
        </Svg>
        <View style={styles.donutCenter} pointerEvents="none">
          <Text style={[styles.donutCenterLabel, { color: palette.text.tertiary }]}>
            {centerLabel}
          </Text>
          <Text
            numberOfLines={1}
            adjustsFontSizeToFit
            style={[styles.donutCenterVal, TABULAR_NUMS_STYLE, { color: palette.text.primary }]}
          >
            {centerValue}
          </Text>
        </View>
      </View>

      <View style={styles.legendList}>
        {slices.slice(0, 5).map((slice) => (
          <View key={slice.id} style={styles.legendRow}>
            <View style={styles.legendLeft}>
              <View style={[styles.legendDot, { backgroundColor: slice.color }]} />
              <Text
                numberOfLines={1}
                style={[styles.legendLabel, { color: palette.text.primary }]}
              >
                {slice.label}
              </Text>
            </View>
            <View style={styles.legendRight}>
              <Text style={[styles.legendAmt, TABULAR_NUMS_STYLE, { color: palette.text.primary }]}>
                {slice.formattedAmount}
              </Text>
              <Text
                style={[styles.legendPct, TABULAR_NUMS_STYLE, { color: palette.text.tertiary }]}
              >
                {slice.percent}%
              </Text>
            </View>
          </View>
        ))}
      </View>
    </View>
  );
}

export interface MonthlyTrendPoint {
  readonly monthKey: string;
  readonly label: string;
  readonly amountMinor: number;
  readonly isCurrent: boolean;
}

export function SixMonthTrendChart({
  points,
  palette,
}: {
  readonly points: readonly MonthlyTrendPoint[];
  readonly palette: ColorPalette;
}) {
  const chartHeight = 104;
  const maxVal = Math.max(1, ...points.map((p) => p.amountMinor));

  return (
    <View style={styles.trendWrap}>
      <View style={styles.barsRow}>
        {points.map((pt) => {
          const ratio = pt.amountMinor / maxVal;
          const barHeight = Math.max(6, Math.round(ratio * (chartHeight - 16)));
          return (
            <View key={pt.monthKey} style={styles.barCol}>
              <Svg width={28} height={chartHeight}>
                <Rect
                  x={2}
                  y={chartHeight - barHeight}
                  width={24}
                  height={barHeight}
                  rx={6}
                  fill={pt.isCurrent ? palette.accent.primary : palette.bg.surfaceSubtle}
                />
              </Svg>
              <Text
                style={[
                  styles.barLabel,
                  {
                    color: pt.isCurrent ? palette.text.primary : palette.text.tertiary,
                    fontWeight: pt.isCurrent ? '700' : '500',
                  },
                ]}
              >
                {pt.label}
              </Text>
            </View>
          );
        })}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  donutContainer: {
    gap: SPACING.base,
  },
  donutSvgWrap: {
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  donutCenter: {
    position: 'absolute',
    width: 108,
    alignItems: 'center',
    justifyContent: 'center',
  },
  donutCenterLabel: {
    fontSize: 10,
    fontWeight: '600',
    letterSpacing: 0.5,
    textTransform: 'uppercase',
  },
  donutCenterVal: {
    fontSize: 16,
    fontWeight: '700',
    marginTop: 2,
  },
  legendList: {
    gap: SPACING.sm,
  },
  legendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: SPACING.sm,
  },
  legendLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    flex: 1,
  },
  legendDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  legendLabel: {
    fontSize: 13,
    fontWeight: '500',
    flex: 1,
  },
  legendRight: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
  },
  legendAmt: {
    fontSize: 13,
    fontWeight: '600',
  },
  legendPct: {
    fontSize: 12,
    width: 34,
    textAlign: 'right',
  },
  trendWrap: {
    paddingTop: SPACING.xs,
  },
  barsRow: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.xs,
  },
  barCol: {
    alignItems: 'center',
    gap: 6,
  },
  barLabel: {
    fontSize: 11,
  },
});
