/**
 * Ecosy Spend — Exhaustive Lucide Vector Icon Registry
 *
 * Strictly enforces strokeWidth={1.75} monochrome line icons with zero emojis.
 */

import React from 'react';
import { StyleSheet, View } from 'react-native';
import {
  BellRing,
  BookOpen,
  Briefcase,
  Car,
  Cloud,
  Code2,
  Coffee,
  Cpu,
  CreditCard,
  Droplets,
  Dumbbell,
  FileText,
  Globe,
  HardDrive,
  HeartPulse,
  Home,
  Laptop,
  Layers,
  Music,
  Phone,
  Plane,
  PlayCircle,
  PlusCircle,
  Receipt,
  Repeat,
  Server,
  ShieldCheck,
  ShoppingBag,
  Smartphone,
  Terminal,
  TrendingUp,
  Tv,
  Utensils,
  Wallet,
  Wifi,
  Zap,
  type LucideProps,
} from 'lucide-react-native';
import { ICON_STROKE_WIDTH } from '../theme/tokens';

const ICON_MAP: Readonly<Record<string, React.ComponentType<LucideProps>>> = {
  'bell-ring': BellRing,
  'book-open': BookOpen,
  briefcase: Briefcase,
  car: Car,
  cloud: Cloud,
  'code-2': Code2,
  coffee: Coffee,
  cpu: Cpu,
  'credit-card': CreditCard,
  droplets: Droplets,
  dumbbell: Dumbbell,
  'file-text': FileText,
  globe: Globe,
  'hard-drive': HardDrive,
  'heart-pulse': HeartPulse,
  home: Home,
  laptop: Laptop,
  layers: Layers,
  music: Music,
  phone: Phone,
  plane: Plane,
  'play-circle': PlayCircle,
  'plus-circle': PlusCircle,
  receipt: Receipt,
  repeat: Repeat,
  server: Server,
  'shield-check': ShieldCheck,
  'shopping-bag': ShoppingBag,
  smartphone: Smartphone,
  terminal: Terminal,
  'trending-up': TrendingUp,
  tv: Tv,
  utensils: Utensils,
  wallet: Wallet,
  wifi: Wifi,
  zap: Zap,
};

export interface CategoryIconProps {
  readonly iconKey: string;
  readonly size?: number;
  readonly color: string;
  readonly strokeWidth?: number;
}

export function CategoryIcon({
  iconKey,
  size = 18,
  color,
  strokeWidth = ICON_STROKE_WIDTH,
}: CategoryIconProps) {
  const IconComp = ICON_MAP[iconKey] ?? Receipt;
  return <IconComp size={size} color={color} strokeWidth={strokeWidth} />;
}

export interface CategoryIconBadgeProps {
  readonly iconKey: string;
  readonly color: string;
  readonly backgroundColor: string;
  readonly size?: number;
}

export function CategoryIconBadge({
  iconKey,
  color,
  backgroundColor,
  size = 38,
}: CategoryIconBadgeProps) {
  return (
    <View
      style={[
        styles.badge,
        {
          width: size,
          height: size,
          borderRadius: size / 2,
          backgroundColor,
        },
      ]}
    >
      <CategoryIcon iconKey={iconKey} size={Math.round(size * 0.48)} color={color} />
    </View>
  );
}

const styles = StyleSheet.create({
  badge: {
    alignItems: 'center',
    justifyContent: 'center',
  },
});
