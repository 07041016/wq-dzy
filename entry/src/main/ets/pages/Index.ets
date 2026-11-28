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
  @State currentTab: number = 0;
  private controller: TabsController = new TabsController();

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
    Column({ space: 4 }) {
      Stack() {
        if (this.currentTab === position) {
          Circle({ width: 34, height: 34 })
            .fill(AppTheme.primarySoft)
        }
        AppIcon({
          name: icon,
          iconSize: 21,
          color: this.currentTab === position ? AppTheme.primary : '#A7A39C',
          weight: this.currentTab === position ? 2.1 : 1.7,
          effectSeed: this.currentTab === position ? position + 1 : 0
        })
      }
      .width(38)
      .height(34)

      Text(title)
        .fontSize(10)
        .fontColor(this.currentTab === position ? AppTheme.ink : '#A7A39C')
        .fontWeight(this.currentTab === position ? FontWeight.Bold : FontWeight.Normal)
    }
    .width('100%')
    .height(70)
    .justifyContent(FlexAlign.Center)
    .animation({ curve: curves.springMotion(0.34, 0.78) })
  }

  @Builder
  skeleton() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40).color('#FF6900')
      Text('正在恢复上次的规则与设备状态…')
        .fontSize(13)
        .fontColor(AppTheme.inkMuted)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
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
          .barHeight(78)
          .barBackgroundColor('#EAFCFBF9')
          .barBackgroundBlurStyle(BlurStyle.Thin)
          .divider({ strokeWidth: 0, color: Color.Transparent })
          .scrollable(false)
          .animationDuration(260)
          .onChange((index: number) => {
            this.currentTab = index;
          })
        }
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.bg)
  }
}
