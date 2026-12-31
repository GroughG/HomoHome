/*
 * HomoHome — PC/2in1 首页侧栏容器。
 * 侧栏与透窗模糊由官方 HdsSideBar 提供；菜单使用透明行布局，确保选中灰色可调且不遮住底层模糊。
 */

import { HdsSideBar } from '@kit.UIDesignKit';

@ComponentV2
export struct HomeSideBarShell {
  @Param sideBarWidth: number = 240;
  @Param selectedIndex: number = 0;
  @Param unreadCount: number = 0;
  @Param topInset: number = 0;
  @Param pageTitle: string = '';
  @Param isDarkMode: boolean = false;
  @Param enableBoundaryMask: boolean = false;
  @Param boundaryMaskColor: ResourceColor = Color.Transparent;
  @Event onSelectedIndexChange?: (index: number) => void;
  @BuilderParam contentBuilder: () => void = this.defaultContent;
  @Local isShowSideBar: boolean = true;

  @Builder
  defaultContent() {
    Column()
      .width('100%')
      .height('100%')
  }

  private selectedBackgroundColor(): ResourceColor {
    // 半透明灰色：既不抢壁纸模糊，也能明确区分选中项。
    return this.isDarkMode ? '#334D5968' : '#337C838D';
  }

  private itemTextColor(selected: boolean): ResourceColor {
    if (this.isDarkMode) {
      return selected ? '#F3F6FA' : '#C4CDD8';
    }
    return selected ? '#1F2329' : '#4B5663';
  }

  @Builder
  menuItem(index: number, label: string, normalIcon: Resource, selectedIcon: Resource) {
    Row({ space: 12 }) {
      SymbolGlyph(this.selectedIndex === index ? selectedIcon : normalIcon)
        .fontSize(24)
        .fontColor([this.selectedIndex === index ? (this.isDarkMode ? '#F3F6FA' : '#1F2329')
          : (this.isDarkMode ? '#C4CDD8' : '#5A6572')])
      Text(label)
        .fontWeight(this.selectedIndex === index ? FontWeight.Medium : FontWeight.Regular)
        .fontSize(16)
        .fontColor(this.itemTextColor(this.selectedIndex === index))
        .maxLines(1)
        .layoutWeight(1)
      if (index === 2 && this.unreadCount > 0) {
        Text(this.unreadCount > 99 ? '99+' : String(this.unreadCount))
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor('#EF4444')
          .borderRadius(9)
          .padding({ left: 5, right: 5, top: 1, bottom: 1 })
      }
    }
    .width('100%')
    .height(46)
    .padding({ left: 11, right: 11 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(this.selectedIndex === index ? this.selectedBackgroundColor() : Color.Transparent)
    .borderRadius(10)
    .onClick(() => {
      if (this.selectedIndex !== index) {
        this.onSelectedIndexChange?.(index);
      }
    })
  }

  @Builder
  sideBarPanel() {
    Column({ space: 2 }) {
      this.menuItem(0, '首页', $r('sys.symbol.house'), $r('sys.symbol.house_fill'))
      this.menuItem(1, '智能', $r('sys.symbol.lightbulb'), $r('sys.symbol.lightbulb_fill'))
      this.menuItem(2, '信息', $r('sys.symbol.bell'), $r('sys.symbol.bell_fill'))
      this.menuItem(3, '我的', $r('sys.symbol.person'), $r('sys.symbol.person_fill'))
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: this.topInset + 56 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  contentPanel() {
    Stack({ alignContent: Alignment.TopStart }) {
      this.contentBuilder()
      if (this.enableBoundaryMask) {
        Row()
          .width(14)
          .height('100%')
          .backgroundColor(this.boundaryMaskColor)
          .hitTestBehavior(HitTestMode.None)
      }
      if (this.pageTitle.length > 0) {
        Row() {
          Text(this.pageTitle)
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.isDarkMode ? '#F4F8FF' : '#181C24')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .height(56)
        .padding({ left: 24, right: 200 })
        .position({ x: 0, y: this.topInset })
        .alignItems(VerticalAlign.Center)
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
  }

  build() {
    HdsSideBar({
      sideBarPanelBuilder: (): void => {
        this.sideBarPanel()
      },
      contentPanelBuilder: (): void => {
        this.contentPanel()
      },
      sideBarContainerType: SideBarContainerType.Embed,
      isShowSideBar: this.isShowSideBar,
      $isShowSideBar: (visible: boolean): void => {
        this.isShowSideBar = !visible;
      },
      sideBarWidth: this.sideBarWidth,
      minSideBarWidth: 220,
      maxSideBarWidth: 360,
      minContentWidth: 480,
      sideBarColor: Color.Transparent,
      contentColor: Color.Transparent,
      isSideBarBlur: true,
      autoHide: false,
      contentAreaMask: false
    })
      .width('100%')
      .height('100%')
  }
}
