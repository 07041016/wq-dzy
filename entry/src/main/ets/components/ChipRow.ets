import { ChipItem } from '../model/Types';
import { AppTheme } from '../common/AppTheme';

/** 分段选择器：一行小标签，点谁选谁。规则编辑器里的条件、算子、设备、属性都用它。 */
@Component
export struct ChipRow {
  @Prop label: string = '';
  @Prop items: ChipItem[] = [];
  @Prop current: string = '';
  onPick: (value: string) => void = (value: string) => {
  };

  build() {
    Column({ space: 4 }) {
      Text(this.label)
        .fontSize(11)
        .fontColor(AppTheme.inkMuted)
        .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.items, (item: ChipItem) => {
          Text(item.label)
            .fontSize(12)
            .fontWeight(this.current === item.value ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.current === item.value ? AppTheme.primary : AppTheme.inkSecondary)
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .margin({ right: 6, bottom: 6 })
            .backgroundColor(this.current === item.value ? AppTheme.primarySoft : AppTheme.surfaceSoft)
            .borderRadius(11)
            .animation({ duration: 180, curve: Curve.EaseOut })
            .onClick(() => {
              this.onPick(item.value);
            })
        }, (item: ChipItem) => item.value)
      }
      .width('100%')
    }
    .width('100%')
  }
}

