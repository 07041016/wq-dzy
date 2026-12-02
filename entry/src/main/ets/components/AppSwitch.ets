import { AppTheme } from '../common/AppTheme';

/**
 * 受控开关：轨道和滑块只由 checked 属性决定，避免列表刷新时原生控件状态丢失。
 */
@Component
export struct AppSwitch {
  @Prop checked: boolean = false;
  @Prop label: string = '';
  @Prop compact: boolean = false;
  @Prop onColor: ResourceColor = AppTheme.primary;
  @Prop offColor: ResourceColor = AppTheme.gray200;
  @Prop knobColor: ResourceColor = '#FFFFFF';
  @State pressed: boolean = false;
  onToggle: (next: boolean) => void = () => {
  };

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Stack({ alignContent: this.checked ? Alignment.End : Alignment.Start }) {
        Circle()
          .width(this.compact ? 18 : 20)
          .height(this.compact ? 18 : 20)
          .foregroundColor(this.checked ? this.knobColor : Color.White)
          .shadow({
            radius: 3,
            color: '#26000000',
            offsetX: 0,
            offsetY: 1
          })
      }
      .width(this.compact ? 40 : 44)
      .height(this.compact ? 24 : 26)
      .padding(2)
      .backgroundColor(this.checked ? this.onColor : this.offColor)
      .borderRadius(999)
      .animation({ duration: AppTheme.durationFast, curve: AppTheme.motionCurve })
    }
    .width(this.compact ? 44 : 52)
    .height(44)
    .scale({ x: this.pressed ? 0.94 : 1, y: this.pressed ? 0.94 : 1 })
    .accessibilityText(this.label)
    .animation({ duration: AppTheme.durationFast, curve: AppTheme.motionCurve })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      this.onToggle(!this.checked);
    })
  }
}
