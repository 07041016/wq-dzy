import { emitter } from '@kit.BasicServicesKit';
import { Device, ExecutionRecord } from '../model/Types';
import { Defaults } from '../model/Defaults';
import { Fmt } from '../model/Readers';
import { Events } from '../model/Keys';
import { ConditionTextBuilder } from '../engine/ConditionTextBuilder';
import { LogRepository } from '../store/LogRepository';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';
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
  @State logs: ExecutionRecord[] = [];
  @State total: number = 0;
  @State loading: boolean = false;
  @State filterMode: number = 0;
  @State entered: boolean = false;
  private planListener: (data: emitter.EventData) => void = () => {
    this.reload();
  };

  aboutToAppear(): void {
    try {
      emitter.on(Events.PLAN_APPLIED, this.planListener);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'emitter.on failed');
    }
    this.reload();
    setTimeout(() => {
      this.entered = true;
    }, 30);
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

  private countOf(mode: number): number {
    if (mode === 1) {
      return this.logs.filter((row: ExecutionRecord) => this.isSuccess(row)).length;
    }
    if (mode === 2) {
      return this.logs.filter((row: ExecutionRecord) => this.isConflict(row)).length;
    }
    if (mode === 3) {
      return this.logs.filter((row: ExecutionRecord) => row.skipped).length;
    }
    return this.logs.length;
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

  private tagColor(row: ExecutionRecord): string {
    if (row.skipped) {
      return AppTheme.inkMuted;
    }
    if (row.conflicts.length > 0) {
      return AppTheme.warning;
    }
    if (!row.matched) {
      return AppTheme.inkMuted;
    }
    return AppTheme.success;
  }

  private tagSoft(row: ExecutionRecord): string {
    if (row.skipped) {
      return AppTheme.surfaceSoft;
    }
    if (row.conflicts.length > 0) {
      return AppTheme.warningSoft;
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

  @Builder
  filterButton(label: string, mode: number) {
    Column({ space: 2 }) {
      Text(`${this.countOf(mode)}`)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.filterMode === mode ? AppTheme.primary : AppTheme.ink)
      Text(label)
        .fontSize(9)
        .fontColor(this.filterMode === mode ? AppTheme.primary : AppTheme.inkMuted)
    }
    .layoutWeight(1)
    .padding({ top: 9, bottom: 9 })
    .backgroundColor(this.filterMode === mode ? AppTheme.primarySoft : Color.Transparent)
    .borderRadius(14)
    .onClick(() => {
      this.filterMode = mode;
    })
  }

  @Builder
  logCard(row: ExecutionRecord) {
    Column({ space: 11 }) {
      Row({ space: 10 }) {
        Stack() {
          Circle({ width: 38, height: 38 }).foregroundColor(this.tagSoft(row))
          AppIcon({
            name: row.skipped ? 'clock' : (row.conflicts.length > 0 ? 'smart' : 'check'),
            iconSize: 19,
            color: this.tagColor(row),
            weight: 2
          })
        }
        .width(38)
        .height(38)

        Column({ space: 3 }) {
          Text(row.ruleName)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(Fmt.time(row.ts))
            .fontSize(9)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.tagText(row))
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.tagColor(row))
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.tagSoft(row))
          .borderRadius(9)
      }
      .width('100%')

      Column({ space: 6 }) {
        Row({ space: 7 }) {
          Text('触发')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.inkMuted)
            .width(26)
          Text(row.conditionText)
            .fontSize(11)
            .fontColor(AppTheme.inkSecondary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
        Row({ space: 7 }) {
          Text('结果')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.inkMuted)
            .width(26)
          Text(this.resultText(row))
            .fontSize(11)
            .fontColor(row.conflicts.length > 0 ? AppTheme.warning : AppTheme.inkMuted)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
      }
      .width('100%')
      .padding(11)
      .backgroundColor(AppTheme.surfaceSoft)
      .borderRadius(13)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(AppTheme.surface)
    .borderRadius(AppTheme.radiusL)
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('日志')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text(`保留最近 500 条 · 当前共 ${this.total} 条`)
            .fontSize(11)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Stack() {
          Circle({ width: 42, height: 42 }).foregroundColor(AppTheme.surface)
          AppIcon({ name: 'trash', iconSize: 20, color: AppTheme.ink })
        }
        .width(42)
        .height(42)
        .shadow({ radius: 10, color: '#0C000000', offsetX: 0, offsetY: 4 })
        .onClick(() => {
          this.clearAll();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Column({ space: 12 }) {
        Row({ space: 4 }) {
          this.filterButton('全部', 0)
          this.filterButton('成功', 1)
          this.filterButton('冲突', 2)
          this.filterButton('跳过', 3)
        }
        .width('100%')
        .padding(4)
        .backgroundColor(AppTheme.surface)
        .borderRadius(19)
        .opacity(this.entered ? 1 : 0)
        .translate({ y: this.entered ? 0 : 12 })
        .animation({ duration: 380, curve: Curve.EaseOut })

        if (this.logs.length === 0) {
          Column({ space: 9 }) {
            Stack() {
              Circle({ width: 70, height: 70 }).foregroundColor(AppTheme.surfaceSoft)
              AppIcon({ name: 'log', iconSize: 32, color: AppTheme.inkMuted, weight: 1.6 })
            }
            Text('暂无执行记录')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.inkSecondary)
            Text('调整首页环境参数，规则命中后会出现在这里')
              .fontSize(11)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.filteredLogs().length === 0) {
          Column({ space: 8 }) {
            Text('没有该状态的记录')
              .fontSize(14)
              .fontColor(AppTheme.inkSecondary)
            Text('切换上方筛选查看其他执行结果')
              .fontSize(11)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column({ space: 10 }) {
              ForEach(this.filteredLogs(), (row: ExecutionRecord, index: number) => {
                Column({ space: 7 }) {
                  if (this.isNewDay(index)) {
                    Row({ space: 8 }) {
                      Text(this.dayLabel(row.ts))
                        .fontSize(11)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(AppTheme.inkMuted)
                      Divider()
                        .layoutWeight(1)
                        .color(AppTheme.line)
                    }
                    .width('100%')
                    .padding({ top: 4, bottom: 2 })
                  }
                  this.logCard(row)
                }
                .width('100%')
              }, (row: ExecutionRecord) => `${row.id}-${row.ts}-${this.filterMode}`)
            }
            .width('100%')
            .padding({ bottom: 104 })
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
    .backgroundColor(AppTheme.bg)
  }
}
