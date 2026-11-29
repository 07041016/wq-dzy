import { AutomationRule, Device, EnvSnapshot } from '../model/Types';
import { Defaults } from '../model/Defaults';
import { ConditionTextBuilder } from '../engine/ConditionTextBuilder';
import { RuleRepository } from '../store/RuleRepository';
import { TickRunner } from '../viewmodel/TickRunner';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';

/**
 * 自动化页：运行总览、状态筛选和一句话规则卡。
 * 编辑、启停、冲突提示都沿用原有规则引擎。
 */
@Component
export struct RuleListPage {
  @StorageLink('ruleList') rules: AutomationRule[] = Defaults.rules();
  @StorageProp('deviceList') devices: Device[] = Defaults.devices();
  @StorageProp('envSnapshot') env: EnvSnapshot = Defaults.env();
  @StorageProp('conflictTip') conflictTip: string = '';
  @State filterMode: number = 0;
  @State entered: boolean = false;

  aboutToAppear(): void {
    setTimeout(() => {
      this.entered = true;
    }, 30);
  }

  private sorted(): AutomationRule[] {
    const list: AutomationRule[] = this.rules.slice();
    list.sort((a: AutomationRule, b: AutomationRule) => {
      if (a.priority !== b.priority) {
        return b.priority - a.priority;
      }
      return a.createdSeq - b.createdSeq;
    });
    if (this.filterMode === 1) {
      return list.filter((r: AutomationRule) => r.enabled);
    }
    if (this.filterMode === 2) {
      return list.filter((r: AutomationRule) => !r.enabled);
    }
    return list;
  }

  private enabledCount(): number {
    return this.rules.filter((r: AutomationRule) => r.enabled).length;
  }

