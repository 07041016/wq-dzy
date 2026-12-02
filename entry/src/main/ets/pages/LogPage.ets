import { emitter } from '@kit.BasicServicesKit';
import { ChipItem, Device, ExecutionRecord } from '../model/Types';
import { Defaults } from '../model/Defaults';
import { Fmt } from '../model/Readers';
import { Events } from '../model/Keys';
import { ConditionTextBuilder } from '../engine/ConditionTextBuilder';
import { LogRepository } from '../store/LogRepository';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';
import { ChipRow } from '../components/ChipRow';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x0001;
const TAG: string = 'QisheLogPage';

/**
 * 执行日志：概览统计、状态筛选、按天分组的执行卡片。
 */
@Component
export struct LogPage {
  @StorageProp('logVersion') @Watch('onLogChanged') logVersion: number = 0;
  @StorageProp('deviceList') devices: Device[] = Defaults.devices();
  @StorageProp('fontScale') fontScale: number = 1;
  @State logs: ExecutionRecord[] = [];
  @State total: number = 0;
  @State loading: boolean = false;
  @State filterMode: number = 0;
  private planListener: (data: emitter.EventData) => void = () => {
    this.reload();
  };

  private contentBottom(): number {
    return this.fontScale > 1.5 ? 142 : 116;
  }

