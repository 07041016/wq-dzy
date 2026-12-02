import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { Boot } from '../viewmodel/Boot';
import { Keys } from '../model/Keys';

const DOMAIN = 0x0000;
const TOP_SAFE_AREA_KEY = 'topSafeAreaPx';

export default class EntryAbility extends UIAbility {
  private mainWindow: window.Window | undefined = undefined;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onDestroy');
  }

  private async configureImmersiveWindow(windowStage: window.WindowStage): Promise<void> {
    try {
      const mainWindow: window.Window = await windowStage.getMainWindow();
      this.mainWindow = mainWindow;
      AppStorage.setOrCreate<number>(Keys.FONT_SCALE, this.context.config.fontSizeScale ?? 1);
      await mainWindow.setWindowLayoutFullScreen(true);
      // 保留顶部状态栏，隐藏底部系统导航栏；全面屏手势仍然可用。
      await mainWindow.setWindowSystemBarEnable(['status']);
      const dark: boolean = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      await mainWindow.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        statusBarContentColor: dark ? '#F2FFFFFF' : '#E5000000',
        isStatusBarLightIcon: dark,
        navigationBarColor: '#00000000',
        navigationBarContentColor: dark ? '#F2FFFFFF' : '#E5000000',
        isNavigationBarLightIcon: dark
      });
      this.updateTopSafeArea(mainWindow);
      mainWindow.on('avoidAreaChange', (data: window.AvoidAreaOptions) => {
        if (data.type === window.AvoidAreaType.TYPE_SYSTEM) {
          AppStorage.setOrCreate<number>(TOP_SAFE_AREA_KEY, data.area.topRect.height);
        }
      });
    } catch (err) {
      hilog.warn(DOMAIN, 'Qishe', 'Failed to configure immersive window: %{public}s', JSON.stringify(err));
    }
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    AppStorage.setOrCreate<number>(Keys.FONT_SCALE, newConfig.fontSizeScale ?? 1);
    if (this.mainWindow === undefined) {
      return;
    }
    const dark: boolean = newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    this.mainWindow.setWindowSystemBarProperties({
      statusBarColor: '#00000000',
      statusBarContentColor: dark ? '#F2FFFFFF' : '#E5000000',
      isStatusBarLightIcon: dark,
      navigationBarColor: '#00000000',
      navigationBarContentColor: dark ? '#F2FFFFFF' : '#E5000000',
      isNavigationBarLightIcon: dark
    }).catch((err: Error) => {
      hilog.warn(DOMAIN, 'Qishe', 'Failed to update system bars: %{public}s', err.message);
    });
  }

  /** 记录状态栏实际高度，页面再把 px 转成 vp 进行避让。 */
  private updateTopSafeArea(mainWindow: window.Window): void {
    try {
      const area: window.AvoidArea = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      AppStorage.setOrCreate<number>(TOP_SAFE_AREA_KEY, area.topRect.height);
    } catch (err) {
      hilog.warn(DOMAIN, 'Qishe', 'Failed to read top safe area: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onWindowStageCreate');

    this.configureImmersiveWindow(windowStage).then(() => {
      windowStage.loadContent('pages/Index', (err) => {
        if (err.code) {
          hilog.error(DOMAIN, 'Qishe', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
          return;
        }
        hilog.info(DOMAIN, 'Qishe', 'Succeeded in loading the content.');
      });
    });

    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'Qishe', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onWindowStageDestroy');
    if (this.mainWindow !== undefined) {
      try {
        this.mainWindow.off('avoidAreaChange');
      } catch (err) {
        hilog.warn(DOMAIN, 'Qishe', 'Failed to remove avoid area listener: %{public}s', JSON.stringify(err));
      }
      this.mainWindow = undefined;
    }
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onForeground');
  }

  /** 退到后台时强制落盘，避免最后一次拖动丢失 */
  onBackground(): void {
    hilog.info(DOMAIN, 'Qishe', '%{public}s', 'Ability onBackground, flush state');
    Boot.flush();
  }
}
