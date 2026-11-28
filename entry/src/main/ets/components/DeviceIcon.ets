/**
 * 设备图标：浅色底 + 同色系深色图形，贴近主流智能家居 App 的图标处理。
 * 全部用基础图形拼出来，不依赖图片或字体；关闭时整体转灰。
 */
@Component
export struct DeviceIcon {
  @Prop kind: string = 'light';
  @Prop active: boolean = true;
  @Prop box: number = 44;
  /** light：浅底彩图（白卡上用）；solid：半透明白底白图（橙色磁贴上用） */
  @Prop mode: string = 'light';

  private bgColor(): string {
    if (this.mode === 'solid') {
      return '#2BFFFFFF';
    }
    if (!this.active) {
      return '#F2F1EE';
    }
    if (this.kind === 'light') {
      return '#FFF3E0';
    }
    if (this.kind === 'ac') {
      return '#E8F2FF';
    }
    if (this.kind === 'fan') {
      return '#E4F7F5';
    }
    return '#F1EDFF';
  }

  private fgColor(): string {
    if (this.mode === 'solid') {
      return '#FFFFFF';
    }
    if (!this.active) {
      return '#C0C4CC';
    }
    if (this.kind === 'light') {
      return '#FF8A00';
    }
    if (this.kind === 'ac') {
      return '#3482FF';
    }
    if (this.kind === 'fan') {
      return '#12A8A0';
    }
    return '#7B61FF';
  }

  private commands(): string {
    if (this.kind === 'light') {
      return 'M12 3.2 C8.4 3.2 5.8 5.8 5.8 9.3 C5.8 11.5 7.2 13 8.5 14.4 '
        + 'C9.2 15.1 9.5 15.8 9.5 16.5 H14.5 C14.5 15.8 14.8 15.1 15.5 14.4 '
        + 'C16.8 13 18.2 11.5 18.2 9.3 C18.2 5.8 15.6 3.2 12 3.2 Z '
        + 'M9.4 19.1 H14.6 M10.5 21 H13.5';
    }
    if (this.kind === 'ac') {
      return 'M3.8 5.5 H20.2 V15.2 H3.8 Z M6.9 8.9 H17.1 M6.9 11.8 H17.1 '
        + 'M7.6 17.1 L5.7 20.3 M12 17.1 V20.3 M16.4 17.1 L18.3 20.3';
    }
    if (this.kind === 'fan') {
      return 'M12 12 C9.1 10.1 6.5 8.7 6.5 6.2 C6.5 4.2 8.2 3 10 3.5 '
        + 'C12.1 4.1 12.7 7.3 12 12 Z '
        + 'M12 12 C14.3 9.5 16.3 7.2 18.2 8.2 C20 9.2 20 11.2 18.8 12.5 '
        + 'C17.5 13.8 14.8 13.2 12 12 Z '
        + 'M12 12 C9 13.1 7.2 15.2 8.5 17 C9.7 18.8 11.7 18.4 12.7 17 '
        + 'C13.7 15.6 13.3 13.8 12 12 Z M10.1 12 A1.9 1.9 0 1 0 13.9 12 A1.9 1.9 0 1 0 10.1 12';
    }
    return 'M3.8 3.8 H20.2 M5.8 3.8 V20.2 M18.2 3.8 V20.2 '
      + 'M8.2 6.4 C10.2 8.1 9.5 10 8.2 11.2 V17.5 '
      + 'M15.8 6.4 C13.8 8.1 14.5 10 15.8 11.2 V17.5';
  }

  private symbol(): Resource {
    if (this.kind === 'light') {
      return $r('sys.symbol.lightbulb_max_fill');
    }
    if (this.kind === 'fan') {
      return $r('sys.symbol.fan_fill_1');
    }
    if (this.kind === 'curtain') {
      return $r('sys.symbol.curtain_open');
    }
    return $r('sys.symbol.wind');
  }

  build() {
    Stack() {
      SymbolGlyph(this.symbol())
        .fontSize(this.box * 0.55)
        .fontColor([this.fgColor()])
        .fontWeight(FontWeight.Medium)
        .symbolEffect(new ScaleSymbolEffect(EffectScope.WHOLE, EffectDirection.UP), this.active ? 1 : 0)
    }
    .width(this.box)
    .height(this.box)
    .backgroundColor(this.bgColor())
    .borderRadius(this.box * 0.3)
  }
}
