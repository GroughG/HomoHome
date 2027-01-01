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
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { uiAppearance } from '@kit.ArkUI';
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs, picker } from '@kit.CoreFileKit';
import { text } from '@kit.ArkGraphics2D';
import { HwColor, HwRadius, HwSpace } from '../utils/DesignTokens';
import { loadCustomFonts, resolveAppFontFamily } from '../utils/CustomFonts';
import { WALLPAPER_PRESETS, WallpaperPresetOption } from './AppBackground';
import { AppSettingsStore } from '../storage/AppSettingsStore';
import { FeedbackLogService } from '../services/FeedbackLogService';
import { Haptic } from '../utils/Haptic';
import {
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  cardMaterialModifier,
  describeSystemMaterialStatus,
  surfaceCardBackground
} from '../utils/SystemMaterial';

/**
 * 「背景与外观」设置内容。
 *
 * 不包含页面导航与滚动容器，既作为设置半屏卡片内的二级内容，
 * 也被独立的外观设置路由复用。视觉与 SettingsSheet 一致：
 * 分组标题 + 圆角卡片 + 统一行高与分隔线。
 */
@Component
export struct AppearanceSettingsContent {
  @Prop pageMode: boolean = false;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @StorageProp('isDarkMode') isDarkMode: boolean = false;
  @StorageLink('backgroundImage') wallpaperImage: string = '';
  @StorageLink('wallpaperPreset') wallpaperPreset: string = '';
  @StorageLink('wallpaperBlur') wallpaperBlur: number = 24;
  @StorageLink('wallpaperDim') wallpaperDim: number = 38;
  @StorageLink('autoMultiColumn') autoMultiColumn: boolean = false;
  @StorageLink('fontMode') fontMode: string = 'system';
  @StorageLink('fontFamilyEn') fontFamilyEn: string = 'system';
  @StorageLink('fontFamilyZh') fontFamilyZh: string = 'system';
  @StorageLink('fontSizeMode') fontSizeMode: string = 'system';
  @StorageLink('fontSizeValue') fontSizeValue: number = 16;
  @StorageLink('fontWeightMode') fontWeightMode: string = 'system';
  @StorageLink('fontWeightValue') fontWeightValue: number = 400;
  @StorageLink('cardsFromTop') cardsFromTop: boolean = true;
  @StorageLink('glassCardEnabled') glassCardEnabled: boolean = true;
  @StorageLink('immersiveLightEnabled') immersiveLightEnabled: boolean = true;
  @StorageLink('customFonts') customFonts: string[] = [];
  @StorageProp('navigationBarHeight') navigationBarHeight: number = 0;
  @State themeMode: number = AppSettingsStore.getNumber('themeMode', ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
  @State backgroundMessage: string = '';
  @State fontMessage: string = '';
  @State availableFonts: string[] = [];

  aboutToAppear(): void {
    this.loadCustomFonts();
    this.refreshAvailableFonts();
    this.applyFontSizeScale();
  }

  private appFontFamily(content: string): string {
    return resolveAppFontFamily(content, this.fontMode, this.fontFamilyZh, this.fontFamilyEn);
  }

  private appFontWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 400;
  }

