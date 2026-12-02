import { ChipItem } from '../model/Types';
import { AppTheme } from '../common/AppTheme';
import { curves } from '@kit.ArkUI';

/** 分段选择器：统一处理筛选、分类和规则字段选择。 */
@Component
export struct ChipRow {
  @Prop label: string = '';
  @Prop items: ChipItem[] = [];
  @Prop current: string = '';
  @State pressedValue: string = '';
  onPick: (value: string) => void = (value: string) => {
  };

  build() {
    Column({ space: 7 }) {
      if (this.label.length > 0) {
        Text(this.label)
          .fontSize(AppTheme.fontCaption)
          .fontWeight(AppTheme.weightBody)
          .fontColor(AppTheme.inkMuted)
          .width('100%')
      }
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.items, (item: ChipItem) => {
          Text(item.label)
            .fontSize(AppTheme.fontCaption)
            .fontWeight(this.current === item.value ? AppTheme.weightTitle : AppTheme.weightBody)
            .fontColor(this.current === item.value ? AppTheme.onPrimary : AppTheme.inkSecondary)
            .constraintSize({ minHeight: 44 })
            .padding({ left: 15, right: 15 })
            .textAlign(TextAlign.Center)
            .margin({ right: 8, bottom: 8 })
            .backgroundColor(this.current === item.value ? AppTheme.primary : AppTheme.surface)
            .border({
              width: 0.8,
              color: this.current === item.value ? AppTheme.primary : AppTheme.gray200
            })
            .borderRadius(AppTheme.radiusButton)
            .shadow(this.current === item.value ? AppTheme.cardShadow() : {
              radius: 0,
              color: '#00000000',
              offsetX: 0,
              offsetY: 0
            })
            .scale({
              x: this.pressedValue === item.value ? 0.95 : 1,
              y: this.pressedValue === item.value ? 0.95 : 1
            })
            .animation({ duration: AppTheme.duration, curve: curves.springMotion(0.3, 0.76) })
            .onTouch((event: TouchEvent) => {
              if (event.type === TouchType.Down) {
                this.pressedValue = item.value;
              } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.pressedValue = '';
              }
            })
            .onClick(() => {
              this.onPick(item.value);
            })
            .accessibilityText(item.label)
        }, (item: ChipItem) => `${item.value}:${item.label}`)
      }
      .width('100%')
    }
    .width('100%')
  }
}
