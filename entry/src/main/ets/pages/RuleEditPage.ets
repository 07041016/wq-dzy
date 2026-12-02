import {
  AutomationRule, ChipItem, Condition, CondOp, Device, DeviceAction, EnvRange, PROP_RANGES
} from '../model/Types';
import { DeviceReader, EnvText } from '../model/Readers';
import { Defaults } from '../model/Defaults';
import { RuleValidator, ValidationResult } from '../engine/RuleValidator';
import { Boot } from '../viewmodel/Boot';
import { TickRunner } from '../viewmodel/TickRunner';
import { ChipRow } from '../components/ChipRow';
import { NumberField } from '../components/NumberField';
import { Ui } from '../common/Ui';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';

const ENV_KEYS: string[] = ['temperature', 'humidity', 'illuminance', 'noise'];
const OPS: string[] = [CondOp.GE, CondOp.GT, CondOp.LE, CondOp.LT, CondOp.EQ];
const OP_LABELS: string[] = ['≥', '>', '≤', '<', '='];

/**
 * 规则编辑器：名称 / 优先级 / 冷却 / 双条件组 / 最多三个动作。
 * 保存前由 RuleValidator 一次性给出全部问题。
 */
@Entry
@Component
struct RuleEditPage {
  @StorageProp('deviceList') devices: Device[] = Defaults.devices();
  @StorageProp('topSafeAreaPx') topSafeAreaPx: number = 0;
  @State ruleId: string = '';
  @State ruleName: string = '';
  @State priority: number = 70;
  @State cooldownMs: number = 60000;
  @State activeFrom: number = 0;
  @State activeTo: number = 1440;
  @State logic: string = 'and';
  @State hasSecond: boolean = true;
  @State c1Key: string = 'temperature';
  @State c1Op: string = CondOp.GE;
  @State c1Value: string = '28';
  @State c2Key: string = 'humidity';
  @State c2Op: string = CondOp.GE;
  @State c2Value: string = '65';
  @State actionCount: number = 2;
  @State a1Device: string = 'd-light-ceiling';
  @State a1Prop: string = 'power';
  @State a1Value: string = '1';
  @State a2Device: string = 'd-ac';
  @State a2Prop: string = 'temperature';
  @State a2Value: string = '26';
  @State a3Device: string = 'd-fan';
  @State a3Prop: string = 'speed';
  @State a3Value: string = '2';

  private topSafeArea(): number {
    const inset: number = this.getUIContext().px2vp(this.topSafeAreaPx);
    return inset > 0 ? Math.max(inset, 24) : 24;
  }

  aboutToAppear(): void {
    const id: string = Ui.ruleIdParam(this.getUIContext());
    if (id.length > 0) {
      this.ruleId = id;
      this.loadRule(id);
    }
  }

  private loadRule(id: string): void {
    const rules: AutomationRule[] = Boot.rules();
    for (let i = 0; i < rules.length; i++) {
      if (rules[i].id !== id) {
        continue;
      }
      const r: AutomationRule = rules[i];
      this.ruleName = r.name;
      this.priority = r.priority;
      this.cooldownMs = r.cooldownMs;
      this.logic = r.conditionGroup.logic;
      const items: Condition[] = r.conditionGroup.items;
      if (items.length > 0) {
        this.c1Key = items[0].key;
        this.c1Op = items[0].op;
        this.c1Value = `${items[0].value}`;
      }
      this.hasSecond = items.length > 1;
      if (items.length > 1) {
        this.c2Key = items[1].key;
        this.c2Op = items[1].op;
        this.c2Value = `${items[1].value}`;
      }
      this.actionCount = r.actions.length;
      if (r.actions.length > 0) {
        this.a1Device = r.actions[0].deviceId;
        this.a1Prop = r.actions[0].property;
        this.a1Value = `${r.actions[0].value}`;
      }
      if (r.actions.length > 1) {
        this.a2Device = r.actions[1].deviceId;
        this.a2Prop = r.actions[1].property;
        this.a2Value = `${r.actions[1].value}`;
      }
      if (r.actions.length > 2) {
        this.a3Device = r.actions[2].deviceId;
        this.a3Prop = r.actions[2].property;
        this.a3Value = `${r.actions[2].value}`;
      }
      return;
    }
  }

  private envChips(): ChipItem[] {
    const out: ChipItem[] = [];
    for (let i = 0; i < ENV_KEYS.length; i++) {
      out.push({ value: ENV_KEYS[i], label: EnvText.of(ENV_KEYS[i]) });
    }
    return out;
  }