  aboutToAppear(): void {
    try {
      emitter.on(Events.PLAN_APPLIED, this.planListener);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'emitter.on failed');
    }
    this.reload();
  }

  aboutToDisappear(): void {
    try {
      emitter.off(Events.PLAN_APPLIED, this.planListener);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'emitter.off failed');
    }
  }

  onLogChanged(): void {
    this.reload();
  }

  private async reload(): Promise<void> {
    if (this.loading) {
      return;
    }
    this.loading = true;
    try {
      this.logs = await LogRepository.queryPage(0, 100);
      this.total = await LogRepository.count();
    } finally {
      this.loading = false;
    }
  }

  private async clearAll(): Promise<void> {
    await LogRepository.clear();
    this.logs = [];
    this.total = 0;
    Ui.toast(this.getUIContext(), '执行记录已清空');
  }

  private confirmClearAll(): void {
    if (this.total === 0) {
      return;
    }
    try {
      this.getUIContext().showAlertDialog({
        title: '清空执行记录？',
        message: `将删除当前全部 ${this.total} 条记录，此操作无法撤销。`,
        autoCancel: true,
        alignment: DialogAlignment.Center,
        primaryButton: {
          value: '取消',
          action: () => {
          }
        },
        secondaryButton: {
          value: '清空',
          fontColor: AppTheme.danger,
          action: () => {
            this.clearAll();
          }
        }
      });
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'show clear dialog failed');
    }
  }

  private sameDay(a: number, b: number): boolean {
    const da = new Date(a);
    const db = new Date(b);
    return da.getFullYear() === db.getFullYear()
      && da.getMonth() === db.getMonth()
      && da.getDate() === db.getDate();
  }

  private dayLabel(ts: number): string {
    const now = Date.now();
    if (this.sameDay(ts, now)) {
      return '今天';
    }
    if (this.sameDay(ts, now - 86400000)) {
      return '昨天';
    }
    const d = new Date(ts);
    return (d.getMonth() + 1) + '月' + d.getDate() + '日';
  }

  private isNewDay(index: number): boolean {
    if (index === 0) {
      return true;
    }
    return !this.sameDay(this.logs[index].ts, this.logs[index - 1].ts);
  }

  private isSuccess(row: ExecutionRecord): boolean {
    return row.matched && !row.skipped && row.conflicts.length === 0;
  }

  private isConflict(row: ExecutionRecord): boolean {
    return row.conflicts.length > 0;
  }

  private filteredLogs(): ExecutionRecord[] {
    if (this.filterMode === 1) {
      return this.logs.filter((row: ExecutionRecord) => this.isSuccess(row));
    }
    if (this.filterMode === 2) {
      return this.logs.filter((row: ExecutionRecord) => this.isConflict(row));
    }
    if (this.filterMode === 3) {
      return this.logs.filter((row: ExecutionRecord) => row.skipped);
    }
    return this.logs;
  }

  private tagText(row: ExecutionRecord): string {
    if (row.skipped) {
      return '跳过';
    }
    if (row.conflicts.length > 0) {
      return '冲突';
    }
    if (!row.matched) {
      return '未命中';
    }
    return `顺序 ${row.seq}`;
  }

  private tagColor(row: ExecutionRecord): ResourceColor {
    if (row.skipped) {
      return AppTheme.inkMuted;
    }
    if (row.conflicts.length > 0) {
      return AppTheme.conflict;
    }
    if (!row.matched) {
      return AppTheme.inkMuted;
    }
    return AppTheme.success;
  }

  private tagSoft(row: ExecutionRecord): ResourceColor {
    if (row.skipped) {
      return AppTheme.surfaceSoft;
    }
    if (row.conflicts.length > 0) {
      return AppTheme.conflictSoft;
    }
    if (!row.matched) {
      return AppTheme.surfaceSoft;
    }
    return AppTheme.successSoft;
  }

  private resultText(row: ExecutionRecord): string {
    if (row.skipped) {
      return '冷却窗口内跳过，没有修改设备';
    }
    if (!row.matched) {
      return '本轮没有规则命中';
    }
    if (row.actions.length === 0) {
      return '目标值已一致，无需重复设置';
    }
    return ConditionTextBuilder.actionsText(row.actions, this.devices);
  }

  private filterChips(): ChipItem[] {
    return [
      { value: '0', label: '全部' },
      { value: '1', label: '成功' },
      { value: '2', label: '冲突' },
      { value: '3', label: '跳过' }
    ];
  }

  @Builder
  timelineLog(row: ExecutionRecord, isLast: boolean) {
    Row({ space: 12 }) {
      Circle({ width: 10, height: 10 })
        .foregroundColor(this.tagColor(row))
        .margin({ top: 19 })

      Column({ space: 12 }) {
        Row({ space: 9 }) {
          Column({ space: 3 }) {
            Text(row.ruleName)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(Fmt.time(row.ts))
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.tagText(row))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tagColor(row))
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .backgroundColor(this.tagSoft(row))
            .borderRadius(10)
        }
        .width('100%')

        Column({ space: 8 }) {
          Text(row.conditionText)
            .fontSize(13)
            .fontColor(AppTheme.inkSecondary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          Text(this.resultText(row))
            .fontSize(13)
            .fontColor(row.conflicts.length > 0 ? AppTheme.conflict : AppTheme.inkMuted)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          if (row.conflicts.length > 0) {
            Text(`冲突：${row.conflicts[0].ruleName} 让位给 ${row.conflicts[0].keptBy}`)
              .fontSize(13)
              .fontColor(AppTheme.conflict)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .padding({ left: 10, right: 10, top: 7, bottom: 7 })
              .backgroundColor(AppTheme.conflictSoft)
              .borderRadius(10)
              .width('100%')
          }
        }
        .width('100%')
        .padding(12)
        .backgroundColor(AppTheme.surfaceSoft)
        .borderRadius(12)
      }
      .layoutWeight(1)
      .padding(14)
      .backgroundColor(AppTheme.surface)
      .borderRadius(AppTheme.radiusCard)
      .border({ width: 0.8, color: AppTheme.line })
      .shadow(AppTheme.cardShadow())
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('日志')
            .fontSize(AppTheme.fontTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text(`保留最近 500 条 · 当前共 ${this.total} 条`)
            .fontSize(AppTheme.fontCaption)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Stack() {
          Circle({ width: 44, height: 44 }).foregroundColor(AppTheme.surface)
          AppIcon({ name: 'trash', iconSize: 20, color: AppTheme.ink })
        }
        .width(44)
        .height(44)
        .border({ width: 0.8, color: AppTheme.line })
        .borderRadius(22)
        .accessibilityText('清空执行记录')
        .onClick(() => {
          this.confirmClearAll();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Column({ space: 12 }) {
        Row({ space: 4 }) {
          ChipRow({
            label: '',
            items: this.filterChips(),
            current: `${this.filterMode}`,
            onPick: (value: string) => {
              this.filterMode = Number.parseInt(value);
            }
          })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 2, bottom: 2 })
        .backgroundColor(AppTheme.surface)
        .borderRadius(AppTheme.radiusCard)

        if (this.logs.length === 0) {
          Column({ space: 9 }) {
            Stack() {
              Circle({ width: 70, height: 70 }).foregroundColor(AppTheme.surfaceSoft)
              AppIcon({ name: 'log', iconSize: 32, color: AppTheme.inkMuted, weight: 1.6 })
            }
            Text('暂无执行记录')
              .fontSize(AppTheme.fontBody)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.inkSecondary)
            Text('调整首页环境参数，规则命中后会出现在这里')
              .fontSize(AppTheme.fontCaption)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.filteredLogs().length === 0) {
          Column({ space: 8 }) {
            Text('没有该状态的记录')
              .fontSize(AppTheme.fontBody)
              .fontColor(AppTheme.inkSecondary)
            Text('切换上方筛选查看其他执行结果')
              .fontSize(AppTheme.fontCaption)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column({ space: 4 }) {
              ForEach(this.filteredLogs(), (row: ExecutionRecord, index: number) => {
                Column({ space: 7 }) {
                  if (this.isNewDay(index)) {
                    Row({ space: 8 }) {
                      Text(this.dayLabel(row.ts))
                        .fontSize(13)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(AppTheme.inkMuted)
                      Divider()
                        .layoutWeight(1)
                        .color(AppTheme.line)
                    }
                    .width('100%')
                    .padding({ top: 4, bottom: 2 })
                  }
                  this.timelineLog(row, index === this.filteredLogs().length - 1)
                }
                .width('100%')
              }, (row: ExecutionRecord) => `${row.id}-${row.ts}-${row.seq}-${row.ruleId}`)
            }
            .width('100%')
            .padding({ bottom: this.contentBottom() })
          }
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
  }
}