  private titleWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 500;
  }

  private changeTheme(mode: ConfigurationConstant.ColorMode): void {
    if (mode === this.themeMode) {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      AppSettingsStore.setNumber('themeMode', mode);
      context.getApplicationContext().setColorMode(mode);
      this.themeMode = mode;
    } catch (_err) {
      AppSettingsStore.setNumber('themeMode', this.themeMode);
      this.getUIContext().getPromptAction().showToast({ message: '深色模式切换失败' });
    }
  }

  private themeModeLabel(): string {
    if (this.themeMode === ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT) {
      return '始终浅色';
    }
    if (this.themeMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      return '始终深色';
    }
    return '跟随系统';
  }

  private backgroundLabel(): string {
    if (this.wallpaperPreset.length > 0) {
      return '内置氛围';
    }
    return this.wallpaperImage.length > 0 ? '自定义照片' : '纯净默认';
  }

  private hasCustomBackground(): boolean {
    return this.wallpaperPreset.length > 0 || this.wallpaperImage.length > 0;
  }

  private presetSelected(presetId: string): boolean {
    if (presetId.length === 0) {
      return this.wallpaperPreset.length === 0 && this.wallpaperImage.length === 0;
    }
    return this.wallpaperPreset === presetId;
  }

  private fontDir(): string {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return `${context.filesDir}/custom_fonts`;
  }

  loadCustomFonts(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    loadCustomFonts(context.filesDir, this.customFonts);
  }

  async refreshAvailableFonts(): Promise<void> {
    const names: string[] = [];
    for (let i = 0; i < this.customFonts.length; i++) {
      const fileName = this.customFonts[i];
      const alias = fileName.substring(0, fileName.length - 4);
      if (names.indexOf(alias) < 0) {
        names.push(alias);
      }
    }
    try {
      const systemFonts = await text.getSystemFontFullNamesByType(text.SystemFontType.ALL);
      for (let i = 0; i < systemFonts.length; i++) {
        const family = systemFonts[i];
        if (names.indexOf(family) < 0) {
          names.push(family);
        }
      }
    } catch (_err) {
    }
    this.availableFonts = names;
  }

  async pickBackgroundImage(layout: string = ''): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const imagePicker = new photoAccessHelper.PhotoViewPicker();
      const result = await imagePicker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (result.photoUris.length === 0) {
        return;
      }
      const sourceUri = result.photoUris[0];
      const tempPath = `${context.cacheDir}/background_source`;
      let cropUri = sourceUri;
      try {
        try {
          fs.unlinkSync(tempPath);
        } catch (_ignored) {
        }
        await fs.copyFile(sourceUri, tempPath);
        cropUri = `file://${tempPath}`;
      } catch (_copyErr) {
        // Keep the picker URI when the sandbox copy is unavailable.
      }
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/BackgroundCropPage',
        params: { sourceUri: cropUri, layout: layout }
      });
    } catch (_err) {
      this.backgroundMessage = '选择图片失败';
    }
  }

  clearBackground(): void {
    this.wallpaperImage = '';
    this.wallpaperPreset = '';
    AppSettingsStore.delete('backgroundImage');
    AppSettingsStore.delete('wallpaperPreset');
    this.backgroundMessage = '已恢复默认纯净背景';
  }

  private selectWallpaperPreset(presetId: string): void {
    Haptic.soft();
    this.wallpaperPreset = presetId;
    AppSettingsStore.setString('wallpaperPreset', presetId);
    if (presetId.length === 0 && this.wallpaperImage.length > 0) {
      this.wallpaperImage = '';
      AppSettingsStore.delete('backgroundImage');
    }
    this.backgroundMessage = '';
  }

  private updateWallpaperBlur(value: number): void {
    const rounded = Math.round(value);
    this.wallpaperBlur = rounded;
    AppSettingsStore.setNumber('wallpaperBlur', rounded);
  }

  private updateWallpaperDim(value: number): void {
    const rounded = Math.round(value);
    this.wallpaperDim = rounded;
    AppSettingsStore.setNumber('wallpaperDim', rounded);
  }

  showClearBackgroundDialog(): void {
    this.getUIContext().showAlertDialog({
      title: '清空背景',
      message: '确定要清空当前自定义背景吗？清空后无法恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空',
        fontColor: HwColor.danger,
        action: () => {
          this.clearBackground();
        }
      }
    });
  }

  async uploadFont(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const documentPicker = new picker.DocumentViewPicker(context);
      const result = await documentPicker.select({
        maxSelectNumber: 1,
        fileSuffixFilters: ['.ttf', '.otf']
      });
      if (result.length === 0) {
        return;
      }
      const sourceUri = result[0];
      let srcFile: fs.File | undefined = undefined;
      let fileName = '';
      try {
        srcFile = fs.openSync(sourceUri, fs.OpenMode.READ_ONLY);
        fileName = srcFile.name;
      } catch (_openErr) {
        this.fontMessage = '无法读取所选字体文件';
        return;
      }
      if (fileName.length === 0) {
        try {
          const rawName = sourceUri.split('/').pop() ?? '';
          fileName = decodeURIComponent(rawName);
        } catch (_nameErr) {
          this.fontMessage = '无法识别字体文件名';
          return;
        }
      }
      if (srcFile === undefined) {
        this.fontMessage = '无法读取所选字体文件';
        return;
      }
      const lowerName = fileName.toLowerCase();
      if (!lowerName.endsWith('.ttf') && !lowerName.endsWith('.otf')) {
        fs.closeSync(srcFile);
        this.fontMessage = '仅支持 ttf / otf 字体文件';
        return;
      }
      const dir = this.fontDir();
      if (!fs.accessSync(dir)) {
        fs.mkdirSync(dir);
      }
      const ext = lowerName.endsWith('.ttf') ? '.ttf' : '.otf';
      const base = fileName.substring(0, fileName.length - 4);
      let targetName = fileName;
      let index = 1;
      while (fs.accessSync(`${dir}/${targetName}`)) {
        targetName = `${base}_${index}${ext}`;
        index++;
      }
      const targetPath = `${dir}/${targetName}`;
      const dstFile = fs.openSync(targetPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      try {
        const buffer = new ArrayBuffer(1024 * 1024);
        while (true) {
          const readLen = fs.readSync(srcFile.fd, buffer);
          if (readLen <= 0) {
            break;
          }
          fs.writeSync(dstFile.fd, buffer, { length: readLen });
        }
      } finally {
        fs.closeSync(dstFile);
        fs.closeSync(srcFile);
      }
      const alias = targetName.substring(0, targetName.length - 4);
      try {
        text.FontCollection.getGlobalInstance().loadFontSyncWithCheck(alias, `file://${targetPath}`);
      } catch (_verifyErr) {
        try {
          fs.unlinkSync(targetPath);
        } catch (_ignored) {
        }
        this.fontMessage = '字体文件无效，请上传有效的 ttf / otf 文件';
        return;
      }
      const nextFonts: string[] = this.customFonts.slice();
      nextFonts.push(targetName);
      this.customFonts = nextFonts;
      AppSettingsStore.setStringArray('customFonts', nextFonts);
      this.refreshAvailableFonts();
      this.fontMessage = '字体上传成功';
    } catch (_err) {
      this.fontMessage = '上传字体失败';
    }
  }

  setFontMode(mode: string): void {
    this.fontMode = mode;
    AppSettingsStore.setString('fontMode', mode);
  }

  setFontFamily(isEnglish: boolean, family: string): void {
    if (isEnglish) {
      this.fontFamilyEn = family;
      AppSettingsStore.setString('fontFamilyEn', family);
    } else {
      this.fontFamilyZh = family;
      AppSettingsStore.setString('fontFamilyZh', family);
    }
  }

  setFontSizeMode(mode: string): void {
    this.fontSizeMode = mode;
    AppSettingsStore.setString('fontSizeMode', mode);
    this.applyFontSizeScale();
  }

  setFontWeightMode(mode: string): void {
    this.fontWeightMode = mode;
    AppSettingsStore.setString('fontWeightMode', mode);
  }

  onFontSizeChange(value: number): void {
    const rounded = Math.round(value);
    this.fontSizeValue = rounded;
    AppSettingsStore.setNumber('fontSizeValue', rounded);
    this.applyFontSizeScale();
  }

  onFontWeightChange(value: number): void {
    const weight = Math.round(value / 100) * 100;
    this.fontWeightValue = weight;
    AppSettingsStore.setNumber('fontWeightValue', weight);
  }

  private applyFontSizeScale(): void {
    try {
      const appContext = (this.getUIContext().getHostContext() as common.UIAbilityContext).getApplicationContext();
      const scale = this.fontSizeMode === 'custom' ? this.fontSizeValue / 16 : uiAppearance.getFontScale();
      appContext.setFontSizeScale(scale);
    } catch (_err) {
    }
  }

  fontModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontMode('system');
        }
      },
      {
        value: '自定义字体',
        action: () => {
          this.setFontMode('custom');
        }
      }
    ];
  }

  fontFamilyMenu(isEnglish: boolean): MenuElement[] {
    const items: MenuElement[] = [
      {
        value: '跟随系统',
        action: () => {
          this.setFontFamily(isEnglish, 'system');
        }
      }
    ];
    for (let i = 0; i < this.availableFonts.length; i++) {
      const family = this.availableFonts[i];
      items.push({
        value: family,
        action: () => {
          this.setFontFamily(isEnglish, family);
        }
      });
    }
    return items;
  }

  fontSizeModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontSizeMode('system');
        }
      },
      {
        value: '自定义',
        action: () => {
          this.setFontSizeMode('custom');
        }
      }
    ];
  }

  fontWeightModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontWeightMode('system');
        }
      },
      {
        value: '自定义',
        action: () => {
          this.setFontWeightMode('custom');
        }
      }
    ];
  }

  private setBoolean(key: string, isOn: boolean): void {
    AppStorage.setOrCreate(key, isOn);
    AppSettingsStore.setBoolean(key, isOn);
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
  rowChevron() {
    SymbolGlyph($r('sys.symbol.chevron_right'))
      .fontSize(16)
      .fontColor([HwColor.textSecondary])
  }

  @Builder
  rowDivider() {
    Divider()
      .color(this.isDarkMode ? '#1FFFFFFF' : '#14000000')
      .margin({ left: HwSpace.lg, right: HwSpace.lg })
  }

  @Builder
  messageBanner(message: string) {
    Row({ space: 8 }) {
      SymbolGlyph($r('sys.symbol.checkmark_circle'))
        .fontSize(18)
        .fontColor([HwColor.primary])
      Text(message)
        .fontFamily(this.appFontFamily(message))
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

  @Builder
  themeOption(label: string, mode: ConfigurationConstant.ColorMode) {
    Text(label)
      .fontFamily(this.appFontFamily(label))
      .fontWeight(this.themeMode === mode ? this.titleWeight() : this.appFontWeight())
      .fontSize(14)
      .layoutWeight(1)
      .height(40)
      .textAlign(TextAlign.Center)
      .fontColor(this.themeMode === mode ? HwColor.accentText : HwColor.textSecondary)
      .borderRadius(10)
      .backgroundColor(this.themeMode === mode ? HwColor.accentFill : Color.Transparent)
      .accessibilityText(label + (this.themeMode === mode ? '，已选' : ''))
      .onClick(() => {
        this.changeTheme(mode);
      })
  }

  @Builder
  sliderRow(title: string, value: number, valueText: string, max: number) {
    Column({ space: 4 }) {
      Row() {
        Text(title)
          .fontFamily(this.appFontFamily(title))
          .fontWeight(this.titleWeight())
          .fontSize(16)
          .lineHeight(22)
          .fontColor(HwColor.textPrimary)
          .layoutWeight(1)
        Text(valueText)
          .fontFamily(this.appFontFamily(valueText))
          .fontWeight(this.titleWeight())
          .fontSize(14)
          .fontColor(HwColor.primary)
      }
      .width('100%')
      Slider({
        value: value,
        min: 0,
        max: max,
        step: 2,
        style: SliderStyle.InSet
      })
        .width('100%')
        .selectedColor(HwColor.primary)
        .blockColor(HwColor.primary)
        .onChange((val: number) => {
          if (title === '背景虚化') {
            this.updateWallpaperBlur(val);
          } else {
            this.updateWallpaperDim(val);
          }
        })
    }
    .width('100%')
    .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 14, bottom: 10 })
  }

  build() {
    Column() {
      if (this.pageMode) {
        Blank().height(56 + this.statusBarHeight)
      }
      if (this.backgroundMessage.length > 0) {
        this.messageBanner(this.backgroundMessage)
      }
      if (this.fontMessage.length > 0) {
        this.messageBanner(this.fontMessage)
      }

      // ── 深色模式 ──
      this.sectionCaption('深色模式')
      Column() {
        Row({ space: 4 }) {
          this.themeOption('跟随系统', ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET)
          this.themeOption('始终浅色', ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)
          this.themeOption('始终深色', ConfigurationConstant.ColorMode.COLOR_MODE_DARK)
        }
        .width('100%')
        .padding(4)
        .borderRadius(14)
        .backgroundColor(this.isDarkMode ? '#1FFFFFFF' : '#0A000000')
      }
      .width('100%')
      .padding(8)
      .borderRadius(HwRadius.card)
      .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
      .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
      .border({
        width: cardGlassBorderWidth(this.glassCardEnabled),
        color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
      })
      .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
      .clip(true)

      // ── 背景 ──
      this.sectionCaption('背景')
      Column() {
        Row({ space: 12 }) {
          this.rowTexts('氛围背景', `当前：${this.backgroundLabel()}`)
        }
        .width('100%')
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 14, bottom: 12 })

        Row({ space: 8 }) {
          ForEach(WALLPAPER_PRESETS, (preset: WallpaperPresetOption) => {
            Column({ space: 6 }) {
              Stack({ alignContent: Alignment.Center }) {
                Column()
                  .width('100%')
                  .height(44)
                  .borderRadius(12)
                  .linearGradient({
                    angle: 160,
                    colors: this.isDarkMode ? preset.darkColors : preset.lightColors
                  })
                  .border({
                    width: this.presetSelected(preset.id) ? 2 : 1,
                    color: this.presetSelected(preset.id)
                      ? HwColor.primary
                      : (this.isDarkMode ? '#33FFFFFF' : '#1F000000')
                  })
                if (this.presetSelected(preset.id)) {
                  Stack({ alignContent: Alignment.Center }) {
                    SymbolGlyph($r('sys.symbol.checkmark'))
                      .fontSize(12)
                      .fontColor([Color.White])
                  }
                  .width(18)
                  .height(18)
                  .borderRadius(9)
                  .backgroundColor(HwColor.primary)
                }
              }
              .width('100%')
              Text(preset.label)
                .fontFamily(this.appFontFamily(preset.label))
                .fontWeight(this.presetSelected(preset.id) ? this.titleWeight() : this.appFontWeight())
                .fontSize(12)
                .fontColor(this.presetSelected(preset.id) ? HwColor.primary : HwColor.textSecondary)
                .maxLines(1)
            }
            .layoutWeight(1)
            .onClick(() => {
              this.selectWallpaperPreset(preset.id);
            })
          }, (preset: WallpaperPresetOption) => preset.id || 'pure')
        }
        .width('100%')
        .padding({ left: HwSpace.lg, right: HwSpace.lg, bottom: 16 })

        this.rowDivider()

        Row({ space: 12 }) {
          this.rowTexts(this.wallpaperImage.length > 0 ? '更换照片' : '从相册选图',
            this.autoMultiColumn ? '自动多栏开启时暂不支持自定义背景' : '选择图片作为应用背景')
          this.rowChevron()
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
        .enabled(!this.autoMultiColumn)
        .opacity(this.autoMultiColumn ? 0.5 : 1)
        .accessibilityText('从相册选择背景图片')
        .onClick(() => {
          this.pickBackgroundImage();
        })

        if (this.hasCustomBackground()) {
          this.rowDivider()
          Row({ space: 12 }) {
            Column({ space: 3 }) {
              Text('恢复纯净背景')
                .fontFamily(this.appFontFamily('恢复纯净背景'))
                .fontWeight(this.titleWeight())
                .fontSize(16)
                .lineHeight(22)
                .fontColor(HwColor.primary)
                .maxLines(1)
              Text('移除自定义照片和内置氛围')
                .fontFamily(this.appFontFamily('移除自定义照片和内置氛围'))
                .fontWeight(this.appFontWeight())
                .fontSize(12)
                .lineHeight(17)
                .fontColor(HwColor.textSecondary)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            this.rowChevron()
          }
          .width('100%')
          .constraintSize({ minHeight: 64 })
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          .accessibilityText('恢复纯净背景')
          .onClick(() => {
            this.showClearBackgroundDialog();
          })
        }

        if (this.wallpaperImage.length > 0 && this.wallpaperPreset.length === 0) {
          this.rowDivider()
          this.sliderRow('背景虚化', this.wallpaperBlur, `${Math.round(this.wallpaperBlur)}`, 60)
          this.rowDivider()
          this.sliderRow('柔雾蒙版', this.wallpaperDim, `${Math.round(this.wallpaperDim)}%`, 80)
        }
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

      // ── 材质与布局 ──
      this.sectionCaption('材质与布局')
      Column() {
        Row({ space: 12 }) {
          this.rowTexts('鸿蒙沉浸玻璃材质', describeSystemMaterialStatus())
          Toggle({ type: ToggleType.Switch, isOn: this.glassCardEnabled })
            .selectedColor(HwColor.primary)
            .onChange((isOn: boolean) => {
              this.setBoolean('glassCardEnabled', isOn);
              FeedbackLogService.recordOperation('SETTING', isOn ? '开启玻璃质感卡片' : '关闭玻璃质感卡片');
            })
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

        this.rowDivider()

        Row({ space: 12 }) {
          this.rowTexts('沉浸光感交互反馈', '触摸卡片与控件时触发 HarmonyOS 原生光随指动、形变与边缘点光源')
          Toggle({ type: ToggleType.Switch, isOn: this.immersiveLightEnabled })
            .selectedColor(HwColor.primary)
            .onChange((isOn: boolean) => {
              this.setBoolean('immersiveLightEnabled', isOn);
              FeedbackLogService.recordOperation('SETTING', isOn ? '开启沉浸光感交互' : '关闭沉浸光感交互');
            })
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })

        this.rowDivider()

        Row({ space: 12 }) {
          this.rowTexts('所有页面卡片从顶部开始排列', '开启后首页、设备详情、信息、我的、房间等页面内容从顶部开始排列')
          Toggle({ type: ToggleType.Switch, isOn: this.cardsFromTop })
            .selectedColor(HwColor.primary)
            .onChange((isOn: boolean) => {
              this.setBoolean('cardsFromTop', isOn);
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

      // ── 字体 ──
      this.sectionCaption('字体')
      Column() {
        Row({ space: 12 }) {
          this.rowTexts('更换字体', this.fontMode === 'custom' ? '自定义字体' : '跟随系统')
          this.rowChevron()
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
        .accessibilityText('更换字体')
        .bindMenu(this.fontModeMenu())

        if (this.customFonts.length > 0) {
          this.rowDivider()
          Row({ space: 12 }) {
            this.rowTexts('管理字体', `改名、删除已上传的 ${this.customFonts.length} 个字体`)
            this.rowChevron()
          }
          .width('100%')
          .constraintSize({ minHeight: 64 })
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          .accessibilityText('管理字体')
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/FontManagePage' });
          })
        }

        if (this.fontMode === 'custom') {
          this.rowDivider()
          Row({ space: 12 }) {
            this.rowTexts('英文/数字字体', this.fontFamilyEn === 'system' ? '跟随系统' : this.fontFamilyEn)
            this.rowChevron()
          }
          .width('100%')
          .constraintSize({ minHeight: 64 })
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          .accessibilityText('英文/数字字体')
          .bindMenu(this.fontFamilyMenu(true))

          this.rowDivider()
          Row({ space: 12 }) {
            this.rowTexts('中文字体', this.fontFamilyZh === 'system' ? '跟随系统' : this.fontFamilyZh)
            this.rowChevron()
          }
          .width('100%')
          .constraintSize({ minHeight: 64 })
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          .accessibilityText('中文字体')
          .bindMenu(this.fontFamilyMenu(false))

          this.rowDivider()
          Row({ space: 12 }) {
            this.rowTexts('上传字体', `支持 ttf / otf，已上传 ${this.customFonts.length} 个`)
            this.rowChevron()
          }
          .width('100%')
          .constraintSize({ minHeight: 64 })
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
          .accessibilityText('上传字体')
          .onClick(() => {
            this.uploadFont();
          })
        }

        this.rowDivider()

        Row({ space: 12 }) {
          this.rowTexts('字体大小', this.fontSizeMode === 'custom'
            ? `自定义（${this.fontSizeValue}）` : '跟随系统')
          this.rowChevron()
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
        .accessibilityText('字体大小')
        .bindMenu(this.fontSizeModeMenu())

        if (this.fontSizeMode === 'custom') {
          this.rowDivider()
          Column({ space: 4 }) {
            Row() {
              Text('字体大小')
                .fontFamily(this.appFontFamily('字体大小'))
                .fontWeight(this.titleWeight())
                .fontSize(16)
                .fontColor(HwColor.textPrimary)
                .layoutWeight(1)
              Text(`${this.fontSizeValue}`)
                .fontFamily(this.appFontFamily(`${this.fontSizeValue}`))
                .fontWeight(this.titleWeight())
                .fontSize(14)
                .fontColor(HwColor.primary)
            }
            .width('100%')
            Slider({
              value: this.fontSizeValue,
              min: 12,
              max: 28,
              step: 1,
              style: SliderStyle.OutSet
            })
              .width('100%')
              .showSteps(true)
              .selectedColor(HwColor.primary)
              .blockColor(HwColor.primary)
              .onChange((value: number) => {
                this.onFontSizeChange(value);
              })
          }
          .width('100%')
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 12, bottom: 10 })
        }

        this.rowDivider()

        Row({ space: 12 }) {
          this.rowTexts('字体粗细', this.fontWeightMode === 'custom'
            ? `自定义（${this.fontWeightValue}）` : '跟随系统')
          this.rowChevron()
        }
        .width('100%')
        .constraintSize({ minHeight: 64 })
        .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 10, bottom: 10 })
        .accessibilityText('字体粗细')
        .bindMenu(this.fontWeightModeMenu())

        if (this.fontWeightMode === 'custom') {
          this.rowDivider()
          Column({ space: 4 }) {
            Row() {
              Text('字体粗细')
                .fontFamily(this.appFontFamily('字体粗细'))
                .fontWeight(this.titleWeight())
                .fontSize(16)
                .fontColor(HwColor.textPrimary)
                .layoutWeight(1)
              Text(`${this.fontWeightValue}`)
                .fontFamily(this.appFontFamily(`${this.fontWeightValue}`))
                .fontWeight(this.titleWeight())
                .fontSize(14)
                .fontColor(HwColor.primary)
            }
            .width('100%')
            Slider({
              value: this.fontWeightValue,
              min: 100,
              max: 900,
              step: 100,
              style: SliderStyle.OutSet
            })
              .width('100%')
              .showSteps(true)
              .selectedColor(HwColor.primary)
              .blockColor(HwColor.primary)
              .onChange((value: number) => {
                this.onFontWeightChange(value);
              })
          }
          .width('100%')
          .padding({ left: HwSpace.lg, right: HwSpace.lg, top: 12, bottom: 10 })
        }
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
    .alignItems(HorizontalAlign.Start)
    .padding({
      left: HwSpace.lg,
      right: HwSpace.lg,
      top: HwSpace.xs,
      bottom: HwSpace.xl + this.navigationBarHeight
    })
  }
}
