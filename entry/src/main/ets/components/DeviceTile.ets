import { Device } from '../model/Types';
import { Fmt } from '../model/Readers';
import { DeviceIcon } from './DeviceIcon';
import { AppTheme } from '../common/AppTheme';
import { curves } from '@kit.ArkUI';

/**
 * 设备磁贴：两列网格里的一格，参照系统控制中心的快捷开关。
 * 开启时整块填充主色、图标与文字转白；关闭时白底灰字。
 * 点磁贴 = 开关；点右上角箭头或长按 = 进设备面板。
 */
@Component
export struct DeviceTile {
  @Prop device: Device;
  @State pressed: boolean = false;
  onToggle: (id: string) => void = (id: string) => {
  };
  onOpen: (id: string) => void = (id: string) => {
  };

  /** 开启态使用统一的品牌色，设备类型由图标区分。 */
  private solidColor(): string {
    return AppTheme.primary;
  }

  private deepColor(): string {
    return AppTheme.primaryDeep;
  }

  private hasProp(key: string): boolean {
    return Object.keys(this.device.props).indexOf(key) >= 0;
  }

  private modeTail(): string {
    const name: string = this.modeName();
    return name.length > 0 ? ' · ' + name : '';
  }

  private modeName(): string {
    const keys: string[] = Object.keys(this.device.props);
    const index: number = keys.indexOf('mode') >= 0 ? this.device.props['mode'] : 0;
    if (this.device.kind === 'light') {
      return ['暖光', '自然', '白光'][index];
    }
    if (this.device.kind === 'ac') {
      return ['制冷', '制热', '送风'][index];
    }
    if (this.device.kind === 'fan') {
      return ['直吹', '摇头'][index];
    }
    return '';
  }

  private summary(): string {
    if (!this.device.power) {
      return '已关闭';
    }
    if (this.hasProp('brightness')) {
      return `${Fmt.num(this.device.props['brightness'], 0)}%` + this.modeTail();
    }
    if (this.hasProp('temperature')) {
      return `${Fmt.num(this.device.props['temperature'], 0)}℃` + this.modeTail();
    }
    if (this.hasProp('speed')) {
      return `${Fmt.num(this.device.props['speed'], 0)} 档` + this.modeTail();
    }
    if (this.hasProp('position')) {
      return `${Fmt.num(this.device.props['position'], 0)}%`;
    }
    return '已开启';
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Row()
        .width(118)
        .height(118)
        .borderRadius(59)
        .backgroundColor(this.pressed
          ? (this.device.power ? '#22FFFFFF' : AppTheme.primarySoft)
          : '#00FFFFFF')
        .blur(20)
        .offset({ x: 70, y: 28 })
        .hitTestBehavior(HitTestMode.None)
        .animation({ duration: 180, curve: Curve.EaseOut })

      Circle({ width: 154, height: 154 })
        .foregroundColor('#14FFFFFF')
        .opacity(this.pressed ? 1 : 0.68)
        .offset({ x: 102, y: -56 })
        .hitTestBehavior(HitTestMode.None)
        .animation({ duration: 180, curve: Curve.EaseOut })
      Circle({ width: 76, height: 76 })
        .foregroundColor('#0CFFFFFF')
        .opacity(this.pressed ? 1 : 0.6)
        .offset({ x: -32, y: 104 })
        .hitTestBehavior(HitTestMode.None)
        .animation({ duration: 180, curve: Curve.EaseOut })

      Column() {
        Row() {
          DeviceIcon({
            kind: this.device.kind,
            active: this.device.power,
            box: 44,
            mode: this.device.power ? 'solid' : 'light'
          })
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.device.power })
            .selectedColor(this.device.power ? '#FFFFFF' : AppTheme.surfaceSoft)
            .switchPointColor(this.device.power ? this.solidColor() : AppTheme.inkFaint)
            .width(42)
            .height(24)
            .onChange(() => {
              this.onToggle(this.device.id);
            })
        }
        .width('100%')

        Blank()

        Row() {
          Column({ space: 2 }) {
            Text(this.device.name)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.device.power ? Color.White : AppTheme.ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.summary())
              .fontSize(11)
              .fontColor(this.device.power ? '#EFFFFFFF' : AppTheme.inkMuted)
              .maxLines(1)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.device.power ? '运行中' : '已关闭')
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.device.power ? Color.White : AppTheme.inkMuted)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(this.device.power ? '#26FFFFFF' : AppTheme.surfaceSoft)
            .borderRadius(10)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height(142)
    .padding(14)
    .backgroundColor(this.device.power ? this.solidColor() : AppTheme.surface)
    .linearGradient({
      angle: 145,
      colors: this.device.power
        ? [[this.solidColor(), 0.0], [this.deepColor(), 1.0]]
        : [[AppTheme.surface, 0.0], [AppTheme.surface, 1.0]]
    })
    .border({
      width: 0.8,
      color: this.device.power ? '#38FFFFFF' : AppTheme.surface
    })
    .borderRadius(AppTheme.radiusL)
    .clip(true)
    .shadow({
      radius: this.pressed ? 24 : (this.device.power ? 18 : 10),
      color: this.pressed
        ? (this.device.power ? this.solidColor() + '55' : AppTheme.primarySoft)
        : (this.device.power ? '#280A59F7' : '#0B000000'),
      offsetX: 0,
      offsetY: 8
    })
    .scale({ x: this.pressed ? 0.97 : 1, y: this.pressed ? 0.97 : 1 })
    .animation({ curve: curves.springMotion(0.28, 0.72) })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      this.onOpen(this.device.id);
    })
  }
}
