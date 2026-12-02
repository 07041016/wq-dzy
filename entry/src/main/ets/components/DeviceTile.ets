import { Device } from '../model/Types';
import { Fmt } from '../model/Readers';
import { DeviceIcon } from './DeviceIcon';
import { AppTheme } from '../common/AppTheme';
import { AppSwitch } from './AppSwitch';

/**
 * 设备卡片：保留设备开关与进入控制面板两个原有入口。
 * 视觉上只呈现图标、名称、开关和一项核心参数。
 */
@Component
export struct DeviceTile {
  @Prop device: Device;
  @Prop @Watch('onPowerChanged') devicePower: boolean = false;
  @State switchOn: boolean = false;
  @State pressed: boolean = false;
  onToggle: (id: string) => void = (id: string) => {
  };
  onOpen: (id: string) => void = (id: string) => {
  };

  private hasProp(key: string): boolean {
    return Object.keys(this.device.props).indexOf(key) >= 0;
  }

  private cardTint(): ResourceColor {
    if (this.device.kind === 'light') {
      return AppTheme.lightTint;
    }
    if (this.device.kind === 'ac') {
      return AppTheme.acTint;
    }
    if (this.device.kind === 'fan') {
      return AppTheme.fanTint;
    }
    return AppTheme.curtainTint;
  }

  private cardInk(): ResourceColor {
    if (this.device.kind === 'light') {
      return AppTheme.lightInk;
    }
    if (this.device.kind === 'ac') {
      return AppTheme.acInk;
    }
    if (this.device.kind === 'fan') {
      return AppTheme.fanInk;
    }
    return AppTheme.curtainInk;
  }

  aboutToAppear(): void {
    this.switchOn = this.devicePower;
  }

  onPowerChanged(): void {
    this.switchOn = this.devicePower;
  }

  private summary(): string {
    if (!this.switchOn) {
      return '已关闭';
    }
    if (this.hasProp('brightness')) {
      return `${Fmt.num(this.device.props['brightness'], 0)}% 亮度`;
    }
    if (this.hasProp('temperature')) {
      return `${Fmt.num(this.device.props['temperature'], 0)} ℃`;
    }
    if (this.hasProp('speed')) {
      return `${Fmt.num(this.device.props['speed'], 0)} 档风速`;
    }
    if (this.hasProp('position')) {
      return `${Fmt.num(this.device.props['position'], 0)}% 开合`;
    }
    return '运行中';
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        DeviceIcon({
          kind: this.device.kind,
          active: this.switchOn,
          box: 40,
          mode: this.switchOn ? 'solid' : 'light'
        })
        .onClick(() => {
          this.onOpen(this.device.id);
        })
        Blank()
        AppSwitch({
          checked: this.switchOn,
          label: `${this.device.name}电源`,
          onColor: this.cardInk(),
          knobColor: '#FFFFFF',
          onToggle: (next: boolean) => {
            if (next !== this.switchOn) {
              this.switchOn = next;
              this.onToggle(this.device.id);
            }
          }
        })
      }
      .width('100%')

      Column({ space: 2 }) {
        Text(this.device.name)
          .fontSize(AppTheme.fontBody)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(AppTheme.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.summary())
          .fontSize(AppTheme.fontCaption)
          .fontColor(this.switchOn ? this.cardInk() : AppTheme.inkMuted)
          .maxLines(1)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .onClick(() => {
        this.onOpen(this.device.id);
      })
    }
    .width('100%')
    .constraintSize({ minHeight: 118 })
    .padding(14)
    .backgroundColor(this.switchOn ? this.cardTint() : AppTheme.surface)
    .border({
      width: 0.8,
      color: this.switchOn ? this.cardInk() : AppTheme.line
    })
    .borderRadius(AppTheme.radiusCard)
    .shadow(AppTheme.cardShadow())
    .scale({ x: this.pressed ? 0.975 : 1, y: this.pressed ? 0.975 : 1 })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
  }
}
