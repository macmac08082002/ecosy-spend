/// Centralized Lucide Vector Icon Mapper for Ecosy Spend.
///
/// Strict Anti-AI-Slop Guarantee: 100% crisp vector icons via `lucide_icons_flutter`.
/// Zero emoji characters anywhere in UI icon slots.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class EcosyIcons {
  EcosyIcons._();

  static IconData fromKey(String key) {
    switch (key) {
      case 'utensils':
        return LucideIcons.utensils;
      case 'coffee':
        return LucideIcons.coffee;
      case 'car':
        return LucideIcons.car;
      case 'shopping_bag':
        return LucideIcons.shoppingBag;
      case 'home':
        return LucideIcons.house;
      case 'zap':
        return LucideIcons.zap;
      case 'repeat':
        return LucideIcons.repeat;
      case 'heart_pulse':
        return LucideIcons.heartPulse;
      case 'film':
        return LucideIcons.film;
      case 'book_open':
        return LucideIcons.bookOpen;
      case 'briefcase':
        return LucideIcons.briefcase;
      case 'laptop':
        return LucideIcons.laptop;
      case 'trending_up':
        return LucideIcons.trendingUp;
      case 'gift':
        return LucideIcons.gift;
      case 'wallet':
        return LucideIcons.wallet;
      case 'landmark':
        return LucideIcons.landmark;
      case 'cloud':
        return LucideIcons.cloud;
      case 'music':
        return LucideIcons.music;
      case 'sparkles':
        return LucideIcons.sparkles;
      case 'cpu':
        return LucideIcons.cpu;
      case 'play_circle':
        return LucideIcons.circlePlay;
      case 'wifi':
        return LucideIcons.wifi;
      case 'droplets':
        return LucideIcons.droplets;
      case 'smartphone':
        return LucideIcons.smartphone;
      case 'layers':
        return LucideIcons.layers;
      case 'hard_drive':
        return LucideIcons.hardDrive;
      case 'file_text':
        return LucideIcons.fileText;
      case 'palette':
        return LucideIcons.palette;
      case 'dumbbell':
        return LucideIcons.dumbbell;
      case 'shield_check':
        return LucideIcons.shieldCheck;
      case 'pen_tool':
        return LucideIcons.penTool;
      default:
        return LucideIcons.circleDot;
    }
  }

  // Navigation & Core Action Icons
  static const IconData ledger = LucideIcons.bookOpen;
  static const IconData bills = LucideIcons.calendarClock;
  static const IconData insights = LucideIcons.chartPie;
  static const IconData settings = LucideIcons.settings;
  static const IconData plus = LucideIcons.plus;
  static const IconData close = LucideIcons.x;
  static const IconData check = LucideIcons.check;
  static const IconData chevronLeft = LucideIcons.chevronLeft;
  static const IconData chevronRight = LucideIcons.chevronRight;
  static const IconData globe = LucideIcons.globe;
  static const IconData wallet = LucideIcons.wallet;
  static const IconData bellRing = LucideIcons.bellRing;
  static const IconData hourglass = LucideIcons.hourglass;
  static const IconData trash = LucideIcons.trash2;
  static const IconData deleteKey = LucideIcons.delete;
  static const IconData calendar = LucideIcons.calendar;
  static const IconData ban = LucideIcons.ban;
  static const IconData fileSpreadsheet = LucideIcons.fileSpreadsheet;
  static const IconData shieldCheck = LucideIcons.shieldCheck;
  static const IconData download = LucideIcons.download;
  static const IconData refresh = LucideIcons.refreshCw;
  static const IconData externalLink = LucideIcons.externalLink;
  static const IconData lock = LucideIcons.lock;
  static const IconData crown = LucideIcons.award;
  static const IconData search = LucideIcons.search;
  static const IconData alertCircle = LucideIcons.circleAlert;
  static const IconData moon = LucideIcons.moon;
  static const IconData sun = LucideIcons.sun;
  static const IconData arrowLeftRight = LucideIcons.arrowLeftRight;
  static const IconData sliders = LucideIcons.slidersHorizontal;
}