  private highestPriority(): number {
    let value: number = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].enabled && this.rules[i].priority > value) {
        value = this.rules[i].priority;
      }
    }
    return value;
  }

  private filterCount(value: number): number {
    if (value === 1) {
      return this.enabledCount();
    }
    if (value === 2) {
      return this.rules.length - this.enabledCount();
    }
    return this.rules.length;
  }

  private toggle(id: string): void {
    const list: AutomationRule[] = this.rules.slice();
    for (let i = 0; i < list.length; i++) {
      if (list[i].id !== id) {
        continue;
      }
      const old: AutomationRule = list[i];
      list[i] = {
        id: old.id, name: old.name, enabled: !old.enabled, priority: old.priority,
        cooldownMs: old.cooldownMs, createdSeq: old.createdSeq,
        conditionGroup: old.conditionGroup, actions: old.actions,
        activeFrom: old.activeFrom, activeTo: old.activeTo,
        updatedAt: Date.now()
      };
      break;
    }
    this.rules = list;
    RuleRepository.saveRules(list);
    TickRunner.tick();
  }

  private openEditor(id: string): void {
    Ui.pushRuleEditor(this.getUIContext(), id);
  }

  private ruleIcon(name: string): string {
    if (name.indexOf('夜') >= 0 || name.indexOf('眠') >= 0) {
      return 'moon';
    }
    if (name.indexOf('晨') >= 0 || name.indexOf('光') >= 0) {
      return 'sun';
    }
    if (name.indexOf('离') >= 0) {
      return 'away';
    }
    if (name.indexOf('风') >= 0 || name.indexOf('温') >= 0) {
      return 'wind';
    }
    return 'smart';
  }

  private ruleTint(index: number): string {
    const values: string[] = [
      AppTheme.primarySoft, AppTheme.blueSoft, AppTheme.successSoft,
      AppTheme.violetSoft, AppTheme.warningSoft, AppTheme.dangerSoft
    ];
    return values[index % values.length];
  }

  private ruleInk(index: number): string {
    const values: string[] = [
      AppTheme.primary, AppTheme.blue, AppTheme.success,
      AppTheme.violet, AppTheme.warning, AppTheme.danger
    ];
    return values[index % values.length];
  }

  @Builder
  filterChip(label: string, value: number) {
    Row({ space: 5 }) {
      Text(label)
        .fontSize(12)
        .fontWeight(this.filterMode === value ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.filterMode === value ? AppTheme.ink : AppTheme.inkMuted)
      Text(`${this.filterCount(value)}`)
        .fontSize(10)
        .fontColor(this.filterMode === value ? AppTheme.primary : AppTheme.inkMuted)
    }
    .padding({ left: 13, right: 13, top: 8, bottom: 8 })
    .backgroundColor(this.filterMode === value ? AppTheme.surface : Color.Transparent)
    .borderRadius(15)
    .shadow({
      radius: this.filterMode === value ? 8 : 0,
      color: '#0D000000',
      offsetX: 0,
      offsetY: 3
    })
    .onClick(() => {
      this.filterMode = value;
    })
  }

  @Builder
  ruleCard(rule: AutomationRule, index: number) {
    Column({ space: 13 }) {
      Row({ space: 11 }) {
        Stack() {
          Circle({ width: 44, height: 44 }).fill(this.ruleTint(index))
          AppIcon({
            name: this.ruleIcon(rule.name),
            iconSize: 22,
            color: this.ruleInk(index),
            weight: 1.9
          })
        }
        .width(44)
        .height(44)

        Column({ space: 4 }) {
          Row({ space: 7 }) {
            Text(rule.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(rule.enabled ? AppTheme.ink : AppTheme.inkMuted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(`P${rule.priority}`)
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(rule.enabled ? AppTheme.primary : AppTheme.inkMuted)
              .padding({ left: 7, right: 7, top: 2, bottom: 2 })
              .backgroundColor(rule.enabled ? AppTheme.primarySoft : AppTheme.surfaceSoft)
              .borderRadius(8)
          }
          .width('100%')
          Row({ space: 5 }) {
            Circle({ width: 5, height: 5 })
              .fill(rule.enabled ? AppTheme.success : '#C8C5BF')
            Text(rule.enabled ? '自动运行中' : '已暂停')
              .fontSize(10)
              .fontColor(rule.enabled ? AppTheme.success : AppTheme.inkMuted)
            if (rule.cooldownMs > 0) {
              Text(`· 冷却 ${Math.round(rule.cooldownMs / 1000)}s`)
                .fontSize(10)
                .fontColor(AppTheme.inkMuted)
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
          .selectedColor(AppTheme.primary)
          .switchPointColor(Color.White)
          .onChange(() => {
            this.toggle(rule.id);
          })
      }
      .width('100%')

      Column({ space: 9 }) {
        Row({ space: 9 }) {
          Text('如果')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.primary)
            .width(28)
          Text(ConditionTextBuilder.toLogText(rule.conditionGroup, this.env, this.devices))
            .fontSize(12)
            .fontColor(AppTheme.inkSecondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')

        Row({ space: 9 }) {
          Text('执行')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.inkMuted)
            .width(28)
          Text(ConditionTextBuilder.actionsText(rule.actions, this.devices))
            .fontSize(12)
            .fontColor(AppTheme.inkMuted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F8F7F4')
      .borderRadius(14)
    }
    .width('100%')
    .padding(15)
    .backgroundColor(AppTheme.surface)
    .borderRadius(AppTheme.radiusL)
    .opacity(rule.enabled ? 1 : 0.72)
    .animation({ duration: 220, curve: Curve.EaseOut })
    .onClick(() => {
      this.openEditor(rule.id);
    })
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('自动化')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('让设备根据环境自己工作')
            .fontSize(12)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 5 }) {
          AppIcon({ name: 'plus', iconSize: 16, color: '#FFFFFF', weight: 2 })
          Text('新建')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
        }
        .padding({ left: 14, right: 16, top: 9, bottom: 9 })
        .backgroundColor(AppTheme.primary)
        .borderRadius(18)
        .shadow({ radius: 12, color: '#28FF6A1A', offsetX: 0, offsetY: 6 })
        .onClick(() => {
          this.openEditor('');
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Scroll() {
        Column({ space: 14 }) {
          Stack({ alignContent: Alignment.TopStart }) {
            Circle({ width: 180, height: 180 })
              .fill('#12FFFFFF')
              .offset({ x: 250, y: -94 })
              .hitTestBehavior(HitTestMode.None)

            Column({ space: 16 }) {
              Row() {
                Column({ space: 4 }) {
                  Row({ space: 6 }) {
                    Circle({ width: 6, height: 6 }).fill('#24A58F')
                    Text('自动化引擎在线')
                      .fontSize(11)
                      .fontColor('#BFFFFFFF')
                  }
                  Row() {
                    Text(`${this.enabledCount()}`)
                      .fontSize(46)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Color.White)
                    Text(` / ${this.rules.length} 条规则正在待命`)
                      .fontSize(12)
                      .fontColor('#CFFFFFFF')
                      .margin({ left: 8, bottom: 9 })
                  }
                  .alignItems(VerticalAlign.Bottom)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Stack() {
                  Circle({ width: 54, height: 54 }).fill('#1AFFFFFF')
                  AppIcon({ name: 'smart', iconSize: 27, color: '#FFFFFF' })
                }
              }
              .width('100%')

              Row() {
                Column({ space: 2 }) {
                  Text(`${this.highestPriority()}`)
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('最高优先级')
                    .fontSize(9)
                    .fontColor('#AFFFFFFF')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Column({ space: 2 }) {
                  Text(`${this.rules.length - this.enabledCount()}`)
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('已暂停')
                    .fontSize(9)
                    .fontColor('#AFFFFFFF')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Column({ space: 2 }) {
                  Text(this.conflictTip.length > 0 ? '注意' : '稳定')
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.conflictTip.length > 0 ? '#FFD08E' : '#8DE2D4')
                  Text('冲突状态')
                    .fontSize(9)
                    .fontColor('#AFFFFFFF')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 13 })
              .border({ width: { top: 1 }, color: '#1FFFFFFF' })
            }
            .width('100%')
          }
          .width('100%')
          .height(184)
          .padding(18)
          .linearGradient({
            angle: 140,
            colors: [['#2A2927', 0.0], ['#151515', 1.0]]
          })
          .borderRadius(AppTheme.radiusXL)
          .clip(true)
          .shadow({ radius: 22, color: '#22000000', offsetX: 0, offsetY: 10 })
          .opacity(this.entered ? 1 : 0)
          .translate({ y: this.entered ? 0 : 14 })
          .animation({ duration: 400, curve: Curve.EaseOut })

          Row() {
            RuleFilterChip({
              label: '全部',
              selected: this.filterMode === 0,
              count: this.rules.length,
              onPick: () => {
                this.filterMode = 0;
              }
            })
            RuleFilterChip({
              label: '启用',
              selected: this.filterMode === 1,
              count: this.enabledCount(),
              onPick: () => {
                this.filterMode = 1;
              }
            })
            RuleFilterChip({
              label: '暂停',
              selected: this.filterMode === 2,
              count: this.rules.length - this.enabledCount(),
              onPick: () => {
                this.filterMode = 2;
              }
            })
          }
          .width('100%')
          .padding(4)
          .backgroundColor(AppTheme.surfaceSoft)
          .borderRadius(18)

          if (this.conflictTip.length > 0 && this.filterMode === 0) {
            Row({ space: 10 }) {
              Stack() {
                Circle({ width: 34, height: 34 }).fill(AppTheme.warningSoft)
                Text('!')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.warning)
              }
              .width(34)
              .height(34)
              Text(this.conflictTip)
                .fontSize(11)
                .fontColor('#8A610F')
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#FFF8E9')
            .borderRadius(16)
          }

          if (this.sorted().length === 0) {
            Column({ space: 9 }) {
              Stack() {
                Circle({ width: 58, height: 58 }).fill(AppTheme.surfaceSoft)
                AppIcon({ name: 'smart', iconSize: 27, color: AppTheme.inkMuted })
              }
              Text('这个分组还没有规则')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppTheme.inkSecondary)
              Text('新建一条自动化，让宿舍自己照顾自己')
                .fontSize(11)
                .fontColor(AppTheme.inkMuted)
            }
            .width('100%')
            .padding({ top: 42, bottom: 42 })
          } else {
            ForEach(this.sorted(), (rule: AutomationRule, index: number) => {
              this.ruleCard(rule, index)
            }, (rule: AutomationRule) => `${rule.id}-${rule.enabled}-${rule.updatedAt}-${this.filterMode}`)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 104 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.bg)
  }
}

@Component
struct RuleFilterChip {
  @Prop label: string = '';
  @Prop selected: boolean = false;
  @Prop count: number = 0;
  onPick: () => void = () => {
  };

  build() {
    Row({ space: 5 }) {
      Text(this.label)
        .fontSize(12)
        .fontWeight(this.selected ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.selected ? AppTheme.ink : AppTheme.inkMuted)
      Text(`${this.count}`)
        .fontSize(10)
        .fontColor(this.selected ? AppTheme.primary : AppTheme.inkMuted)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 13, right: 13, top: 8, bottom: 8 })
    .backgroundColor(this.selected ? AppTheme.surface : Color.Transparent)
    .borderRadius(15)
    .shadow({
      radius: this.selected ? 8 : 0,
      color: '#0D000000',
      offsetX: 0,
      offsetY: 3
    })
    .onClick(() => {
      this.onPick();
    })
  }
}
