/**
 * 栖舍视觉基线：HarmonyOS 宇宙蓝品牌色、雪域灰背景与语义化文本层级。
 * 所有页面统一从这里取色，避免各页面再维护一套高亮色。
 */
export class AppTheme {
  // HarmonyOS light tokens: background secondary and component primary.
  static readonly bg: string = '#F1F3F5';
  static readonly surface: string = '#FFFFFF';
  static readonly surfaceSoft: string = '#19000000';
  static readonly surfaceMuted: string = '#0C000000';
  static readonly line: string = '#33000000';

  // Font tokens use the same four-step hierarchy as HarmonyOS.
  static readonly ink: string = '#E5000000';
  static readonly inkSecondary: string = '#99000000';
  static readonly inkMuted: string = '#66000000';
  static readonly inkFaint: string = '#33000000';

  // Official light brand and emphasis containers.
  static readonly primary: string = '#0A59F7';
  static readonly primaryDeep: string = '#074DCC';
  static readonly primarySoft: string = '#190A59F7';
  static readonly primaryContainer: string = '#330A59F7';
  static readonly onPrimary: string = '#FFFFFF';

  // Semantic status colors remain distinct from the brand color.
  static readonly success: string = '#64BB5C';
  static readonly successSoft: string = '#1F64BB5C';
  static readonly warning: string = '#ED6F21';
  static readonly warningSoft: string = '#1FED6F21';
  static readonly danger: string = '#E84026';
  static readonly dangerSoft: string = '#1FE84026';

  // Legacy aliases keep existing page code on the same brand ramp.
  static readonly blue: string = '#0A59F7';
  static readonly blueSoft: string = '#190A59F7';
  static readonly violet: string = '#0A59F7';
  static readonly violetSoft: string = '#190A59F7';
  static readonly radiusXL: number = 28;
  static readonly radiusL: number = 22;
  static readonly radiusM: number = 16;
  static readonly pagePadding: number = 16;
}

