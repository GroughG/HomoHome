/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * 代码上游：https://github.com/VitoCoooper/Zhiju-Harmony
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/**
 * 米家官方浅蓝白主题色板
 * - 页面背景：浅蓝
 * - 卡片：白色 / 深灰概览卡
 * - 顶栏：深蓝渐变
 */

export interface HwColorPalette {
  primary: string;
  solid: string;
  accentText: string;
  accentFill: string;
  background: string;
  backgroundDark: string;
  surface: string;
  textPrimary: string;
  textSecondary: string;
  danger: string;
  online: string;
}

export const HwSurfaceLight: string = '#FFFFFF';
export const HwSurfaceDark: string = '#1C232B';
export const HwHomeCardLight: string = '#DEFFFFFF';
export const HwHomeCardDark: string = '#CC1C2632';

export const HwColor: HwColorPalette = {
  primary: '#0A59F7',
  solid: '#0A59F7',
  accentText: '#0A59F7',
  accentFill: '#E6F0FF',
  background: '#F1F3F5',
  backgroundDark: '#11161C',
  surface: HwSurfaceLight,
  textPrimary: '#181C24',
  textSecondary: '#626E80',
  danger: '#E5484D',
  online: '#0A59F7'
};

/** 首页顶栏与天空渐变 */
export const MijiaHeaderGradient: string[] = ['#4A8CC7', '#6BA9DB', '#93C4E8'];
export const MijiaHeaderGradientDark: string[] = ['#0E1E30', '#13273D', '#111923'];

/** 通用内容卡（随浅/深色主题切换：白卡 / 深灰卡） */
export let MijiaOverviewCard: string = '#FFFFFF';
export let MijiaOverviewCardPressed: string = '#EEF2F6';
export let MijiaOverviewCardText: string = '#181C24';
export let MijiaOverviewCardValue: string = '#0A59F7';

/** 辅助副文颜色 */
export let MijiaDarkSubText: string = '#626E80';

/** 弹窗背景：浅灰白 / 深蓝灰 */
export let MijiaSheetBackground: string = '#F5F7FA';

/**
 * 应用主题：把暗/浅色值写入 DesignTokens 的可变 token。
 * 页面已普遍 @StorageProp('isDarkMode')，翻转该键会触发整页重建，
 * 重建时读取到的是这里写入的最新值。
 */
export function applyAppTheme(isDark: boolean): void {
  HwColor.accentText = isDark ? '#8FB4FF' : '#0A59F7';
  HwColor.accentFill = isDark ? '#16294D' : '#E6F0FF';
  HwColor.primary = isDark ? '#4C8DFF' : '#0A59F7';
  HwColor.background = isDark ? HwColor.backgroundDark : '#F1F3F5';
  HwColor.surface = isDark ? HwSurfaceDark : HwSurfaceLight;
  HwColor.textPrimary = isDark ? '#EEF3F8' : '#181C24';
  HwColor.textSecondary = isDark ? '#A5B1C1' : '#626E80';
  MijiaOverviewCard = isDark ? HwSurfaceDark : HwSurfaceLight;
  MijiaOverviewCardPressed = isDark ? '#252E38' : '#EEF2F6';
  MijiaOverviewCardText = isDark ? '#EEF3F8' : '#181C24';
  MijiaOverviewCardValue = isDark ? '#4C8DFF' : '#0A59F7';
  MijiaDarkSubText = isDark ? '#A5B1C1' : '#626E80';
  MijiaSheetBackground = isDark ? '#1A222B' : '#F5F7FA';
  HwGlassCardColor.surface = isDark ? '#212B36' : '#EBF2F8';
}

/** 兼容旧引用（深色主题已回退，保留符号避免遗留编译失败） */
export const MijiaSkyGradient: string[] = MijiaHeaderGradient;
export const MijiaDarkCard: string = MijiaOverviewCard;
export const MijiaDarkCardPressed: string = MijiaOverviewCardPressed;
export const MijiaDarkCardText: string = MijiaOverviewCardText;
export const MijiaDarkCardSub: string = '#A0AAB8';
export const MijiaDarkCardIcon: string = MijiaOverviewCardValue;
export const MijiaWhiteCard: string = '#FFFFFF';
export const MijiaWhiteCardText: string = '#1A1A1A';
export const MijiaWhiteCardSub: string = '#7A8089';
export const MijiaOnButton: string = HwColor.online;
export const MijiaOffButton: string = '#4A5666';
export const MijiaTabBar: string = '#1A2D44';
export const MijiaTabBarActive: string = '#FFFFFF';
export const MijiaTabBarInactive: string = '#7A8493';
export const MijiaRoomPill: string = '#FFFFFF';
export const MijiaRoomPillActive: string = '#FFFFFF';
export const MijiaRoomPillText: string = '#FFFFFF';
export const MijiaRoomPillTextActive: string = '#2A4A6E';

export interface HwRadiusScale {
  card: number;
  control: number;
  pill: number;
  small: number;
  large: number;
}

export const HwRadius: HwRadiusScale = {
  card: 20,
  control: 12,
  pill: 999,
  small: 8,
  large: 24
};

export interface HwSpaceScale {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
}

export const HwSpace: HwSpaceScale = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24
};

export interface HwGlassCardPalette {
  surface: string;
  border: string;
}

export const HwGlassCardColor: HwGlassCardPalette = {
  surface: '#E8F0F8',
  border: '#1A3379B7'
};
