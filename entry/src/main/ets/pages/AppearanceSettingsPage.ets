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

import { HdsNavigation, HdsNavigationTitleMode, IconStyleMode } from '@kit.UIDesignKit';
import { gradientBlurStyle, titleBarEndPadding } from '../utils/NavTitleBar';
import { AppBackground } from '../components/AppBackground';
import { AppearanceSettingsContent } from '../components/AppearanceSettingsContent';

@Entry
@Component
struct AppearanceSettingsPage {
  private scroller: Scroller = new Scroller();
  @StorageProp('isDarkMode') isDarkMode: boolean = false;

  build() {
    HdsNavigation() {
      Stack({ alignContent: Alignment.TopStart }) {
        AppBackground()
        Scroll(this.scroller) {
          Column() {
            AppearanceSettingsContent({ pageMode: true })
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      .keyboardShortcut(FunctionKey.ESC, [], () => {
        this.getUIContext().getRouter().back();
      })
    }
    .titleBar({
      padding: titleBarEndPadding(),
      avoidLayoutSafeArea: true,
      style: gradientBlurStyle(this.isDarkMode),
      content: {
        title: { mainTitle: '背景与外观' },
        backIcon: {
          label: '返回',
          icon: $r('sys.symbol.chevron_backward'),
          type: IconStyleMode.NORMAL,
          isEnabled: true,
          action: () => {
            this.getUIContext().getRouter().back();
          }
        }
      }
    })
    .titleMode(HdsNavigationTitleMode.MINI)
    .mode(NavigationMode.Stack)
    .hideBackButton(false)
    .bindToScrollable([this.scroller])
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
  }
}