  private opChips(): ChipItem[] {
    const out: ChipItem[] = [];
    for (let i = 0; i < OPS.length; i++) {
      out.push({ value: OPS[i], label: OP_LABELS[i] });
    }
    return out;
  }

  private logicChips(): ChipItem[] {
    return [
      { value: 'and', label: '同时满足' },
      { value: 'or', label: '任一满足' }
    ];
  }

  private windowKey(): string {
    return `${this.activeFrom}-${this.activeTo}`;
  }

  private windowText(): string {
    if (this.activeFrom === 0 && this.activeTo >= 1440) {
      return '00:00 ~ 24:00';
    }
    const end: string = this.activeTo >= 1440 ? '24:00' : this.hhmm(this.activeTo);
    return `${this.hhmm(this.activeFrom)} ~ ${end}`;
  }

  private hhmm(minutes: number): string {
    const h: number = Math.floor(minutes / 60) % 24;
    const m: number = minutes % 60;
    return (h < 10 ? '0' : '') + h + ':' + (m < 10 ? '0' : '') + m;
  }

  private cooldownChips(): ChipItem[] {
    return [
      { value: '0', label: '无冷却' },
      { value: '30000', label: '30 s' },
      { value: '60000', label: '60 s' },
      { value: '120000', label: '120 s' }
    ];
  }

  private openTimePicker(isStart: boolean): void {
    const minute: number = isStart ? this.activeFrom : Math.min(this.activeTo, 1439);
    const now: Date = new Date();
    const selected: Date = new Date(
      now.getFullYear(), now.getMonth(), now.getDate(),
      Math.floor(minute / 60) % 24, minute % 60, 0
    );
    try {
      this.getUIContext().showTimePickerDialog({
        selected: selected,
        useMilitaryTime: true,
        onAccept: (value: TimePickerResult) => {
          const next: number = value.hour * 60 + value.minute;
          if (isStart) {
            this.activeFrom = next;
          } else {
            this.activeTo = next;
          }
        }
      });
    } catch (err) {
      Ui.toast(this.getUIContext(), '暂时无法打开时间选择器');
    }
  }

  private removeSecondCondition(): void {
    this.hasSecond = false;
  }

  private addSecondCondition(): void {
    this.hasSecond = true;
  }

  private removeAction(index: number): void {
    if (index === 2) {
      this.actionCount = 2;
      return;
    }
    if (index === 1) {
      if (this.actionCount > 2) {
        this.a2Device = this.a3Device;
        this.a2Prop = this.a3Prop;
        this.a2Value = this.a3Value;
        this.actionCount = 2;
      } else {
        this.actionCount = 1;
      }
    }
  }

  private opLabel(op: string): string {
    if (op === CondOp.GE) {
      return '≥';
    }
    if (op === CondOp.GT) {
      return '>';
    }
    if (op === CondOp.LE) {
      return '≤';
    }
    if (op === CondOp.LT) {
      return '<';
    }
    return '=';
  }

  private conditionPreview(): string {
    const first: string = `${EnvText.of(this.c1Key)} ${this.opLabel(this.c1Op)} ${this.c1Value}${EnvText.unitOf(this.c1Key)}`;
    if (!this.hasSecond) {
      return first;
    }
    const second: string = `${EnvText.of(this.c2Key)} ${this.opLabel(this.c2Op)} ${this.c2Value}${EnvText.unitOf(this.c2Key)}`;
    return `${first} ${this.logic === 'and' ? '并且' : '或者'} ${second}`;
  }

  private actionPreview(deviceId: string, property: string, value: string): string {
    const dev: Device | undefined = DeviceReader.find(this.devices, deviceId);
    const name: string = dev === undefined ? deviceId : dev.name;
    if (property === 'power') {
      return `${name}${this.toNumber(value, 0) !== 0 ? '开启' : '关闭'}`;
    }
    const label: string = this.propLabel(property);
    const range: EnvRange | undefined = PROP_RANGES[property];
    const unit: string = range === undefined ? '' : range.unit;
    return `${name}${label}设为${value}${unit}`;
  }

  private actionsPreview(): string {
    const parts: string[] = [
      this.actionPreview(this.a1Device, this.a1Prop, this.a1Value)
    ];
    if (this.actionCount > 1) {
      parts.push(this.actionPreview(this.a2Device, this.a2Prop, this.a2Value));
    }
    if (this.actionCount > 2) {
      parts.push(this.actionPreview(this.a3Device, this.a3Prop, this.a3Value));
    }
    return parts.join('，');
  }

