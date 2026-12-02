/**
 * 轻量线性图标。全部由 Path 绘制，避免额外图片资源和不同设备上的 emoji 差异。
 */
@Component
export struct AppIcon {
  @Prop name: string = 'home';
  @Prop color: ResourceColor = '#E5000000';
  @Prop iconSize: number = 24;
  @Prop weight: number = 1.8;
  @Prop effectSeed: number = 0;

  private commands(): string {
    if (this.name === 'home') {
      return 'M3.5 10.2 L12 3.5 L20.5 10.2 M5.5 9.4 V20 H18.5 V9.4 M9.4 20 V14 H14.6 V20';
    }
    if (this.name === 'smart') {
      return 'M12 3.3 L14.3 9.7 L20.7 12 L14.3 14.3 L12 20.7 L9.7 14.3 L3.3 12 L9.7 9.7 Z';
    }
    if (this.name === 'scene') {
      return 'M12 3.5 L14.4 9.6 L20.5 12 L14.4 14.4 L12 20.5 L9.6 14.4 L3.5 12 L9.6 9.6 Z';
    }
    if (this.name === 'log') {
      return 'M6 4.5 H18 V19.5 H6 Z M8.8 8.2 H15.2 M8.8 12 H15.2 M8.8 15.8 H13.2';
    }
    if (this.name === 'search') {
      return 'M10.8 4.2 A6.6 6.6 0 1 0 10.8 17.4 A6.6 6.6 0 1 0 10.8 4.2 M15.7 15.7 L20.2 20.2';
    }
    if (this.name === 'plus') {
      return 'M12 5 V19 M5 12 H19';
    }
    if (this.name === 'back') {
      return 'M15.2 5.5 L8.8 12 L15.2 18.5';
    }
    if (this.name === 'chevron') {
      return 'M9.2 5.5 L15.7 12 L9.2 18.5';
    }
    if (this.name === 'sun') {
      return 'M12 7.4 A4.6 4.6 0 1 0 12 16.6 A4.6 4.6 0 1 0 12 7.4 '
        + 'M12 2 V4.4 M12 19.6 V22 M2 12 H4.4 M19.6 12 H22 '
        + 'M4.9 4.9 L6.6 6.6 M17.4 17.4 L19.1 19.1 M19.1 4.9 L17.4 6.6 M6.6 17.4 L4.9 19.1';
    }
    if (this.name === 'moon') {
      return 'M19.3 15.3 A8.2 8.2 0 0 1 8.7 4.7 A8.3 8.3 0 1 0 19.3 15.3 Z';
    }
    if (this.name === 'away') {
      return 'M5 10 L12 4 L19 10 V20 H5 Z M10 20 V14 H14 V20 M15.2 8.3 H20 M17.6 5.9 L20 8.3 L17.6 10.7';
    }
    if (this.name === 'spark') {
      return 'M12 3.5 L13.5 9.2 L19.5 12 L13.5 14.8 L12 20.5 L10.5 14.8 L4.5 12 L10.5 9.2 Z';
    }
    if (this.name === 'clock') {
      return 'M12 3.5 A8.5 8.5 0 1 0 12 20.5 A8.5 8.5 0 1 0 12 3.5 M12 7.2 V12.3 L15.7 14.5';
    }
    if (this.name === 'check') {
      return 'M5 12.2 L9.7 17 L19 7.5';
    }
    if (this.name === 'power') {
      return 'M12 3.5 V10.5 M7.1 6.3 A7.3 7.3 0 1 0 16.9 6.3';
    }
    if (this.name === 'chart') {
      return 'M5 19 V13 M10 19 V8 M15 19 V11 M20 19 V4';
    }
    if (this.name === 'sliders') {
      return 'M4 6 H11 M15 6 H20 M4 12 H7 M11 12 H20 M4 18 H14 M18 18 H20 '
        + 'M13 4 V8 M9 10 V14 M16 16 V20';
    }
    if (this.name === 'drop') {
      return 'M12 3.5 C9.2 7.4 6.2 11 6.2 14.3 A5.8 5.8 0 0 0 17.8 14.3 C17.8 11 14.8 7.4 12 3.5 Z';
    }
    if (this.name === 'gauge') {
      return 'M4.2 17 A8.8 8.8 0 1 1 19.8 17 M12 12 L16.2 8.2';
    }
    if (this.name === 'wind') {
      return 'M3.5 8.5 H15.2 A2.7 2.7 0 1 0 12.5 5.8 '
        + 'M3.5 12 H18.5 A2.5 2.5 0 1 1 16 14.5 '
        + 'M3.5 15.5 H10.5 A2.2 2.2 0 1 1 8.3 17.7';
    }
    return 'M5 5 H19 V19 H5 Z';
  }

  private isFilled(): boolean {
    return this.name === 'smart' || this.name === 'scene' || this.name === 'spark';
  }

  private symbol(): Resource {
    if (this.name === 'home') {
      return $r('sys.symbol.house');
    }
    if (this.name === 'smart') {
      return $r('sys.symbol.lightbulb');
    }
    if (this.name === 'scene') {
      return $r('sys.symbol.star_fill');
    }
    if (this.name === 'log') {
      return $r('sys.symbol.doc_text');
    }
    if (this.name === 'search') {
      return $r('sys.symbol.magnifyingglass');
    }
    if (this.name === 'plus') {
      return $r('sys.symbol.plus');
    }
    if (this.name === 'back') {
      return $r('sys.symbol.chevron_left');
    }
    if (this.name === 'chevron') {
      return $r('sys.symbol.chevron_right');
    }
    if (this.name === 'sun') {
      return $r('sys.symbol.sun_max');
    }
    if (this.name === 'moon') {
      return $r('sys.symbol.moon');
    }
    if (this.name === 'away') {
      return $r('sys.symbol.house');
    }
    if (this.name === 'spark') {
      return $r('sys.symbol.star_fill');
    }
    if (this.name === 'clock') {
      return $r('sys.symbol.clock');
    }
    if (this.name === 'check') {
      return $r('sys.symbol.checkmark');
    }
    if (this.name === 'power') {
      return $r('sys.symbol.power');
    }
    if (this.name === 'chart' || this.name === 'sliders') {
      return $r('sys.symbol.list_bullet');
    }
    if (this.name === 'drop') {
      return $r('sys.symbol.drop');
    }
    if (this.name === 'gauge') {
      return $r('sys.symbol.thermometer');
    }
    if (this.name === 'wind') {
      return $r('sys.symbol.wind');
    }
    if (this.name === 'fan') {
      return $r('sys.symbol.fan_fill_1');
    }
    if (this.name === 'curtain') {
      return $r('sys.symbol.curtain_open');
    }
    if (this.name === 'more') {
      return $r('sys.symbol.more');
    }
    if (this.name === 'trash') {
      return $r('sys.symbol.trash');
    }
    return $r('sys.symbol.house');
  }

  build() {
    SymbolGlyph(this.symbol())
      .fontSize(this.iconSize)
      .maxFontScale(1)
      .fontColor([this.color])
      .fontWeight(this.weight >= 2 ? FontWeight.Bold : FontWeight.Medium)
      .symbolEffect(new ScaleSymbolEffect(EffectScope.WHOLE, EffectDirection.UP), this.effectSeed)
      .width(this.iconSize)
      .height(this.iconSize)
  }
}
