import { common } from '@kit.AbilityKit';
import { Boot } from '../viewmodel/Boot';
import { HomePage } from './HomePage';
import { RuleListPage } from './RuleListPage';
import { ScenePage } from './ScenePage';
import { LogPage } from './LogPage';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';

/**
 * 应用主界面：底部四个页签（首页 / 自动化 / 场景 / 日志）。
 * 冷启动先恢复数据，恢复完成前显示占位，避免“先默认值后跳变”。
 */
@Entry
@Component
struct Index {
  @StorageProp('appReady') ready: boolean = false;
  @StorageProp('topSafeAreaPx') topSafeAreaPx: number = 0;
  @StorageProp('fontScale') fontScale: number = 1;
  @State currentTab: number = 0;
  @State pressedTab: number = -1;

  private topSafeArea(): number {
    const inset: number = this.getUIContext().px2vp(this.topSafeAreaPx);
    return inset > 0 ? Math.max(inset, 24) : 24;
  }

  private tabAccent(): ResourceColor {
    return AppTheme.primary;
  }

  private tabSoft(): ResourceColor {
    return AppTheme.primarySoft;
  }

  private dockHeight(): number {
    return this.fontScale > 1.5 ? 96 : 72;
  }

  private tabHeight(): number {
    return this.fontScale > 1.5 ? 80 : 60;
  }

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx !== undefined) {
      Boot.start(ctx as common.UIAbilityContext);
    }
  }

  onBackPress(): boolean {
    Boot.flush();
    return false;
  }

  @Builder
  tabItem(icon: string, title: string, position: number) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.currentTab === position || this.pressedTab === position) {
          Row()
            .width(46)
            .height(30)
            .borderRadius(15)
            .backgroundColor(this.currentTab === position ? this.tabSoft() : AppTheme.surfaceSoft)
        }
        AppIcon({
          name: icon,
          iconSize: 21,
          color: this.currentTab === position ? this.tabAccent() : AppTheme.inkMuted,
          weight: this.currentTab === position ? 2 : 1.7,
          effectSeed: this.currentTab === position ? position + 1 : 0
        })
      }
      .width(44)
      .height(30)
      Text(title)
        .fontSize(12)
        .fontColor(this.currentTab === position ? AppTheme.primary : AppTheme.inkMuted)
        .fontWeight(this.currentTab === position ? FontWeight.Medium : FontWeight.Regular)
    }
    .layoutWeight(1)
    .height(this.tabHeight())
    .justifyContent(FlexAlign.Center)
    .scale({
      x: this.pressedTab === position ? 0.96 : 1,
      y: this.pressedTab === position ? 0.96 : 1
    })
    .accessibilityText(title)
    .animation({ duration: AppTheme.durationFast, curve: AppTheme.motionCurve })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressedTab = position;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressedTab = -1;
      }
    })
    .onClick(() => {
      this.currentTab = position;
    })
  }

  @Builder
  floatingDock() {
    Row() {
      this.tabItem('home', '首页', 0)
      this.tabItem('smart', '自动化', 1)
      this.tabItem('scene', '场景', 2)
      this.tabItem('log', '日志', 3)
    }
    .width('94%')
    .height(this.dockHeight())
    .padding({ left: 8, right: 8, top: 5, bottom: 5 })
    .backgroundEffect({
      radius: 32,
      saturation: 1.35,
      brightness: 1.06,
      color: AppTheme.glassBlur,
      adaptiveColor: AdaptiveColor.AVERAGE
    })
    .backgroundColor(AppTheme.glassTint)
    .border({ width: 0.8, color: AppTheme.glassBorder })
    .borderRadius(AppTheme.radiusXL)
    .shadow({
      radius: 18,
      color: AppTheme.shadowStrongColor,
      offsetX: 0,
      offsetY: 6
    })
    .clip(true)
    .margin({ bottom: 10 })
  }

  @Builder
  skeleton() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40).color(AppTheme.primary)
      Text('正在恢复上次的规则与设备状态…')
        .fontSize(AppTheme.fontCaption)
        .fontColor(AppTheme.inkMuted)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        if (!this.ready) {
          this.skeleton()
        } else {
          Tabs({ barPosition: BarPosition.End, index: this.currentTab }) {
            TabContent() {
              HomePage()
            }.tabBar(this.tabItem('home', '首页', 0))

            TabContent() {
              RuleListPage()
            }.tabBar(this.tabItem('smart', '自动化', 1))

            TabContent() {
              ScenePage()
            }.tabBar(this.tabItem('scene', '场景', 2))

            TabContent() {
              LogPage()
            }.tabBar(this.tabItem('log', '日志', 3))
          }
          .barHeight(0)
          .barBackgroundColor(Color.Transparent)
          .divider({ strokeWidth: 0, color: Color.Transparent })
          .scrollable(false)
          .animationDuration(260)
          .onChange((index: number) => {
            this.currentTab = index;
          })
        }
      }
      .width('100%')
      .height('100%')
      .padding({ bottom: 0 })

      if (this.ready) {
        this.floatingDock()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.topSafeArea() })
    .linearGradient({
      angle: 165,
      colors: [[AppTheme.bg, 0.0], [AppTheme.bgElevated, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