  private deviceChips(): ChipItem[] {
    const out: ChipItem[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      out.push({ value: this.devices[i].id, label: this.devices[i].name });
    }
    return out;
  }

  private propChips(deviceId: string): ChipItem[] {
    const out: ChipItem[] = [];
    const names: string[] = ['power'];
    const dev: Device | undefined = DeviceReader.find(this.devices, deviceId);
    if (dev !== undefined) {
      const keys: string[] = Object.keys(dev.props);
      for (let i = 0; i < keys.length; i++) {
        names.push(keys[i]);
      }
    }
    for (let i = 0; i < names.length; i++) {
      out.push({ value: names[i], label: this.propLabel(names[i]) });
    }
    return out;
  }

  private propLabel(property: string): string {
    if (property === 'power') {
      return '开关';
    }
    if (property === 'mode') {
      return '模式';
    }
    const range: EnvRange | undefined = PROP_RANGES[property];
    return range === undefined ? property : range.label;
  }

  private toNumber(text: string, fallback: number): number {
    const v: number = Number.parseFloat(text);
    return Number.isNaN(v) ? fallback : v;
  }

  private buildRule(): AutomationRule {
    const items: Condition[] = [];
    items.push({
      source: 'env', key: this.c1Key, deviceId: '', op: this.c1Op,
      value: this.toNumber(this.c1Value, 0)
    });
    if (this.hasSecond) {
      items.push({
        source: 'env', key: this.c2Key, deviceId: '', op: this.c2Op,
        value: this.toNumber(this.c2Value, 0)
      });
    }
    const actions: DeviceAction[] = [
      {
        deviceId: this.a1Device, property: this.a1Prop,
        value: this.toNumber(this.a1Value, 0)
      }
    ];
    if (this.actionCount > 1) {
      actions.push({
        deviceId: this.a2Device, property: this.a2Prop,
        value: this.toNumber(this.a2Value, 0)
      });
    }
    if (this.actionCount > 2) {
      actions.push({
        deviceId: this.a3Device, property: this.a3Prop,
        value: this.toNumber(this.a3Value, 0)
      });
    }
    const id: string = this.ruleId.length > 0
      ? this.ruleId
      : Defaults.newRuleId(Math.round(this.priority), Date.now() % 1000);
    return {
      id: id,
      name: this.ruleName.trim(),
      enabled: true,
      priority: Math.round(this.priority),
      cooldownMs: this.cooldownMs,
      createdSeq: Date.now() % 100000,
      conditionGroup: { logic: this.logic, items: items },
      actions: actions,
      activeFrom: this.activeFrom,
      activeTo: this.activeTo,
      updatedAt: Date.now()
    };
  }

