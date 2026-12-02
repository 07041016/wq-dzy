import { AutomationRule, ChipItem, Device, EnvSnapshot } from '../model/Types';
import { Defaults } from '../model/Defaults';
import { ConditionTextBuilder } from '../engine/ConditionTextBuilder';
import { RuleRepository } from '../store/RuleRepository';
import { TickRunner } from '../viewmodel/TickRunner';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';
import { ChipRow } from '../components/ChipRow';
import { AppSwitch } from '../components/AppSwitch';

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
  @StorageProp('fontScale') fontScale: number = 1;
  @State filterMode: number = 0;

  private contentBottom(): number {
    return this.fontScale > 1.5 ? 146 : 116;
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

  private ruleInk(index: number): ResourceColor {
    return AppTheme.primary;
  }

  private filterKey(): string {
    if (this.filterMode === 1) {
      return 'enabled';
    }
    if (this.filterMode === 2) {
      return 'paused';
    }
    return 'all';
  }

  private filterItems(): ChipItem[] {
    return [
      { value: 'all', label: `全部 ${this.filterCount(0)}` },
      { value: 'enabled', label: `启用 ${this.filterCount(1)}` },
      { value: 'paused', label: `暂停 ${this.filterCount(2)}` }
    ];
  }

  private priorityColor(rule: AutomationRule): ResourceColor {
    if (rule.priority >= 80) {
      return AppTheme.primaryDeep;
    }
    if (rule.priority >= 50) {
      return AppTheme.primary;
    }
    return AppTheme.inkFaint;
  }

  @Builder
  ruleCard(rule: AutomationRule, index: number) {
    Row({ space: 12 }) {
      Column()
        .width(4)
        .height(82)
        .borderRadius(2)
        .backgroundColor(this.priorityColor(rule))
        .onClick(() => {
          this.openEditor(rule.id);
        })

      Column({ space: 12 }) {
        Row({ space: 10 }) {
          Stack() {
            Circle({ width: 38, height: 38 }).foregroundColor(AppTheme.surfaceSoft)
            AppIcon({
              name: this.ruleIcon(rule.name),
              iconSize: 19,
              color: rule.enabled ? this.ruleInk(index) : AppTheme.inkMuted,
              weight: 1.9
            })
          }
          .width(38)
          .height(38)
          .onClick(() => {
            this.openEditor(rule.id);
          })

          Column({ space: 3 }) {
            Text(rule.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(rule.enabled ? AppTheme.ink : AppTheme.inkMuted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Row({ space: 6 }) {
              Text(`P${rule.priority}`)
                .fontSize(AppTheme.fontCaption)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.priorityColor(rule))
              Text(rule.enabled ? '运行中' : '已暂停')
                .fontSize(AppTheme.fontCaption)
                .fontColor(rule.enabled ? AppTheme.success : AppTheme.inkMuted)
              if (rule.cooldownMs > 0) {
                Text(`冷却 ${Math.round(rule.cooldownMs / 1000)}s`)
                  .fontSize(AppTheme.fontCaption)
                  .fontColor(AppTheme.inkMuted)
              }
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .onClick(() => {
            this.openEditor(rule.id);
          })

          RuleToggle({
            ruleEnabled: rule.enabled,
            label: `${rule.name}规则开关`,
            onToggle: () => {
              this.toggle(rule.id);
            }
          })
        }
        .width('100%')

        Column({ space: 7 }) {
          if (this.fontScale > 1.5) {
            Text('如果')
              .fontSize(AppTheme.fontCaption)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.primary)
            Text(ConditionTextBuilder.toLogText(rule.conditionGroup, this.env, this.devices))
              .fontSize(13)
              .fontColor(AppTheme.inkSecondary)
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
            Text('执行')
              .fontSize(AppTheme.fontCaption)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.inkMuted)
            Text(ConditionTextBuilder.actionsText(rule.actions, this.devices))
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
          } else {
            Row({ space: 8 }) {
              Text('如果')
                .fontSize(AppTheme.fontCaption)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.primary)
                .width(30)
              Text(ConditionTextBuilder.toLogText(rule.conditionGroup, this.env, this.devices))
                .fontSize(13)
                .fontColor(AppTheme.inkSecondary)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
            .width('100%')

            Row({ space: 8 }) {
              Text('执行')
                .fontSize(AppTheme.fontCaption)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.inkMuted)
                .width(30)
              Text(ConditionTextBuilder.actionsText(rule.actions, this.devices))
                .fontSize(13)
                .fontColor(AppTheme.inkMuted)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
            .width('100%')
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(12)
        .backgroundColor(AppTheme.surfaceSoft)
        .borderRadius(12)
        .onClick(() => {
          this.openEditor(rule.id);
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 15, bottom: 15 })
    .backgroundColor(AppTheme.surface)
    .borderRadius(AppTheme.radiusL)
    .shadow(AppTheme.cardShadow())
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('自动化')
            .fontSize(AppTheme.fontTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('让设备根据环境自己工作')
            .fontSize(13)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 5 }) {
          AppIcon({ name: 'plus', iconSize: 16, color: AppTheme.onPrimary, weight: 2 })
          Text('新建')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.onPrimary)
        }
        .padding({ left: 14, right: 16, top: 9, bottom: 9 })
        .height(44)
        .backgroundColor(AppTheme.primary)
        .borderRadius(18)
        .shadow({ radius: 12, color: AppTheme.primaryContainer, offsetX: 0, offsetY: 2 })
        .accessibilityText('新建自动化规则')
        .onClick(() => {
          this.openEditor('');
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 14 }) {
            Row() {
              Column({ space: 3 }) {
                Text('自动化运行中')
                  .fontSize(AppTheme.fontBody)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.ink)
                Text(`${this.enabledCount()}/${this.rules.length} 条规则已启用`)
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Row({ space: 5 }) {
                Circle({ width: 6, height: 6 })
                  .foregroundColor(this.conflictTip.length > 0 ? AppTheme.warning : AppTheme.success)
                Text(this.conflictTip.length > 0 ? '需关注' : '运行稳定')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.conflictTip.length > 0 ? AppTheme.warning : AppTheme.success)
              }
              .padding({ left: 9, right: 9, top: 5, bottom: 5 })
              .backgroundColor(this.conflictTip.length > 0 ? AppTheme.warningSoft : AppTheme.successSoft)
              .borderRadius(14)
            }
            .width('100%')

            Row() {
              Column({ space: 2 }) {
                Text(`${this.highestPriority()}`)
                  .fontSize(18)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.ink)
                Text('最高优先级')
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Column({ space: 2 }) {
                Text(`${this.rules.length - this.enabledCount()}`)
                  .fontSize(18)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.ink)
                Text('已暂停')
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Column({ space: 2 }) {
                Text(`${this.rules.length}`)
                  .fontSize(18)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.ink)
                Text('全部规则')
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
            .padding({ top: 12 })
            .border({ width: { top: 0.8 }, color: AppTheme.line })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.surface)
          .border({ width: 0.8, color: AppTheme.line })
          .borderRadius(AppTheme.radiusL)
          .shadow(AppTheme.cardShadow())

          ChipRow({
            label: '规则状态',
            items: this.filterItems(),
            current: this.filterKey(),
            onPick: (value: string) => {
              if (value === 'enabled') {
                this.filterMode = 1;
              } else if (value === 'paused') {
                this.filterMode = 2;
              } else {
                this.filterMode = 0;
              }
            }
          })

          if (this.conflictTip.length > 0 && this.filterMode === 0) {
            Row({ space: 10 }) {
              Stack() {
                Circle({ width: 34, height: 34 }).foregroundColor(AppTheme.warningSoft)
                Text('!')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.warning)
              }
              .width(34)
              .height(34)
              Text(this.conflictTip)
                .fontSize(AppTheme.fontCaption)
                .fontColor(AppTheme.warning)
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor(AppTheme.warningSoft)
            .borderRadius(16)
          }

          if (this.sorted().length === 0) {
            Column({ space: 9 }) {
              Stack() {
                Circle({ width: 58, height: 58 }).foregroundColor(AppTheme.surfaceSoft)
                AppIcon({ name: 'smart', iconSize: 27, color: AppTheme.inkMuted })
              }
              Text('这个分组还没有规则')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppTheme.inkSecondary)
              Text('新建一条自动化，让宿舍自己照顾自己')
                .fontSize(AppTheme.fontCaption)
                .fontColor(AppTheme.inkMuted)
            }
            .width('100%')
            .padding({ top: 42, bottom: 42 })
          } else {
            ForEach(this.sorted(), (rule: AutomationRule, index: number) => {
              this.ruleCard(rule, index)
            }, (rule: AutomationRule) => `${rule.id}:${rule.enabled ? '1' : '0'}`)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: this.contentBottom() })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
  }
}

@Component
struct RuleToggle {
  @Prop @Watch('onEnabledChanged') ruleEnabled: boolean = false;
  @Prop label: string = '';
  @State value: boolean = false;
  onToggle: () => void = () => {
  };

  aboutToAppear(): void {
    this.value = this.ruleEnabled;
  }

  onEnabledChanged(): void {
    this.value = this.ruleEnabled;
  }

  build() {
    AppSwitch({
      checked: this.value,
      label: this.label,
      onToggle: (next: boolean) => {
        if (next === this.value) {
          return;
        }
        this.value = next;
        if (next !== this.ruleEnabled) {
          this.onToggle();
        }
      }
    })
  }
}
