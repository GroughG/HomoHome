/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 * 代码上游：https://github.com/VitoCoooper/Zhiju-Harmony
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { common } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { resolveAppFontFamily } from '../utils/CustomFonts';
import { HwColor, HwRadius, HwSpace } from '../utils/DesignTokens';
import { AppSettingsStore } from '../storage/AppSettingsStore';
import { HOME_LAYOUTS, saveHomeWallpaper } from '../storage/HomeWallpaperStore';
import { FeedbackLogService } from '../services/FeedbackLogService';
import { holdingHandService } from '../services/HoldingHandService';
import { HarmonyShareService } from '../services/HarmonyShareService';
import { WidgetSyncService } from '../services/WidgetSyncService';
import {
  applyAutoDeviceFormLayout,
  AUTO_DEVICE_FORM_KEY,
  defaultAutoDeviceForm
} from '../utils/DeviceFormLayout';
import {
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  cardMaterialModifier,
  sheetSurfaceGradient,
  surfaceCardBackground
} from '../utils/SystemMaterial';
import { SheetTitleBar } from './SheetTitleBar';
import { AppearanceSettingsContent } from './AppearanceSettingsContent';

/**
 * 设置半屏面板（bindSheet 内容）。
 *
 * 由「我的」页通过 bindSheet + SheetSize.LARGE 承载，面板自身铺满半屏最大高度。
 * 采用 HarmonyOS 系统设置式分组：分组标题 + 圆角分组容器 + 图标行 / 开关 / 导航行，
 * 行为与既有 SettingsPage 完全一致（设置项的读写、服务联动、重置逻辑均原样保留）。
 */
@Component
export struct SettingsSheet {
  private scroller: Scroller = new Scroller();
  private appearanceScroller: Scroller = new Scroller();

  onClose: () => void = (): void => {
  };

  @StorageLink('immersiveLightEnabled') immersiveLightEnabled: boolean = true;
  @StorageLink('glassCardEnabled') glassCardEnabled: boolean = true;
  @StorageLink('fontMode') fontMode: string = 'system';
  @StorageLink('fontFamilyEn') fontFamilyEn: string = 'system';
  @StorageLink('fontFamilyZh') fontFamilyZh: string = 'system';
  @StorageLink('fontWeightMode') fontWeightMode: string = 'system';
  @StorageLink('fontWeightValue') fontWeightValue: number = 400;
  @StorageProp('isDarkMode') isDarkMode: boolean = false;
  @StorageProp('screenWidthVp') screenWidthVp: number = 0;
  @StorageProp('isLargeScreen') isLargeScreen: boolean = false;
  @StorageProp('is2in1') is2in1: boolean = false;
  @StorageProp('inFreeWindowMode') inFreeWindowMode: boolean = false;
  @StorageProp('navigationBarHeight') navigationBarHeight: number = 0;
  @StorageLink('pcLayoutEnabled') pcLayoutEnabled: boolean = false;
  @StorageLink('hideOfflineDevices') hideOfflineDevices: boolean = false;
  @StorageLink('showOverviewCards') showOverviewCards: boolean = true;
  @StorageLink('preferLanControl') preferLanControl: boolean = false;
  @StorageLink('smartHoldingEnabled') smartHoldingEnabled: boolean = true;
  @StorageLink('harmonyShareEnabled') harmonyShareEnabled: boolean = true;
  @StorageProp('holdingHandStatusText') holdingHandStatusText: string = '自动识别中';
  @StorageLink('dualColumnMode') dualColumnMode: boolean = false;
  @StorageLink('autoMultiColumn') autoMultiColumn: boolean = false;
  @StorageLink('autoDeviceForm') autoDeviceForm: boolean = false;
  @StorageLink('homeSmoothSwitch') homeSmoothSwitch: boolean = false;
  @StorageLink('temperatureFahrenheit') temperatureFahrenheit: boolean = false;
  @StorageLink('temperatureShowUnit') temperatureShowUnit: boolean = false;
  @StorageLink('backgroundImage') wallpaperImage: string = '';
  @StorageLink('wallpaperPreset') wallpaperPreset: string = '';
  @StorageLink('infoShowMoreContent') infoShowMoreContent: boolean = true;
  @StorageLink('infoRefreshInterval') infoRefreshInterval: string = '30';
  @StorageLink('sortDevicesByRoom') sortDevicesByRoom: boolean = false;
  @State clearMessage: string = '';
  @State showAppearance: boolean = false;

