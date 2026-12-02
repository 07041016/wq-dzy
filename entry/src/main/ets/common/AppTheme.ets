/**
 * 全局视觉令牌：颜色、圆角、阴影、字体和动效统一从这里取值。
 * 页面只使用语义令牌，不直接维护一套独立色板。
 */
export class AppTheme {
  // 六档中性灰阶，覆盖画布、卡片、边界和辅助信息。
  static readonly gray50: ResourceColor = $r('app.color.gray50');
  static readonly gray100: ResourceColor = $r('app.color.gray100');
  static readonly gray200: ResourceColor = $r('app.color.gray200');
  static readonly gray300: ResourceColor = $r('app.color.gray300');
  static readonly gray500: ResourceColor = $r('app.color.gray500');
  static readonly gray700: ResourceColor = $r('app.color.gray700');

  // 低饱和青蓝色品牌层。
  static readonly primary: ResourceColor = $r('app.color.primary');
  static readonly primaryDeep: ResourceColor = $r('app.color.primary_deep');
  static readonly primarySoft: ResourceColor = $r('app.color.primary_soft');
  static readonly primaryContainer: ResourceColor = $r('app.color.primary_container');
  static readonly accent: ResourceColor = $r('app.color.accent');
  static readonly accentSoft: ResourceColor = $r('app.color.accent_soft');
  static readonly onPrimary: ResourceColor = $r('app.color.on_primary');

  // 状态语义与业务含义保持一一对应。
  static readonly success: ResourceColor = $r('app.color.success');
  static readonly successSoft: ResourceColor = $r('app.color.success_soft');
  static readonly warning: ResourceColor = $r('app.color.warning');
  static readonly warningSoft: ResourceColor = $r('app.color.warning_soft');
  static readonly conflict: ResourceColor = $r('app.color.conflict');
  static readonly conflictSoft: ResourceColor = $r('app.color.conflict_soft');
  static readonly danger: ResourceColor = $r('app.color.danger');
  static readonly dangerSoft: ResourceColor = $r('app.color.danger_soft');

  // 画布、表面、分割线与四级文本。
  static readonly bg: ResourceColor = $r('app.color.bg');
  static readonly bgElevated: ResourceColor = $r('app.color.bg_elevated');
  static readonly surface: ResourceColor = $r('app.color.surface');
  static readonly surfaceRaised: ResourceColor = $r('app.color.surface_raised');
  static readonly surfaceSoft: ResourceColor = $r('app.color.surface_soft');
  static readonly surfaceMuted: ResourceColor = $r('app.color.surface_muted');
  static readonly line: ResourceColor = $r('app.color.line');
  static readonly ink: ResourceColor = $r('app.color.ink');
  static readonly inkSecondary: ResourceColor = $r('app.color.ink_secondary');
  static readonly inkMuted: ResourceColor = $r('app.color.ink_muted');
  static readonly inkFaint: ResourceColor = $r('app.color.ink_faint');
  static readonly glassTint: ResourceColor = $r('app.color.glass_tint');
  static readonly glassBlur: ResourceColor = $r('app.color.glass_blur');
  static readonly glassBorder: ResourceColor = $r('app.color.glass_border');
  static readonly heroStart: ResourceColor = $r('app.color.hero_start');
  static readonly heroEnd: ResourceColor = $r('app.color.hero_end');
  static readonly onHero: ResourceColor = $r('app.color.on_hero');
  static readonly onHeroMuted: ResourceColor = $r('app.color.on_hero_muted');
  static readonly lightTint: ResourceColor = $r('app.color.light_tint');
  static readonly lightInk: ResourceColor = $r('app.color.light_ink');
  static readonly acTint: ResourceColor = $r('app.color.ac_tint');
  static readonly acInk: ResourceColor = $r('app.color.ac_ink');
  static readonly fanTint: ResourceColor = $r('app.color.fan_tint');
  static readonly fanInk: ResourceColor = $r('app.color.fan_ink');
  static readonly curtainTint: ResourceColor = $r('app.color.curtain_tint');
  static readonly curtainInk: ResourceColor = $r('app.color.curtain_ink');
  static readonly sceneSunTint: ResourceColor = $r('app.color.scene_sun_tint');
  static readonly sceneMoonTint: ResourceColor = $r('app.color.scene_moon_tint');
  static readonly sceneAwayTint: ResourceColor = $r('app.color.scene_away_tint');

  // 兼容现有页面的品牌别名。
  static readonly blue: ResourceColor = AppTheme.primary;
  static readonly blueSoft: ResourceColor = AppTheme.primarySoft;
  static readonly violet: ResourceColor = AppTheme.primary;
  static readonly violetSoft: ResourceColor = AppTheme.primarySoft;

  // 圆角与间距。
  static readonly radiusCard: number = 18;
  static readonly radiusButton: number = 12;
  static readonly radiusSheet: number = 24;
  static readonly radiusM: number = AppTheme.radiusCard;
  static readonly radiusL: number = 20;
  static readonly radiusXL: number = 24;
  static readonly pagePadding: number = 16;
  static readonly sectionGap: number = 18;

  // 字体层级。
  static readonly fontTitle: number = 24;
  static readonly fontBody: number = 16;
  static readonly fontCaption: number = 13;
  static readonly weightTitle: number = 600;
  static readonly weightBody: number = 400;
  static readonly weightCaption: number = 400;

  // 阴影统一为轻微悬浮，避免层叠过重。
  static readonly shadowColor: ResourceColor = $r('app.color.shadow');
  static readonly shadowRadius: number = 8;
  static readonly shadowOffsetX: number = 0;
  static readonly shadowOffsetY: number = 1;
  static readonly shadowStrongColor: ResourceColor = $r('app.color.shadow_strong');
  static readonly shadowStrongRadius: number = 14;
  static readonly shadowStrongOffsetY: number = 4;

  // 动画统一节奏。
  static readonly durationFast: number = 160;
  static readonly duration: number = 200;
  static readonly durationSlow: number = 260;
  static readonly motionCurve: Curve = Curve.EaseInOut;

  static cardShadow(): ShadowOptions {
    return {
      radius: AppTheme.shadowRadius,
      color: AppTheme.shadowColor,
      offsetX: AppTheme.shadowOffsetX,
      offsetY: AppTheme.shadowOffsetY
    };
  }

  static strongShadow(): ShadowOptions {
    return {
      radius: AppTheme.shadowStrongRadius,
      color: AppTheme.shadowStrongColor,
      offsetX: 0,
      offsetY: AppTheme.shadowStrongOffsetY
    };
  }
}
