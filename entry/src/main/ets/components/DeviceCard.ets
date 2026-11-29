import { Device } from '../model/Types';
import { Fmt } from '../model/Readers';
import { DeviceIcon } from './DeviceIcon';
import { AppTheme } from '../common/AppTheme';

/**
 * 设备小卡：三列网格里的一格。
 * 只展示“图标 + 名称 + 状态”，不放开关——点卡片进详情控制，和主流智能家居 App 一致。
 */
@Component
export struct DeviceCard {
  @Prop device: Device;
  onOpen: (id: string) => void = (id: string) => {
  };

  private hasProp(key: string): boolean {
    return Object.keys(this.device.props).indexOf(key) >= 0;
  }

  private summary(): string {
    if (!this.device.power) {
      return '已关闭';
    }
    if (this.hasProp('brightness')) {
      return `${Fmt.num(this.device.props['brightness'], 0)}%`;
    }
    if (this.hasProp('temperature')) {
      return `${Fmt.num(this.device.props['temperature'], 0)}℃`;
    }
    if (this.hasProp('speed')) {
      return `${Fmt.num(this.device.props['speed'], 0)} 档`;
    }
    if (this.hasProp('position')) {
      return `${Fmt.num(this.device.props['position'], 0)}%`;
    }
    return '已开启';
  }

  build() {
    Column({ space: 6 }) {
      DeviceIcon({ kind: this.device.kind, active: this.device.power, box: 40 })
      Text(this.device.name)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.device.power ? AppTheme.ink : AppTheme.inkMuted)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(this.summary())
        .fontSize(10)
        .fontColor(this.device.power ? AppTheme.primary : AppTheme.inkMuted)
        .maxLines(1)
        .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(12)
    .backgroundColor(AppTheme.surface)
    .borderRadius(12)
    .onClick(() => {
      this.onOpen(this.device.id);
    })
  }
}