  aboutToAppear(): void {
    FeedbackLogService.setCurrentPage('设置页');
    FeedbackLogService.recordOperation('PAGE',
      `设置项: 隐藏离线=${this.hideOfflineDevices} 分栏=${this.dualColumnMode} 自动多栏=${this.autoMultiColumn} ` +
      `平滑切换=${this.homeSmoothSwitch} 华氏温度=${this.temperatureFahrenheit} 显示单位=${this.temperatureShowUnit} ` +
      `显示更多内容=${this.infoShowMoreContent} 按房间排序=${this.sortDevicesByRoom}`);
  }

  private appFontFamily(content: string): string {
    return resolveAppFontFamily(content, this.fontMode, this.fontFamilyZh, this.fontFamilyEn);
  }

  private appFontWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 400;
  }

  /** 行标题 / 分组标题默认使用 Medium（500）字重，自定义字重模式下尊重用户选择。 */
  private titleWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 500;
  }

  private updateBoolean(key: string, on: boolean): void {
    AppStorage.setOrCreate(key, on);
    AppSettingsStore.setBoolean(key, on);
    if (key === 'temperatureFahrenheit') {
      try {
        WidgetSyncService.refreshAllWidgets(this.getUIContext().getHostContext() as common.UIAbilityContext);
      } catch (_err) {
      }
    }
  }

  private openAppearanceSettings(): void {
    this.showAppearance = true;
    setTimeout(() => {
      this.appearanceScroller.scrollEdge(Edge.Top);
    }, 0);
  }

  private closeAppearanceSettings(): void {
    this.showAppearance = false;
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Top);
    }, 0);
  }

  refreshIntervalLabel(value: string): string {
    const seconds = Number.parseInt(value, 10);
    if (Number.isNaN(seconds) || seconds < 60) {
      return '30秒';
    }
    if (seconds % 60 === 0) {
      return `${seconds / 60}分钟`;
    }
    return `${seconds}秒`;
  }

  cycleRefreshInterval(): void {
    const options: string[] = ['30', '60', '120', '300', '600'];
    const current = AppStorage.get<string>('infoRefreshInterval') ?? '30';
    let index = options.indexOf(current);
    if (index < 0) {
      index = 0;
    }
    const next = options[(index + 1) % options.length];
    AppStorage.setOrCreate('infoRefreshInterval', next);
    AppSettingsStore.setString('infoRefreshInterval', next);
    this.infoRefreshInterval = next;
    FeedbackLogService.recordOperation('UI', `自动刷新间隔改为 ${this.refreshIntervalLabel(next)}`);
  }

  setAutoMultiColumn(isOn: boolean): void {
    if (isOn === this.autoMultiColumn) {
      return;
    }
    if (isOn) {
      AppSettingsStore.setBoolean('dualColumnRestore', this.dualColumnMode);
      this.dualColumnMode = false;
      AppSettingsStore.setBoolean('dualColumnMode', false);
    } else {
      if (AppSettingsStore.getBoolean('dualColumnRestore', false)) {
        this.dualColumnMode = true;
        AppSettingsStore.setBoolean('dualColumnMode', true);
      }
      AppSettingsStore.delete('dualColumnRestore');
    }
    this.autoMultiColumn = isOn;
    AppSettingsStore.setBoolean('autoMultiColumn', isOn);
  }

  onAutoDeviceFormChange(isOn: boolean): void {
    this.autoDeviceForm = isOn;
    AppSettingsStore.setBoolean(AUTO_DEVICE_FORM_KEY, isOn);
    if (isOn) {
      applyAutoDeviceFormLayout(this.is2in1, true, this.inFreeWindowMode);
      FeedbackLogService.recordOperation('UI',
        `随设备形态自动切换已开启，当前${this.inFreeWindowMode ? '电脑形态（侧栏）' : '平板形态（分栏）'}`);
    } else {
      FeedbackLogService.recordOperation('UI', '随设备形态自动切换已关闭，改为手动布局');
    }
  }

  showClearAllDialog(): void {
    this.getUIContext().showAlertDialog({
      title: '清空所有记住的设置项',
      message: '确定要清空所有记住的设置项吗？包括排序、温度、字体、背景、外观等。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空',
        fontColor: HwColor.danger,
        action: () => {
          this.clearAllSettings();
        }
      }
    });
  }

  clearAllSettings(): void {
    AppSettingsStore.delete('hideOfflineDevices');
    AppSettingsStore.delete('selectedHomeId');
    AppSettingsStore.delete('selectedHomeName');
    AppSettingsStore.delete('dualColumnMode');
    AppSettingsStore.delete('autoMultiColumn');
    AppSettingsStore.delete(AUTO_DEVICE_FORM_KEY);
    AppSettingsStore.delete('temperatureFahrenheit');
    AppSettingsStore.delete('temperatureShowUnit');
    AppSettingsStore.delete('dualColumnRestore');
    AppSettingsStore.delete('infoExcludedDevices');
    AppSettingsStore.delete('infoShowMoreContent');
    AppSettingsStore.delete('sortDevicesByRoom');
    AppSettingsStore.delete('backgroundImage');
    AppSettingsStore.delete('wallpaperPreset');
    AppSettingsStore.delete('wallpaperBlur');
    AppSettingsStore.delete('wallpaperDim');
    AppSettingsStore.delete('defaultHomeTab');
    AppSettingsStore.delete('infoRefreshInterval');
    AppSettingsStore.delete('fontMode');
    AppSettingsStore.delete('fontFamilyEn');
    AppSettingsStore.delete('fontFamilyZh');
    AppSettingsStore.delete('fontSizeMode');
    AppSettingsStore.delete('fontSizeValue');
    AppSettingsStore.delete('fontWeightMode');
    AppSettingsStore.delete('fontWeightValue');
    AppSettingsStore.delete('immersiveLightEnabled');
    const filesDir = this.getUIContext().getHostContext()!.filesDir;
    for (const layout of HOME_LAYOUTS) {
      saveHomeWallpaper(filesDir, layout, '');
    }
    AppSettingsStore.delete('homeLayout');
    AppSettingsStore.delete('tankLargeCard');
    AppSettingsStore.delete('cardsFromTop');
    AppSettingsStore.delete('homeSmoothSwitch');
    AppSettingsStore.delete('pcLayoutEnabled');
    AppSettingsStore.delete('darkModeEnabled');
    AppSettingsStore.delete('preferLanControl');
    AppSettingsStore.delete('glassCardEnabled');
    AppSettingsStore.delete('smartHoldingEnabled');
    AppStorage.setOrCreate('hideOfflineDevices', false);
    AppStorage.setOrCreate('selectedHomeId', '');
    AppStorage.setOrCreate('selectedHomeName', '');
    AppStorage.setOrCreate('dualColumnMode', false);
    AppStorage.setOrCreate('autoMultiColumn', false);
    AppStorage.setOrCreate('temperatureFahrenheit', false);
    AppStorage.setOrCreate('temperatureShowUnit', false);
    AppStorage.setOrCreate('infoExcludedDevices', []);
    AppStorage.setOrCreate('infoShowMoreContent', true);
    AppStorage.setOrCreate('sortDevicesByRoom', false);
    AppStorage.setOrCreate('backgroundImage', '');
    AppStorage.setOrCreate('wallpaperPreset', '');
    AppStorage.setOrCreate('wallpaperBlur', 24);
    AppStorage.setOrCreate('wallpaperDim', 38);
    AppStorage.setOrCreate('defaultHomeTab', 'home');
    AppStorage.setOrCreate('infoRefreshInterval', '30');
    AppStorage.setOrCreate('fontMode', 'system');
    AppStorage.setOrCreate('fontFamilyEn', 'system');
    AppStorage.setOrCreate('fontFamilyZh', 'system');
    AppStorage.setOrCreate('fontSizeMode', 'system');
    AppStorage.setOrCreate('fontSizeValue', 16);
    AppStorage.setOrCreate('fontWeightMode', 'system');
    AppStorage.setOrCreate('fontWeightValue', 400);
    AppStorage.setOrCreate('immersiveLightEnabled', true);
    AppStorage.setOrCreate('homeLayout', 'classic');
    AppStorage.setOrCreate('tankLargeCard', false);
    AppStorage.setOrCreate('cardsFromTop', true);
    AppStorage.setOrCreate('homeSmoothSwitch', false);
    AppStorage.setOrCreate('pcLayoutEnabled', deviceInfo.deviceType === '2in1');
    AppStorage.setOrCreate('autoDeviceForm', defaultAutoDeviceForm(deviceInfo.deviceType === '2in1'));
    AppStorage.setOrCreate('preferLanControl', false);
    AppStorage.setOrCreate('glassCardEnabled', true);
    AppStorage.setOrCreate('smartHoldingEnabled', true);
    holdingHandService.setEnabled(true);
    this.hideOfflineDevices = false;
    this.dualColumnMode = false;
    this.autoMultiColumn = false;
    this.autoDeviceForm = defaultAutoDeviceForm(deviceInfo.deviceType === '2in1');
    this.temperatureFahrenheit = false;
    try {
      WidgetSyncService.refreshAllWidgets(this.getUIContext().getHostContext() as common.UIAbilityContext);
    } catch (_err) {
    }
    this.temperatureShowUnit = false;
    this.infoShowMoreContent = true;
    this.infoRefreshInterval = '30';
    this.sortDevicesByRoom = false;
    this.preferLanControl = false;
    this.wallpaperImage = '';
    applyAutoDeviceFormLayout(this.is2in1, this.autoDeviceForm, this.inFreeWindowMode);
    this.clearMessage = '已清空所有记住的设置项';
  }

  // ───────────────────────────── UI 片段 ─────────────────────────────

  @Builder
  sectionCaption(title: string) {
    Text(title)
      .fontFamily(this.appFontFamily(title))
      .fontWeight(this.titleWeight())
      .fontSize(13)
      .lineHeight(18)
      .fontColor(HwColor.textSecondary)
      .width('100%')
      .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 16, bottom: 8 })
  }

  @Builder
  rowTexts(title: string, subtitle: string) {
    Column({ space: 3 }) {
      Text(title)
        .fontFamily(this.appFontFamily(title))
        .fontWeight(this.titleWeight())
        .fontSize(16)
        .lineHeight(22)
        .fontColor(HwColor.textPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (subtitle.length > 0) {
        Text(subtitle)
          .fontFamily(this.appFontFamily(subtitle))
          .fontWeight(this.appFontWeight())
          .fontSize(12)
          .lineHeight(17)
          .fontColor(HwColor.textSecondary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  rowDivider() {
    Divider()
      .color(this.isDarkMode ? '#1FFFFFFF' : '#14000000')
      .margin({ left: HwSpace.lg, right: HwSpace.lg })
  }

  build() {
    Column() {
      // 标题栏与内容同步限制在 880vp 内，宽屏时居中对齐
      Row() {
        SheetTitleBar({
          title: this.showAppearance ? '背景与外观' : '设置',
          showBack: this.showAppearance,
          onBack: () => {
            this.closeAppearanceSettings();
          },
          onClose: () => {
            this.onClose();
          }
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 880 })

      if (this.showAppearance) {
        Scroll(this.appearanceScroller) {
          Column() {
            AppearanceSettingsContent({ pageMode: false })
          }
          .width('100%')
          .constraintSize({ maxWidth: 880 })
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      } else {
      Scroll(this.scroller) {
        Column() {
          // 清空后的内联状态提示
          if (this.clearMessage.length > 0) {
            Row({ space: 8 }) {
              SymbolGlyph($r('sys.symbol.checkmark_circle'))
                .fontSize(18)
                .fontColor([HwColor.primary])
              Text(this.clearMessage)
                .fontFamily(this.appFontFamily(this.clearMessage))
                .fontWeight(this.appFontWeight())
                .fontSize(14)
                .lineHeight(20)
                .fontColor(HwColor.textPrimary)
                .layoutWeight(1)
            }
            .width('100%')
            .padding({ left: 14, right: 14, top: 12, bottom: 12 })
            .borderRadius(HwRadius.control)
            .backgroundColor(HwColor.accentFill)
            .alignItems(VerticalAlign.Center)
          }

          // ── 外观与显示 ──
          this.sectionCaption('外观与显示')
          Column() {
            // 背景与外观（在设置半屏卡片内展开二级内容）
            Row({ space: 12 }) {
              Column({ space: 3 }) {
                Text('背景与外观')
                  .fontFamily(this.appFontFamily('背景与外观'))
                  .fontWeight(this.titleWeight())
                  .fontSize(16)
                  .lineHeight(22)
                  .fontColor(HwColor.textPrimary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.wallpaperImage.length > 0
                  ? '已设置自定义背景'
                  : (this.wallpaperPreset.length > 0 ? '已设置内置氛围背景' : '选择图片作为应用背景'))
                  .fontFamily(this.appFontFamily(this.wallpaperImage.length > 0
                    ? '已设置自定义背景'
                    : (this.wallpaperPreset.length > 0 ? '已设置内置氛围背景' : '选择图片作为应用背景')))
                  .fontWeight(this.appFontWeight())
                  .fontSize(12)
                  .lineHeight(17)
                  .fontColor(HwColor.textSecondary)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(16)
                .fontColor([HwColor.textSecondary])
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
            .accessibilityText(this.wallpaperImage.length > 0
              ? '背景与外观，已设置自定义背景'
              : (this.wallpaperPreset.length > 0
                ? '背景与外观，已设置内置氛围背景'
                : '背景与外观，选择图片作为应用背景'))
            .onClick(() => {
              this.openAppearanceSettings();
            })

            this.rowDivider()

            // 显示概览卡片
            Row({ space: 12 }) {
              this.rowTexts('显示概览卡片', '关闭后首页不显示温度/湿度等概览卡片')
              Toggle({ type: ToggleType.Switch, isOn: this.showOverviewCards })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('showOverviewCards', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 温度以华氏度℉
            Row({ space: 12 }) {
              this.rowTexts('温度以华氏度℉', '所有温度以华氏度显示')
              Toggle({ type: ToggleType.Switch, isOn: this.temperatureFahrenheit })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('temperatureFahrenheit', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 温度额外显示单位
            Row({ space: 12 }) {
              this.rowTexts('温度额外显示单位', '温度数值后显示°C/°F单位')
              Toggle({ type: ToggleType.Switch, isOn: this.temperatureShowUnit })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('temperatureShowUnit', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 信息页显示更多内容
            Row({ space: 12 }) {
              this.rowTexts('信息页显示更多内容', '卡片显示设备数与平均值')
              Toggle({ type: ToggleType.Switch, isOn: this.infoShowMoreContent })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('infoShowMoreContent', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          }
          .width('100%')
          .borderRadius(HwRadius.card)
          .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
          .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
          .border({
            width: cardGlassBorderWidth(this.glassCardEnabled),
            color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
          })
          .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
          .clip(true)

          // ── 首页与设备 ──
          this.sectionCaption('首页与设备')
          Column() {
            // 隐藏离线设备
            Row({ space: 12 }) {
              this.rowTexts('隐藏离线设备', '首页不显示离线设备')
              Toggle({ type: ToggleType.Switch, isOn: this.hideOfflineDevices })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('hideOfflineDevices', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 按房间排序
            Row({ space: 12 }) {
              this.rowTexts('按房间排序', '首页设备按本地房间分组排序')
              Toggle({ type: ToggleType.Switch, isOn: this.sortDevicesByRoom })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('sortDevicesByRoom', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 自动刷新间隔（点击整行循环切换）
            Row({ space: 12 }) {
              this.rowTexts('自动刷新间隔', '首页与信息页数据自动刷新周期，点击切换')
              Row({ space: 2 }) {
                Text(this.refreshIntervalLabel(this.infoRefreshInterval))
                  .fontFamily(this.appFontFamily(this.refreshIntervalLabel(this.infoRefreshInterval)))
                  .fontWeight(this.titleWeight())
                  .fontSize(14)
                  .fontColor(HwColor.accentText)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .borderRadius(HwRadius.pill)
                  .backgroundColor(HwColor.accentFill)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([HwColor.textSecondary])
              }
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
            .accessibilityText('自动刷新间隔，当前' + this.refreshIntervalLabel(this.infoRefreshInterval) + '，点击切换')
            .onClick(() => {
              this.cycleRefreshInterval();
            })

            this.rowDivider()

            // 桌面卡片与小艺指令（跳转桌面卡片管理页）
            Row({ space: 12 }) {
              this.rowTexts('桌面卡片与小艺指令', '自定义卡片固定设备/场景，复制小艺与 NFC 快捷指令')
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(16)
                .fontColor([HwColor.textSecondary])
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
            .accessibilityText('桌面卡片与小艺指令')
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: 'pages/WidgetManagePage' }).catch((): void => {
              });
            })
          }
          .width('100%')
          .borderRadius(HwRadius.card)
          .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
          .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
          .border({
            width: cardGlassBorderWidth(this.glassCardEnabled),
            color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
          })
          .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
          .clip(true)

          // ── 连接与交互 ──
          this.sectionCaption('连接与交互')
          Column() {
            // 优先局域网控制
            Row({ space: 12 }) {
              this.rowTexts('优先局域网控制', '同 Wi-Fi 下优先直连设备，失败自动回退云端')
              Toggle({ type: ToggleType.Switch, isOn: this.preferLanControl })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.updateBoolean('preferLanControl', isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 智感握姿单手适配
            Row({ space: 12 }) {
              Column({ space: 3 }) {
                Text('智感握姿单手适配')
                  .fontFamily(this.appFontFamily('智感握姿单手适配'))
                  .fontWeight(this.titleWeight())
                  .fontSize(16)
                  .lineHeight(22)
                  .fontColor(HwColor.textPrimary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(`左手握持时电源与执行钮自动靠左（当前：${this.holdingHandStatusText}）`)
                  .fontFamily(this.appFontFamily(`左手握持时电源与执行钮自动靠左（当前：${this.holdingHandStatusText}）`))
                  .fontWeight(this.appFontWeight())
                  .fontSize(12)
                  .lineHeight(17)
                  .fontColor(HwColor.textSecondary)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.smartHoldingEnabled })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.smartHoldingEnabled = isOn;
                  AppSettingsStore.setBoolean('smartHoldingEnabled', isOn);
                  holdingHandService.setEnabled(isOn);
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

            this.rowDivider()

            // 碰一碰与隔空传送（HarmonyOS ShareKit 原生能力）
            Row({ space: 12 }) {
              this.rowTexts('碰一碰与隔空传送', '在设备详情页碰一碰手机或隔空一抓，快速分享设备状态与快捷指令')
              Toggle({ type: ToggleType.Switch, isOn: this.harmonyShareEnabled })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.harmonyShareEnabled = isOn;
                  AppSettingsStore.setBoolean('harmonyShareEnabled', isOn);
                  if (isOn) {
                    HarmonyShareService.startListening();
                  } else {
                    HarmonyShareService.stopListening();
                  }
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 64 })
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          }
          .width('100%')
          .borderRadius(HwRadius.card)
          .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
          .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
          .border({
            width: cardGlassBorderWidth(this.glassCardEnabled),
            color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
          })
          .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
          .clip(true)

          // ── 大屏布局（仅平板 / PC 宽窗口） ──
          if (this.isLargeScreen || this.screenWidthVp >= 840) {
            this.sectionCaption('大屏布局')
            Column() {
              if (this.is2in1) {
                Row({ space: 12 }) {
                  Column({ space: 3 }) {
                    Text('随设备形态自动切换')
                      .fontFamily(this.appFontFamily('随设备形态自动切换'))
                      .fontWeight(this.titleWeight())
                      .fontSize(16)
                      .lineHeight(22)
                      .fontColor(HwColor.textPrimary)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(this.inFreeWindowMode
                      ? '当前：电脑形态，自动使用侧边导航'
                      : '当前：平板形态，自动使用分栏布局')
                      .fontFamily(this.appFontFamily('设备形态自动布局'))
                      .fontWeight(this.appFontWeight())
                      .fontSize(12)
                      .lineHeight(17)
                      .fontColor(HwColor.textSecondary)
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  Toggle({ type: ToggleType.Switch, isOn: this.autoDeviceForm })
                    .selectedColor(HwColor.primary)
                    .onChange((isOn: boolean) => {
                      this.onAutoDeviceFormChange(isOn);
                    })
                }
                .width('100%')
                .constraintSize({ minHeight: 64 })
                .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

                this.rowDivider()
              }

              // 自动多栏（侧边导航布局下不可用）
              Row({ space: 12 }) {
                Column({ space: 3 }) {
                  Text('自动多栏')
                    .fontFamily(this.appFontFamily('自动多栏'))
                    .fontWeight(this.titleWeight())
                    .fontSize(16)
                    .lineHeight(22)
                    .fontColor(this.pcLayoutEnabled || this.autoDeviceForm ? HwColor.textSecondary : HwColor.textPrimary)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(this.autoDeviceForm ? '由设备形态自动控制'
                    : (this.pcLayoutEnabled ? '侧边导航布局下不可用' : '宽屏时在右侧打开设备详情'))
                    .fontFamily(this.appFontFamily('自动多栏说明'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .lineHeight(17)
                    .fontColor(HwColor.textSecondary)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.autoMultiColumn })
                  .selectedColor(HwColor.primary)
                  .enabled(!this.pcLayoutEnabled && !this.autoDeviceForm)
                  .onChange((isOn: boolean) => {
                    this.setAutoMultiColumn(isOn);
                  })
              }
              .width('100%')
              .constraintSize({ minHeight: 64 })
              .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

              this.rowDivider()

              // 侧边导航布局
              Row({ space: 12 }) {
                Column({ space: 3 }) {
                  Text('侧边导航布局')
                    .fontFamily(this.appFontFamily('侧边导航布局'))
                    .fontWeight(this.titleWeight())
                    .fontSize(16)
                    .lineHeight(22)
                    .fontColor(this.autoDeviceForm ? HwColor.textSecondary : HwColor.textPrimary)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(this.autoDeviceForm ? '由设备形态自动控制'
                    : (this.is2in1 ? 'PC 侧边导航样式（2in1 默认侧栏）' : 'PC 侧边导航样式（平板默认关闭）'))
                    .fontFamily(this.appFontFamily('PC 侧边导航样式'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .lineHeight(17)
                    .fontColor(HwColor.textSecondary)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.pcLayoutEnabled })
                  .selectedColor(HwColor.primary)
                  .enabled(!this.autoDeviceForm)
                  .onChange((isOn: boolean) => {
                    this.pcLayoutEnabled = isOn;
                    this.updateBoolean('pcLayoutEnabled', isOn);
                    if (isOn && this.autoMultiColumn) {
                      this.setAutoMultiColumn(false);
                    }
                    if (isOn && this.homeSmoothSwitch) {
                      this.homeSmoothSwitch = false;
                      this.updateBoolean('homeSmoothSwitch', false);
                    }
                  })
              }
              .width('100%')
              .constraintSize({ minHeight: 64 })
              .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
            }
            .width('100%')
            .borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
            .border({
              width: cardGlassBorderWidth(this.glassCardEnabled),
              color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
            })
            .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
            .clip(true)
          }

          // ── 重置 ──
          this.sectionCaption('重置')
          Column() {
            Button({ type: ButtonType.Normal, stateEffect: true }) {
              Row({ space: 12 }) {
                Column({ space: 3 }) {
                  Text('清空所有记住的设置项')
                    .fontFamily(this.appFontFamily('清空所有记住的设置项'))
                    .fontWeight(this.titleWeight())
                    .fontSize(16)
                    .lineHeight(22)
                    .fontColor(HwColor.danger)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('包括排序、温度、字体、背景、外观等')
                    .fontFamily(this.appFontFamily('包括排序、温度、字体、背景、外观等'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .lineHeight(17)
                    .fontColor(HwColor.textSecondary)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([HwColor.textSecondary])
              }
              .width('100%')
              .height('100%')
              .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .height(64)
            .padding(0)
            .borderRadius(0)
            .backgroundColor(Color.Transparent)
            .accessibilityText('清空所有记住的设置项')
            .onClick(() => {
              this.showClearAllDialog();
            })
          }
          .width('100%')
          .borderRadius(HwRadius.card)
          .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
          .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
          .border({
            width: cardGlassBorderWidth(this.glassCardEnabled),
            color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
          })
          .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
          .clip(true)
        }
        .width('100%')
        .constraintSize({ maxWidth: 880 })
        .padding({
          left: HwSpace.lg,
          right: HwSpace.lg,
          top: HwSpace.xs,
          bottom: HwSpace.xl + this.navigationBarHeight
        })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient(sheetSurfaceGradient(this.isDarkMode))
  }
}
