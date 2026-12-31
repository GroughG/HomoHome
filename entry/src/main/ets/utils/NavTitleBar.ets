/*
 * 米家（MiHome Harmony）— HdsNavigation / HdsNavDestination 顶栏「渐变模糊」统一样式。
 *
 * 采用官方 UI Design Kit 的标题栏动态模糊能力（ScrollEffectType.GRADIENT_BLUR）：
 * - 浅色模式：浅色渐变模糊；深色模式：深色渐变模糊（scrollEffectStyle.backgroundStyle）
 * - 滚动 0 → 20vp 线性进入最终模糊样式；模糊边界柔和，用于增强页面沉浸感
 * - 未滚动时的 originalStyle 保持透明背板，标题/图标使用主题文字色
 *
 * 代码上游：https://github.com/VitoCoooper/Zhiju-Harmony
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { LengthMetrics } from '@kit.ArkUI';
import {
  hdsMaterial,
  PaddingOptions,
  ScrollEffectOptions,
  ScrollEffectType,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';

/**
 * 沉浸光感「精美」档：设备支持 IMMERSIVE 材质时用 EXQUISITE，否则按官方建议回退 SMOOTH 以免卡顿。
 */
export function immersiveLightLevel(): hdsMaterial.MaterialLevel {
  try {
    const types: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
    if (types.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
      return hdsMaterial.MaterialLevel.EXQUISITE;
    }
  } catch (_err) {
  }
  return hdsMaterial.MaterialLevel.SMOOTH;
}

/** 渐变模糊终点背板色：浅色模式浅色模糊，深色模式深色模糊 */
export function gradientBlurScrimColor(isDark: boolean): string {
  return isDark ? '#990E1319' : '#99F5F7FA';
}

/** 标题栏「渐变模糊」滚动参数（API 20+ HDS 动态模糊）：滚动 0 → 20vp 线性进入最终渐变模糊样式 */
export function gradientBlurScrollEffectOpts(): ScrollEffectOptions {
  return {
    enableScrollEffect: true,
    scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
    blurEffectiveStartOffset: LengthMetrics.vp(0),
    blurEffectiveEndOffset: LengthMetrics.vp(20)
  };
}

/**
 * 标题栏渐变模糊样式（HdsNavigation / HdsNavDestination 通用）。
 * @param isDark 是否深色模式
 * @param lightInitialTitle 初始（未滚动）标题是否用白色：首页在无壁纸浅色模式的深蓝渐变背景上使用
 */
export function gradientBlurStyle(isDark: boolean, lightInitialTitle: boolean = false): TitleBarStyleOptions {
  const primary: string = isDark ? '#EEF3F8' : '#181C24';
  const secondary: string = isDark ? '#A5B1C1' : '#626E80';
  const initialMain: string = lightInitialTitle ? '#FFFFFF' : primary;
  const initialSub: string = lightInitialTitle ? '#D9FFFFFF' : secondary;
  return {
    scrollEffectOpts: gradientBlurScrollEffectOpts(),
    systemMaterialEffect: {
      materialType: hdsMaterial.MaterialType.IMMERSIVE,
      materialLevel: immersiveLightLevel()
    },
    originalStyle: {
      contentStyle: {
        titleStyle: {
          mainTitleColor: initialMain,
          subTitleColor: initialSub
        },
        menuStyle: {
          iconColor: initialMain,
          textColor: initialMain
        },
        backIconStyle: {
          iconColor: initialMain,
          textColor: initialMain
        }
      }
    },
    scrollEffectStyle: {
      backgroundStyle: {
        backgroundColor: gradientBlurScrimColor(isDark)
      },
      contentStyle: {
        titleStyle: {
          mainTitleColor: primary,
          subTitleColor: secondary
        },
        menuStyle: {
          iconColor: primary,
          textColor: primary
        },
        backIconStyle: {
          iconColor: primary,
          textColor: primary
        }
      }
    }
  };
}

/** PC 宽屏首页使用无模糊标题栏，避免顶部再出现一层渐变磨砂；手机仍使用 gradientBlurStyle。 */
export function flatTitleBarStyle(isDark: boolean): TitleBarStyleOptions {
  const base = gradientBlurStyle(isDark);
  return {
    scrollEffectOpts: { enableScrollEffect: false },
    originalStyle: base.originalStyle,
    scrollEffectStyle: base.scrollEffectStyle
  };
}

/**
 * PC 自由窗口标题栏三键避让：隐藏系统标题栏后，右上角三键仍会覆盖在页面顶部。
 * 仅 2in1 窗口会写入非零宽度；手机、平板保持 undefined，不改变原有标题栏布局。
 */
export function titleBarEndPadding(): PaddingOptions | undefined {
  const measured = AppStorage.get<number>('windowTitleButtonWidth') ?? 0;
  const is2in1 = AppStorage.get<boolean>('is2in1') ?? false;
  // 首帧构建早于 loadContent 回调，2in1 先按三键区实测宽度上限预留，避免菜单与窗口按钮重叠。
  const width = Math.max(measured, is2in1 ? 160 : 0);
  return width > 0 ? { end: LengthMetrics.vp(width) } : undefined;
}
