import { Fmt } from '../model/Readers';
import { AppTheme } from '../common/AppTheme';
import { curves } from '@kit.ArkUI';

/**
 * 一路环境量：标签、实时数值和跟手滑块。
 * 拖动时显示数值气泡，松手后气泡弹性收起。
 */
@Component
export struct EnvSliderRow {
  @Prop label: string = '';
  @Prop unit: string = '';
  @Prop value: number = 0;
  @Prop minValue: number = 0;
  @Prop maxValue: number = 100;
  @Prop stepValue: number = 1;
  @Prop digits: number = 0;
  @State dragging: boolean = false;
  @State dragValue: number = -1;
  onValue: (v: number) => void = (v: number) => {
  };

  private shownValue(): number {
    return this.dragging && this.dragValue >= 0 ? this.dragValue : this.value;
  }

  private bubblePercent(): string {
    const span: number = this.maxValue - this.minValue;
    if (span <= 0) {
      return '50%';
    }
    const percent: number = (this.shownValue() - this.minValue) / span * 100;
    return `${Math.max(6, Math.min(94, percent))}%`;
  }

  build() {
    Column({ space: 7 }) {
      Row() {
        Text(this.label)
          .fontSize(AppTheme.fontCaption)
          .fontWeight(AppTheme.weightBody)
          .fontColor(AppTheme.inkSecondary)
        Blank()
        Text(`${Fmt.num(this.shownValue(), this.digits)} ${this.unit}`)
          .fontSize(AppTheme.fontBody)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(this.dragging ? AppTheme.primary : AppTheme.ink)
          .padding({ left: 9, right: 9, top: 4, bottom: 4 })
          .backgroundColor(this.dragging ? AppTheme.primarySoft : Color.Transparent)
          .borderRadius(AppTheme.radiusButton)
          .animation({ duration: AppTheme.duration, curve: AppTheme.motionCurve })
      }
      .width('100%')

      Stack({ alignContent: Alignment.TopStart }) {
        Slider({
          value: this.shownValue(),
          min: this.minValue,
          max: this.maxValue,
          step: this.stepValue,
          style: SliderStyle.OutSet
        })
          .width('100%')
          .height(44)
          .selectedColor(AppTheme.primary)
          .trackColor(AppTheme.gray200)
          .blockColor(Color.White)
          .trackThickness(5)
          .onChange((changed: number, mode: SliderChangeMode) => {
            this.dragValue = changed;
            this.dragging = mode !== SliderChangeMode.End;
            this.onValue(changed);
          })

        if (this.dragging) {
          Text(`${Fmt.num(this.shownValue(), this.digits)}${this.unit}`)
            .fontSize(AppTheme.fontCaption)
            .fontWeight(AppTheme.weightTitle)
            .fontColor(Color.White)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(AppTheme.primaryDeep)
            .borderRadius(AppTheme.radiusButton)
            .position({ x: this.bubblePercent(), y: 0 })
            .translate({ x: -24 })
            .scale({ x: 1, y: 1 })
            .opacity(1)
            .shadow(AppTheme.strongShadow())
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.scale({ x: 0.82, y: 0.82 }))
                .animation({ duration: AppTheme.duration, curve: curves.springMotion(0.32, 0.76) })
            )
        }
      }
      .width('100%')
      .height(46)
      .clip(false)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 10 })
    .backgroundColor(AppTheme.surfaceRaised)
    .border({ width: 0.8, color: AppTheme.gray100 })
    .borderRadius(AppTheme.radiusCard)
  }
}
