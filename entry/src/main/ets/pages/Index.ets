import { common } from '@kit.AbilityKit';
import { curves } from '@kit.ArkUI';
import { Boot } from '../viewmodel/Boot';
import { HomePage } from './HomePage';
import { RuleListPage } from './RuleListPage';
import { ScenePage } from './ScenePage';
import { LogPage } from './LogPage';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';

/**
 * 应用主界面：底部四个页签（首页 / 智能 / 场景 / 日志）。
 * 冷启动先恢复数据，恢复完成前显示占位，避免“先默认值后跳变”。
 */
@Entry
@Component
struct Index {
  @StorageProp('appReady') ready: boolean = false;
  @StorageProp('topSafeAreaPx') topSafeAreaPx: number = 0;
  @State currentTab: number = 0;
  @State pressedTab: number = -1;
  private controller: TabsController = new TabsController();

  private topSafeArea(): number {
    const inset: number = this.getUIContext().px2vp(this.topSafeAreaPx);
    return inset > 0 ? Math.max(inset, 24) : 24;
  }

  private tabAccent(position: number): string {
    return AppTheme.primary;
  }

  private tabSoft(position: number): string {
    return AppTheme.primarySoft;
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
    Stack() {
      if (this.currentTab === position || this.pressedTab === position) {
        Row()
          .width('100%')
          .height(52)
          .borderRadius(25)
          .linearGradient({
            angle: 145,
            colors: [[this.tabSoft(position), 0.0], ['#D9FFFFFF', 1.0]]
          })
          .border({
            width: this.currentTab === position ? 0.8 : 0.4,
            color: this.currentTab === position ? '#DFFFFFFF' : '#70FFFFFF'
          })
          .shadow({
            radius: this.pressedTab === position ? 20 : (this.currentTab === position ? 14 : 8),
            color: this.pressedTab === position ? this.tabAccent(position) + '32' : '#18B9753F',
            offsetX: 0,
            offsetY: 4
          })
      }

      Column({ space: 2 }) {
        AppIcon({
          name: icon,
          iconSize: 21,
          color: this.currentTab === position ? this.tabAccent(position) : AppTheme.inkMuted,
          weight: this.currentTab === position ? 2.2 : 1.7,
          effectSeed: this.currentTab === position ? position + 1 : 0
        })
        Text(title)
          .fontSize(9)
          .fontColor(this.currentTab === position ? this.tabAccent(position) : AppTheme.inkMuted)
          .fontWeight(this.currentTab === position ? FontWeight.Bold : FontWeight.Medium)
      }
      .scale({
        x: this.pressedTab === position ? 0.94 : 1,
        y: this.pressedTab === position ? 0.94 : 1
      })
      .translate({ y: this.currentTab === position ? -1 : 0 })
    }
    .layoutWeight(1)
    .height(52)
    .borderRadius(25)
    .animation({ curve: curves.springMotion(0.34, 0.78) })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressedTab = position;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressedTab = -1;
      }
    })
    .onClick(() => {
      this.currentTab = position;
      this.controller.changeIndex(position);
    })
  }

  @Builder
  floatingDock() {
    Stack({ alignContent: Alignment.Center }) {
      Circle({ width: 136, height: 136 })
        .foregroundColor(this.tabSoft(this.currentTab))
        .opacity(0.62)
        .blur(22)
        .translate({ x: -142 + this.currentTab * 94.5, y: 18 })
        .hitTestBehavior(HitTestMode.None)
        .animation({ curve: curves.springMotion(0.42, 0.8) })

      Row()
        .width('100%')
        .height('100%')
        .borderRadius(31)
        .linearGradient({
          angle: 152,
          colors: [['#42FFFFFF', 0.0], ['#00FFFFFF', 0.52], ['#14FFFFFF', 1.0]]
        })
        .hitTestBehavior(HitTestMode.None)

      Row() {
        this.tabItem('home', '首页', 0)
        this.tabItem('smart', '智能', 1)
        this.tabItem('scene', '场景', 2)
        this.tabItem('log', '日志', 3)
      }
      .width('100%')
      .height(52)
      .padding({ left: 3, right: 3 })

      Row()
        .width('62%')
        .height(1)
        .borderRadius(1)
        .backgroundColor('#CFFFFFFF')
        .translate({ y: -29 })
        .hitTestBehavior(HitTestMode.None)
    }
    .width('92%')
    .height(62)
    .padding(5)
    .backgroundEffect({
      radius: 34,
      saturation: 1.7,
      brightness: 1.14,
      color: '#6EFFFFFF',
      adaptiveColor: AdaptiveColor.AVERAGE
    })
    .backgroundColor('#12FFFFFF')
    .border({ width: 0.9, color: '#F2FFFFFF' })
    .borderRadius(31)
    .shadow({
      radius: 34,
      color: '#382A1A0A',
      offsetX: 0,
      offsetY: 13
    })
    .clip(true)
    .margin({ bottom: 16 })
  }

  @Builder
  skeleton() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40).color(AppTheme.primary)
      Text('正在恢复上次的规则与设备状态…')
        .fontSize(13)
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
          Tabs({ barPosition: BarPosition.End, index: this.currentTab, controller: this.controller }) {
            TabContent() {
              HomePage()
            }.tabBar(this.tabItem('home', '首页', 0))

            TabContent() {
              RuleListPage()
            }.tabBar(this.tabItem('smart', '智能', 1))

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
    .backgroundColor(AppTheme.bg)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