  private async save(): Promise<void> {
    const rule: AutomationRule = this.buildRule();
    const result: ValidationResult = RuleValidator.validate(rule, this.devices);
    if (!result.ok) {
      Ui.toast(this.getUIContext(), result.errors[0]);
      return;
    }
    const list: AutomationRule[] = Boot.rules().slice();
    let replaced: boolean = false;
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === rule.id) {
        rule.enabled = list[i].enabled;
        rule.createdSeq = list[i].createdSeq;
        list[i] = rule;
        replaced = true;
        break;
      }
    }
    if (!replaced) {
      list.push(rule);
    }
    await Boot.saveRules(list);
    await TickRunner.tick();
    Ui.toast(this.getUIContext(), '已保存，规则已生效');
    Ui.back(this.getUIContext());
  }

  @Builder
  sectionTitle(icon: string, title: string, subtitle: string) {
    Row({ space: 10 }) {
      Stack() {
        Circle({ width: 34, height: 34 }).foregroundColor(AppTheme.primarySoft)
        AppIcon({ name: icon, iconSize: 17, color: AppTheme.primary, weight: 1.9 })
      }
      .width(34)
      .height(34)
      Column({ space: 2 }) {
        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.ink)
        Text(subtitle)
          .fontSize(13)
          .fontColor(AppTheme.inkMuted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .margin({ bottom: 4 })
  }

  @Builder
  removeButton(text: string, action: () => void) {
    Text(text)
      .fontSize(AppTheme.fontCaption)
      .fontColor(AppTheme.warning)
      .height(44)      .padding({ left: 12, right: 12 })
      .backgroundColor(AppTheme.warningSoft)
      .borderRadius(22)
      .onClick(action)
  }

  @Builder
  addButton(text: string, action: () => void) {
    Row({ space: 7 }) {
      AppIcon({ name: 'plus', iconSize: 14, color: AppTheme.primary, weight: 2 })
      Text(text)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppTheme.primary)
    }
    .width('100%')
    .height(44)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(AppTheme.primarySoft)
    .borderRadius(12)
    .onClick(action)
  }

  build() {
    Column() {
      Row({ space: 11 }) {
        Stack() {
          Circle({ width: 44, height: 44 }).foregroundColor(AppTheme.surface)
          AppIcon({ name: 'back', iconSize: 19, color: AppTheme.ink, weight: 2 })
        }
        .width(44)
        .height(44)
        .shadow(AppTheme.cardShadow())
        .onClick(() => {
          Ui.back(this.getUIContext());
        })
        Column({ space: 2 }) {
          Text(this.ruleId.length > 0 ? '编辑规则' : '新建规则')
            .fontSize(AppTheme.fontTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text(this.ruleId.length > 0 ? '修改后将立即生效' : '定义一次自动化的完整流程')
            .fontSize(13)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('保存')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.onPrimary)
          .height(44)          .backgroundColor(AppTheme.primary)
          .padding({ left: 18, right: 18 })
          .textAlign(TextAlign.Center)          .borderRadius(22)
          .shadow({ radius: 10, color: AppTheme.primaryContainer, offsetX: 0, offsetY: 2 })
          .accessibilityText('保存规则')          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 12 })
      .backgroundColor(AppTheme.bg)

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 12 }) {
            Row() {
              Row({ space: 6 }) {
                AppIcon({ name: 'smart', iconSize: 15, color: '#DDEEF0' })
                Text('自动化预览')
                  .fontSize(13)
                  .fontColor('#E5F4F5')
              }
              Blank()
              Text(this.ruleId.length > 0 ? '编辑中' : '草稿')
                .fontSize(AppTheme.fontCaption)
                .fontColor('#C8E2E5')
                .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                .backgroundColor('#1AFFFFFF')
                .borderRadius(10)
            }
            .width('100%')
            Text(this.ruleName.trim().length > 0 ? this.ruleName : '未命名自动化')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .maxLines(1)
            Text(`当 ${this.conditionPreview()}，${this.actionsPreview()}`)
              .fontSize(13)
              .fontColor('#C8E2E5')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Row({ space: 14 }) {
              Text(`${this.actionCount} 个动作`)
                .fontSize(AppTheme.fontCaption)
                .fontColor('#D6E8EA')
              Text(this.cooldownMs === 0 ? '无冷却' : `冷却 ${Math.round(this.cooldownMs / 1000)} 秒`)
                .fontSize(AppTheme.fontCaption)
                .fontColor('#D6E8EA')
              Text(`优先级 P${Math.round(this.priority)}`)
                .fontSize(AppTheme.fontCaption)
                .fontColor('#BBDDDD')
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
          .padding(18)
          .linearGradient({
            angle: 140,
            colors: [['#284D50', 0.0], ['#183638', 1.0]]
          })
          .borderRadius(16)
          .shadow(AppTheme.cardShadow())

          Column({ space: 12 }) {
            this.sectionTitle('sliders', '基本信息', '名称、优先级和运行规则')
            TextInput({ text: this.ruleName, placeholder: '例如：夜间自习' })
              .fontSize(16)
              .height(48)
              .backgroundColor(AppTheme.bg)
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .onChange((v: string) => {
                this.ruleName = v;
              })
            Row() {
              Text('优先级')
                .fontSize(13)
                .fontColor(AppTheme.inkMuted)
                .width(56)
              Slider({ value: this.priority, min: 1, max: 99, step: 1 })
                .layoutWeight(1)
                .selectedColor(AppTheme.primary)
                .trackColor(AppTheme.surfaceSoft)
                .blockColor(Color.White)
                .onChange((v: number) => {
                  this.priority = v;
                })
              Text(`${Math.round(this.priority)}`)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.primary)
                .width(42)
                .height(30)
                .textAlign(TextAlign.Center)
                .backgroundColor(AppTheme.primarySoft)
                .borderRadius(10)
            }
            .width('100%')

            ChipRow({
              label: '冷却时间',
              items: this.cooldownChips(),
              current: `${this.cooldownMs}`,
              onPick: (v: string) => {
                this.cooldownMs = Number.parseInt(v);
              }
            })

            Column({ space: 8 }) {
              Row() {
                Text('生效时段')
                  .fontSize(13)
                  .fontColor(AppTheme.inkMuted)
                  .layoutWeight(1)
                Text('全天')
                  .fontSize(AppTheme.fontCaption)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.activeFrom === 0 && this.activeTo === 1440
                    ? AppTheme.primary : AppTheme.inkMuted)
          .height(44)          .padding({ left: 12, right: 12 })
                  .backgroundColor(this.activeFrom === 0 && this.activeTo === 1440
                    ? AppTheme.primarySoft : AppTheme.bg)
          .borderRadius(22)
          .accessibilityText('设置为全天生效')                  .onClick(() => {
                    this.activeFrom = 0;
                    this.activeTo = 1440;
                  })
              }
              .width('100%')

              Row({ space: 8 }) {
                Text(this.hhmm(this.activeFrom))
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ink)
                  .textAlign(TextAlign.Center)
                  .layoutWeight(1)
          .height(44)
                  .backgroundColor(AppTheme.bg)
                  .borderRadius(12)
          .accessibilityText('选择开始时间')                  .onClick(() => {
                    this.openTimePicker(true);
                  })
                Text('至')
                  .fontSize(13)
                  .fontColor(AppTheme.inkMuted)
                Text(this.activeTo >= 1440 ? '24:00' : this.hhmm(this.activeTo))
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ink)
                  .textAlign(TextAlign.Center)
                  .layoutWeight(1)
          .height(44)
                  .backgroundColor(AppTheme.bg)
                  .borderRadius(12)
          .accessibilityText('选择结束时间')                  .onClick(() => {
                    this.openTimePicker(false);
                  })
              }
              .width('100%')
              Text(`当前：${this.windowText()}（点击时间使用系统选择器）`)
                .fontSize(13)
                .fontColor(AppTheme.inkMuted)
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.surface)
          .borderRadius(16)
          .shadow(AppTheme.cardShadow())

          Column({ space: 12 }) {
            this.sectionTitle('smart', '触发条件', '满足条件时启动自动化')

            ChipRow({
              label: '条件组合',
              items: this.logicChips(),
              current: this.logic,
              onPick: (v: string) => {
                this.logic = v;
              }
            })

            Column({ space: 9 }) {
              Row() {
                Text('条件 1')
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ink)
                Blank()
                Text('必要')
                  .fontSize(AppTheme.fontCaption)
                  .fontColor(AppTheme.primary)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .backgroundColor(AppTheme.primarySoft)
                  .borderRadius(9)
              }
              .width('100%')
              ChipRow({
                label: '环境量',
                items: this.envChips(),
                current: this.c1Key,
                onPick: (v: string) => {
                  this.c1Key = v;
                }
              })
              ChipRow({
                label: '比较方式',
                items: this.opChips(),
                current: this.c1Op,
                onPick: (v: string) => {
                  this.c1Op = v;
                }
              })
              NumberField({
                label: '阈值',
                value: this.c1Value,
                unit: EnvText.unitOf(this.c1Key),
                onValue: (v: string) => {
                  this.c1Value = v;
                }
              })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(AppTheme.bg)
            .borderRadius(14)

            if (this.hasSecond) {
              Column({ space: 9 }) {
                Row() {
                  Text('条件 2')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.ink)
                  Blank()
                  this.removeButton('移除', () => {
                    this.removeSecondCondition();
                  })
                }
                .width('100%')
                ChipRow({
                  label: '环境量',
                  items: this.envChips(),
                  current: this.c2Key,
                  onPick: (v: string) => {
                    this.c2Key = v;
                  }
                })
                ChipRow({
                  label: '比较方式',
                  items: this.opChips(),
                  current: this.c2Op,
                  onPick: (v: string) => {
                    this.c2Op = v;
                  }
                })
                NumberField({
                  label: '阈值',
                  value: this.c2Value,
                  unit: EnvText.unitOf(this.c2Key),
                  onValue: (v: string) => {
                    this.c2Value = v;
                  }
                })
              }
              .width('100%')
              .padding(14)
              .backgroundColor(AppTheme.bg)
              .borderRadius(14)
              .transition(
                TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ x: 18, y: 0 }))
                  .animation({ duration: AppTheme.duration, curve: AppTheme.motionCurve })
              )
            } else {
              this.addButton('添加第二个条件', () => {
                this.addSecondCondition();
              })
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.surface)
          .borderRadius(16)
          .shadow(AppTheme.cardShadow())

          Column({ space: 12 }) {
            this.sectionTitle('power', '设备动作', '按顺序控制一个或多个设备')

            Column({ space: 9 }) {
              Text('动作 1')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.ink)
                .width('100%')
              ChipRow({
                label: '设备',
                items: this.deviceChips(),
                current: this.a1Device,
                onPick: (v: string) => {
                  this.a1Device = v;
                  this.a1Prop = 'power';
                }
              })
              ChipRow({
                label: '属性',
                items: this.propChips(this.a1Device),
                current: this.a1Prop,
                onPick: (v: string) => {
                  this.a1Prop = v;
                }
              })
              NumberField({
                label: '目标值',
                value: this.a1Value,
                unit: '',
                onValue: (v: string) => {
                  this.a1Value = v;
                }
              })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(AppTheme.bg)
            .borderRadius(14)

            if (this.actionCount > 1) {
              Column({ space: 9 }) {
                Row() {
                  Text('动作 2')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.ink)
                  Blank()
                  this.removeButton('移除', () => {
                    this.removeAction(1);
                  })
                }
                .width('100%')
                ChipRow({
                  label: '设备',
                  items: this.deviceChips(),
                  current: this.a2Device,
                  onPick: (v: string) => {
                    this.a2Device = v;
                    this.a2Prop = 'power';
                  }
                })
                ChipRow({
                  label: '属性',
                  items: this.propChips(this.a2Device),
                  current: this.a2Prop,
                  onPick: (v: string) => {
                    this.a2Prop = v;
                  }
                })
                NumberField({
                  label: '目标值',
                  value: this.a2Value,
                  unit: '',
                  onValue: (v: string) => {
                    this.a2Value = v;
                  }
                })
              }
              .width('100%')
              .padding(14)
              .backgroundColor(AppTheme.bg)
              .borderRadius(14)
              .transition(
                TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ x: 18, y: 0 }))
                  .animation({ duration: AppTheme.duration, curve: AppTheme.motionCurve })
              )
            }

            if (this.actionCount > 2) {
              Column({ space: 9 }) {
                Row() {
                  Text('动作 3')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.ink)
                  Blank()
                  this.removeButton('移除', () => {
                    this.removeAction(2);
                  })
                }
                .width('100%')
                ChipRow({
                  label: '设备',
                  items: this.deviceChips(),
                  current: this.a3Device,
                  onPick: (v: string) => {
                    this.a3Device = v;
                    this.a3Prop = 'power';
                  }
                })
                ChipRow({
                  label: '属性',
                  items: this.propChips(this.a3Device),
                  current: this.a3Prop,
                  onPick: (v: string) => {
                    this.a3Prop = v;
                  }
                })
                NumberField({
                  label: '目标值',
                  value: this.a3Value,
                  unit: '',
                  onValue: (v: string) => {
                    this.a3Value = v;
                  }
                })
              }
              .width('100%')
              .padding(14)
              .backgroundColor(AppTheme.bg)
              .borderRadius(14)
              .transition(
                TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ x: 18, y: 0 }))
                  .animation({ duration: AppTheme.duration, curve: AppTheme.motionCurve })
              )
            }

            if (this.actionCount < 3) {
              this.addButton(this.actionCount === 1 ? '添加第二个动作' : '添加第三个动作', () => {
                this.actionCount += 1;
              })
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.surface)
          .borderRadius(16)
          .shadow(AppTheme.cardShadow())

          Column({ space: 8 }) {
            Row({ space: 7 }) {
              AppIcon({ name: 'spark', iconSize: 16, color: AppTheme.primary, weight: 1.9 })
              Text('规则预览')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.primary)
            }
            Text(`当${this.conditionPreview()}，依次${this.actionsPreview()}。`)
              .fontSize(16)
              .fontColor(AppTheme.ink)
              .lineHeight(24)
            Text('优先级越大越先执行；同一设备的同一属性发生冲突时，按本规则的优先级和创建顺序裁决。')
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
              .lineHeight(20)
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.primarySoft)
          .borderRadius(16)
        }
        .padding({ left: 16, right: 16, bottom: 28, top: 4 })
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.topSafeArea() })
    .backgroundColor(AppTheme.bg)
  }
}
