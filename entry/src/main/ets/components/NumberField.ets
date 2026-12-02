import { AppTheme } from '../common/AppTheme';

/** 数值输入：支持直接输入，也提供低成本的递减和递增操作。 */
@Component
export struct NumberField {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  onValue: (v: string) => void = (v: string) => {
  };

  private numericValue(): number {
    const parsed: number = Number.parseFloat(this.value);
    return Number.isNaN(parsed) ? 0 : parsed;
  }

  private emitStep(delta: number): void {
    const next: number = this.numericValue() + delta;
    const text: string = Number.isInteger(next) ? `${next}` : `${Math.round(next * 10) / 10}`;
    this.onValue(text);
  }

  @Builder
  stepButton(label: string, delta: number) {
    Text(label)
      .width(44)
      .height(44)
      .textAlign(TextAlign.Center)
      .fontSize(AppTheme.fontBody)
      .fontWeight(AppTheme.weightTitle)
      .fontColor(AppTheme.primary)
      .backgroundColor(AppTheme.primarySoft)
      .borderRadius(AppTheme.radiusButton)
      .accessibilityText(label === '+' ? '增加' : '减少')
      .onClick(() => {
        this.emitStep(delta);
      })
  }

  build() {
    Row({ space: 7 }) {
      if (this.label.length > 0) {
        Text(this.label)
          .fontSize(AppTheme.fontCaption)
          .fontWeight(AppTheme.weightBody)
          .fontColor(AppTheme.inkMuted)
          .width(64)
      }
      this.stepButton('−', -1)
      TextInput({ text: this.value, placeholder: '0' })
        .type(InputType.Number)
        .fontSize(AppTheme.fontBody)
        .fontWeight(AppTheme.weightTitle)
        .height(44)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
        .backgroundColor(AppTheme.surfaceRaised)
        .border({ width: 0.8, color: AppTheme.gray200 })
        .borderRadius(AppTheme.radiusButton)
        .padding({ left: 8, right: 8 })
        .onChange((v: string) => {
          this.onValue(v);
        })
      this.stepButton('+', 1)
      if (this.unit.length > 0) {
        Text(this.unit)
          .fontSize(AppTheme.fontCaption)
          .fontColor(AppTheme.inkMuted)
          .width(28)
          .textAlign(TextAlign.End)
      }
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }
}
