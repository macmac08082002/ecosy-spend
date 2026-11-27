import React from 'react';
import { StyleSheet } from 'react-native';
import { Tabs } from 'expo-router';
import { PieChart, Repeat, SlidersHorizontal, Wallet } from 'lucide-react-native';
import { useAppStore } from '../../src/state/AppStoreContext';
import { ICON_STROKE_WIDTH } from '../../src/theme/tokens';

export default function TabsLayout() {
  const { palette, t } = useAppStore();

  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: palette.accent.primary,
        tabBarInactiveTintColor: palette.text.tertiary,
        tabBarStyle: {
          backgroundColor: palette.bg.surface,
          borderTopColor: palette.border.hairline,
          borderTopWidth: StyleSheet.hairlineWidth,
          height: 62,
          paddingTop: 6,
          paddingBottom: 8,
        },
        tabBarLabelStyle: {
          fontSize: 11,
          fontWeight: '600',
        },
      }}
    >
      <Tabs.Screen
        name="index"
        options={{
          title: t('tabs.ledger'),
          tabBarIcon: ({ color, size }) => (
            <Wallet size={size - 2} color={color} strokeWidth={ICON_STROKE_WIDTH} />
          ),
        }}
      />
      <Tabs.Screen
        name="bills"
        options={{
          title: t('tabs.bills'),
          tabBarIcon: ({ color, size }) => (
            <Repeat size={size - 2} color={color} strokeWidth={ICON_STROKE_WIDTH} />
          ),
        }}
      />
      <Tabs.Screen
        name="insights"
        options={{
          title: t('tabs.insights'),
          tabBarIcon: ({ color, size }) => (
            <PieChart size={size - 2} color={color} strokeWidth={ICON_STROKE_WIDTH} />
          ),
        }}
      />
      <Tabs.Screen
        name="settings"
        options={{
          title: t('tabs.settings'),
          tabBarIcon: ({ color, size }) => (
            <SlidersHorizontal size={size - 2} color={color} strokeWidth={ICON_STROKE_WIDTH} />
          ),
        }}
      />
    </Tabs>
  );
}
