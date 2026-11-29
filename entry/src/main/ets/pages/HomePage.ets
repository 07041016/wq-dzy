import { Device, EnvKey, EnvSnapshot, SceneProfile } from '../model/Types';
import { DeviceReader, EnvReader, Fmt } from '../model/Readers';
import { Defaults } from '../model/Defaults';
import { EnvStore } from '../viewmodel/EnvStore';
import { TickRunner } from '../viewmodel/TickRunner';
import { RuleRepository } from '../store/RuleRepository';
import { EnvSliderRow } from '../components/EnvSliderRow';
import { DeviceTile } from '../components/DeviceTile';
import { DeviceIcon } from '../components/DeviceIcon';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';
import { curves } from '@kit.ArkUI';

/**
 * 首页采用“环境概览 + 快捷场景 + 自适应设备卡”的信息层级。
 * 页面以环境概览、快捷控制与设备状态为核心，统一使用项目内定义的主题和图形组件。
 */
@Component
export struct HomePage {
  @StorageLink('deviceList') devices: Device[] = Defaults.devices();
  @StorageLink('envSnapshot') env: EnvSnapshot = Defaults.env();
  @StorageProp('sceneList') scenes: SceneProfile[] = Defaults.scenes();
  @StorageLink('activeSceneId') activeSceneId: string = '';
  @StorageProp('lastPlanTip') lastPlan: string = '';
  @StorageProp('conflictTip') conflictTip: string = '';
  @StorageProp('logCount') logCount: number = 0;
  @State sheetId: string = '';
  @State showSheet: boolean = false;
  @State showEnv: boolean = false;
  @State searchMode: boolean = false;
  @State keyword: string = '';
  @State trend: number[] = [];
  @State entered: boolean = false;
  @State showQuickPanel: boolean = false;
  private pendingTick: number = -1;

  // ---------------- 环境与联动 ----------------
  private onEnvChange(key: string, value: number): void {
    if (!Number.isFinite(value)) {
      return;
    }
    const next: EnvSnapshot = EnvStore.clampInto(key, value);
    this.env = next;
    this.pushTrend(next.temperature);
    EnvStore.publish(next);
    if (this.pendingTick !== -1) {
      clearTimeout(this.pendingTick);
    }
    this.pendingTick = setTimeout(() => {
      this.pendingTick = -1;
      TickRunner.tick();
    }, 300);
  }

  private seedTrend(): void {
    if (this.trend.length > 0) {
      return;
    }
    const base: number = this.env.temperature;
    const seed: number[] = [];
    const shape: number[] = [0.2, 0.5, 0.7, 0.45, 0.15, -0.1, -0.25, -0.15, 0.05, 0.3, 0.55, 0.75];
    for (let i = 0; i < shape.length; i++) {
      seed.push(base + shape[i]);
    }
    this.trend = seed;
  }

  private pushTrend(value: number): void {
    const list: number[] = this.trend.slice();
    list.push(value);
    while (list.length > 12) {
      list.shift();
    }
    this.trend = list;
  }

  private barHeight(value: number): number {
    let min: number = this.trend[0];
    let max: number = this.trend[0];
    for (let i = 1; i < this.trend.length; i++) {
      if (this.trend[i] < min) {
        min = this.trend[i];
      }
      if (this.trend[i] > max) {
        max = this.trend[i];
      }
    }
    if (max - min < 1) {
      min = min - 1;
      max = max + 1;
    }
    return 16 + ((value - min) / (max - min)) * 46;
  }

  private isPeak(index: number): boolean {
    return index === this.trend.length - 1;
  }

  private trendDelta(): string {
    if (this.trend.length < 2) {
      return '';
    }
    const first: number = this.trend[0];
    const last: number = this.trend[this.trend.length - 1];
    const diff: number = last - first;
    const sign: string = diff >= 0 ? '+' : '';
    return sign + diff.toFixed(1) + '℃';
  }

  private greeting(): string {
    const hour: number = new Date().getHours();
    if (hour < 6) {
      return '夜深了';
    }
    if (hour < 11) {
      return '早上好';
    }
    if (hour < 14) {
      return '中午好';
    }
    if (hour < 18) {
      return '下午好';
    }
    return '晚上好';
  }

  private runningCount(): number {
    return this.devices.filter((d: Device) => d.power).length;
  }

  private groupActive(kind: string): boolean {
    return this.devices.filter((d: Device) => d.kind === kind && d.power).length > 0;
  }

  private groupSummary(kind: string): string {
    const members: Device[] = this.devices.filter((d: Device) => d.kind === kind);
    const on: number = members.filter((d: Device) => d.power).length;
    return `${on}/${members.length} 开启`;
  }

  private toggleGroup(kind: string): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    if (kind === 'light') {
      const lightsOn: boolean = list.filter((d: Device) => d.kind === kind && d.power).length > 0;
      for (let i = 0; i < list.length; i++) {
        if (list[i].kind === kind) {
          list[i].power = !lightsOn;
          list[i].updatedAt = Date.now();
        }
      }
      this.activeSceneId = '';
      this.commit(list);
      Ui.toast(this.getUIContext(), lightsOn ? '全屋灯光已关闭' : '全屋灯光已打开');
      return;
    }
    for (let i = 0; i < list.length; i++) {
      if (list[i].kind !== kind) {
        continue;
      }
      if (kind === 'curtain') {
        const open: boolean = list[i].props['position'] >= 50;
        list[i].power = true;
        list[i].props['position'] = open ? 0 : 100;
      } else {
        list[i].power = !list[i].power;
      }
      list[i].updatedAt = Date.now();
      break;
    }
    this.activeSceneId = '';
    this.commit(list);
  }

  private comfortLabel(): string {
    if (this.env.temperature >= 30) {
      return '偏热';
    }
    if (this.env.temperature <= 16) {
      return '偏冷';
    }
    if (this.env.humidity >= 78) {
      return '潮湿';
    }
    if (this.env.noise >= 60) {
      return '嘈杂';
    }
    if (this.env.illuminance < 50) {
      return '偏暗';
    }
    return '舒适';
  }

  private comfortScore(): number {
    let score: number = 100;
    score = score - Math.min(30, Math.abs(this.env.temperature - 24) * 4);
    score = score - Math.min(18, Math.abs(this.env.humidity - 55) * 0.35);
    score = score - Math.min(12, Math.abs(this.env.noise - 35) * 0.3);
    if (this.env.illuminance < 80) {
      score = score - 10;
    } else if (this.env.illuminance > 1200) {
      score = score - 6;
    }
    return Math.max(35, Math.round(score));
  }

  private filtered(): Device[] {
    if (this.keyword.length === 0) {
      return this.devices;
    }
    const k: string = this.keyword.toLowerCase();
    return this.devices.filter((d: Device) =>
      d.name.toLowerCase().indexOf(k) >= 0 || d.room.toLowerCase().indexOf(k) >= 0);
  }

  // ---------------- 设备模式 ----------------
  private modeOptions(kind: string): string[] {
    if (kind === 'light') {
      return ['暖光', '自然', '白光'];
    }
    if (kind === 'ac') {
      return ['制冷', '制热', '送风'];
    }
    if (kind === 'fan') {
      return ['直吹', '摇头'];
    }
    return [];
  }

  private modeOf(device: Device): number {
    const keys: string[] = Object.keys(device.props);
    return keys.indexOf('mode') >= 0 ? device.props['mode'] : 0;
  }

  private modeName(kind: string, index: number): string {
    const opts: string[] = this.modeOptions(kind);
    return index >= 0 && index < opts.length ? opts[index] : '';
  }

  private setMode(device: Device, index: number): void {
    const colorTemp: number[] = [3000, 4000, 5000];
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    const old: Device | undefined = DeviceReader.find(list, device.id);
    if (old === undefined) {
      return;
    }
    old.props['mode'] = index;
    if (old.kind === 'light') {
      old.props['colorTemp'] = colorTemp[index];
    }
    old.updatedAt = Date.now();
    this.activeSceneId = '';
    this.commit(list);
  }

  // ---------------- 设备操作 ----------------
  private find(id: string): Device | undefined {
    const hit: Device[] = this.devices.filter((d: Device) => d.id === id);
    return hit.length > 0 ? hit[0] : undefined;
  }

  private commit(list: Device[]): void {
    this.devices = list;
    RuleRepository.saveDevices(list);
  }

  private togglePower(id: string): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    const old: Device | undefined = DeviceReader.find(list, id);
    if (old === undefined) {
      return;
    }
    old.power = !old.power;
    old.updatedAt = Date.now();
    this.activeSceneId = '';
    this.commit(list);
  }

  private adjust(id: string, key: string, value: number): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    const target: Device | undefined = DeviceReader.find(list, id);
    if (target === undefined) {
      return;
    }
    target.props[key] = value;
    target.power = true;
    target.updatedAt = Date.now();
    this.activeSceneId = '';
    this.commit(list);
  }

  private allOff(): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    for (let i = 0; i < list.length; i++) {
      if (list[i].kind !== 'curtain') {
        list[i].power = false;
        list[i].updatedAt = Date.now();
      }
    }
    this.activeSceneId = '';
    this.commit(list);
    Ui.toast(this.getUIContext(), '灯光、空调与风扇已关闭');
  }

  private ventilate(): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    for (let i = 0; i < list.length; i++) {
      if (list[i].kind === 'fan') {
        list[i].power = true;
        list[i].props['speed'] = 2;
        list[i].updatedAt = Date.now();
      }
      if (list[i].kind === 'curtain') {
        list[i].power = true;
        list[i].props['position'] = 85;
        list[i].updatedAt = Date.now();
      }
    }
    this.activeSceneId = '';
    this.commit(list);
    Ui.toast(this.getUIContext(), '已开启风扇并展开窗帘');
  }

  private loadScene(scene: SceneProfile): void {
    const env: EnvSnapshot = {
      temperature: scene.env.temperature,
      humidity: scene.env.humidity,
      illuminance: scene.env.illuminance,
      noise: scene.env.noise,
      updatedAt: Date.now()
    };
    this.env = env;
    this.pushTrend(env.temperature);
    EnvStore.publish(env);
    this.commit(DeviceReader.cloneAll(scene.devices));
    this.activeSceneId = scene.id;
    Ui.toast(this.getUIContext(), `已切换至「${scene.name}」`);
    TickRunner.tick();
  }

  private sceneIcon(index: number): string {
    if (index % 3 === 1) {
      return 'moon';
    }
    if (index % 3 === 2) {
      return 'away';
    }
    return 'sun';
  }

  private sceneInk(index: number): string {
    if (index % 3 === 1) {
      return AppTheme.violet;
    }
    if (index % 3 === 2) {
      return AppTheme.success;
    }
    return AppTheme.primary;
  }

  private sceneSoft(index: number): string {
    if (index % 3 === 1) {
      return AppTheme.violetSoft;
    }
    if (index % 3 === 2) {
      return AppTheme.successSoft;
    }
    return AppTheme.primarySoft;
  }

  @Builder
  sceneCard(scene: SceneProfile, index: number) {
    Column({ space: 9 }) {
      Row() {
        Stack() {
          Circle({ width: 34, height: 34 }).fill(this.sceneSoft(index))
          AppIcon({ name: this.sceneIcon(index), iconSize: 19, color: this.sceneInk(index), weight: 1.8 })
        }
        .width(34)
        .height(34)
        Blank()
        if (this.activeSceneId === scene.id) {
          Circle({ width: 7, height: 7 }).fill(this.sceneInk(index))
        }
      }
      .width('100%')

      Column({ space: 2 }) {
        Text(scene.name)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.ink)
          .maxLines(1)
        Text(`${Fmt.num(scene.env.temperature, 0)}℃ · ${Fmt.num(scene.env.humidity, 0)}%`)
          .fontSize(10)
          .fontColor(AppTheme.inkMuted)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
    .width(108)
    .height(104)
    .padding(13)
    .backgroundColor(this.activeSceneId === scene.id ? this.sceneSoft(index) : AppTheme.surface)
    .borderRadius(20)
    .border({
      width: this.activeSceneId === scene.id ? 1 : 0,
      color: this.activeSceneId === scene.id ? this.sceneInk(index) + '40' : '#00000000'
    })
    .animation({ curve: curves.springMotion(0.36, 0.8) })
    .onClick(() => {
      this.loadScene(scene);
    })
  }

  @Builder
  quickAction(icon: string, label: string, tint: string, action: () => void) {
    Column({ space: 7 }) {
      Stack() {
        Circle({ width: 38, height: 38 }).fill(tint)
        AppIcon({ name: icon, iconSize: 20, color: AppTheme.ink, weight: 1.8 })
      }
      .width(38)
      .height(38)
      Text(label)
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppTheme.inkSecondary)
    }
    .layoutWeight(1)
    .onClick(action)
  }

  @Builder
  groupTile(kind: string, label: string, icon: string, tint: string, accent: string) {
    Row({ space: 11 }) {
      Stack() {
        Circle({ width: 40, height: 40 })
          .fill(this.groupActive(kind) ? tint : AppTheme.surfaceSoft)
        AppIcon({
          name: icon,
          iconSize: 20,
          color: this.groupActive(kind) ? accent : AppTheme.inkMuted,
          weight: 1.9,
          effectSeed: this.groupActive(kind) ? 1 : 0
        })
      }
      .width(40)
      .height(40)
      Column({ space: 2 }) {
        Text(label)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.ink)
        Text(this.groupSummary(kind))
          .fontSize(9)
          .fontColor(this.groupActive(kind) ? accent : AppTheme.inkMuted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .height(64)
    .padding({ left: 10, right: 10 })
    .backgroundColor(this.groupActive(kind) ? tint : '#F8F7F4')
    .borderRadius(16)
    .animation({ curve: curves.springMotion(0.32, 0.8) })
    .onClick(() => {
      this.toggleGroup(kind);
    })
  }

  @Builder
  deviceSheet(device: Device) {
    Column({ space: 18 }) {
      Row({ space: 12 }) {
        DeviceIcon({
          kind: device.kind,
          active: device.power,
          box: 54,
          mode: device.power ? 'solid' : 'light'
        })
        Column({ space: 3 }) {
          Text(device.name)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text(`${device.room} · ${device.power ? '设备在线，运行正常' : '设备已关闭'}`)
            .fontSize(12)
            .fontColor(device.power ? AppTheme.success : AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ top: 4 })

      Stack() {
        Circle({ width: 116, height: 116 })
          .fill(device.power ? '#12FF6A1A' : '#0A000000')
        Circle({ width: 92, height: 92 })
          .fill(device.power ? AppTheme.primary : AppTheme.surfaceSoft)
        AppIcon({
          name: 'power',
          iconSize: 36,
          color: device.power ? '#FFFFFF' : AppTheme.inkMuted,
          weight: 2
        })
      }
      .width(120)
      .height(120)
      .animation({ curve: curves.springMotion(0.34, 0.76) })
      .onClick(() => {
        this.togglePower(device.id);
      })

      Row({ space: 8 }) {
        Text(device.power ? '运行中' : '已关闭')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(device.power ? AppTheme.primary : AppTheme.inkMuted)
        if (device.power) {
          Circle({ width: 5, height: 5 }).fill(AppTheme.success)
        }
      }

      if (this.modeOptions(device.kind).length > 0) {
        Column({ space: 9 }) {
          Row() {
            Text('工作模式').fontSize(13).fontColor(AppTheme.inkSecondary)
            Blank()
            Text(this.modeName(device.kind, this.modeOf(device)))
              .fontSize(12)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          Row({ space: 4 }) {
            ForEach(this.modeOptions(device.kind), (opt: string, index: number) => {
              Text(opt)
                .fontSize(13)
                .fontWeight(this.modeOf(device) === index ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.modeOf(device) === index ? AppTheme.ink : AppTheme.inkMuted)
                .backgroundColor(this.modeOf(device) === index ? Color.White : Color.Transparent)
                .borderRadius(14)
                .textAlign(TextAlign.Center)
                .height(38)
                .layoutWeight(1)
                .onClick(() => {
                  this.setMode(device, index);
                })
            }, (opt: string) => opt)
          }
          .width('100%')
          .padding(4)
          .backgroundColor(AppTheme.surfaceSoft)
          .borderRadius(18)
        }
        .width('100%')
      }

      if (Object.keys(device.props).indexOf('brightness') >= 0) {
        this.sliderRow(device, 'brightness', '亮度', '%', 1, 100, 1)
      }
      if (Object.keys(device.props).indexOf('temperature') >= 0) {
        this.sliderRow(device, 'temperature', '温度', '℃', 16, 30, 1)
      }
      if (Object.keys(device.props).indexOf('speed') >= 0) {
        this.sliderRow(device, 'speed', '风速', '档', 1, 3, 1)
      }
      if (Object.keys(device.props).indexOf('position') >= 0) {
        this.sliderRow(device, 'position', '开合', '%', 0, 100, 1)
      }

      Text('手动控制会立即保存；下一次规则命中时将按自动化结果更新')
        .fontSize(11)
        .fontColor(AppTheme.inkMuted)
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 24 })
  }

  @Builder
  sliderRow(device: Device, key: string, label: string, unit: string,
            min: number, max: number, step: number) {
    Column({ space: 6 }) {
      Row() {
        Text(label).fontSize(13).fontColor(AppTheme.inkSecondary)
        Blank()
        Text(`${Fmt.num(device.props[key], 0)} ${unit}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.ink)
      }
      .width('100%')
      Slider({
        value: device.props[key],
        min: min,
        max: max,
        step: step,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .selectedColor(AppTheme.primary)
        .trackColor(AppTheme.surfaceSoft)
        .blockColor(Color.White)
        .onChange((v: number) => {
          this.adjust(device.id, key, v);
        })
    }
    .width('100%')
  }

  @Builder
  statusCard() {
    Row({ space: 15 }) {
      Stack() {
        Circle({ width: 68, height: 68 }).fill(AppTheme.surfaceSoft)
        Progress({ value: this.comfortScore(), total: 100, type: ProgressType.Ring })
          .width(68)
          .height(68)
          .color(this.comfortScore() >= 75 ? AppTheme.success : AppTheme.warning)
          .style({ strokeWidth: 6 })
        Column({ space: 0 }) {
          Text(`${this.comfortScore()}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('舒适分')
            .fontSize(8)
            .fontColor(AppTheme.inkMuted)
        }
      }
      .width(68)
      .height(68)

      Column({ space: 9 }) {
        Row() {
          Column({ space: 2 }) {
            Text('今日环境状态')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
            Text(this.comfortLabel() + ' · 根据温湿光噪综合计算')
              .fontSize(9)
              .fontColor(AppTheme.inkMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text('HEALTH')
            .fontSize(8)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.success)
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor(AppTheme.successSoft)
            .borderRadius(8)
        }
        .width('100%')

        Row() {
          StatusMetric({ value: `${this.runningCount()}`, label: '运行设备' })
          StatusMetric({ value: `${this.scenes.length}`, label: '可用场景' })
          StatusMetric({ value: `${this.logCount}`, label: '执行记录' })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(15)
    .backgroundColor(AppTheme.surface)
    .borderRadius(AppTheme.radiusL)
    .animation({ curve: curves.springMotion(0.36, 0.84) })
  }

  @Builder
  envSheet() {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 3 }) {
          Text('环境模拟')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('拖动参数后，自动化规则会自动重新计算')
            .fontSize(12)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Stack() {
          Circle({ width: 38, height: 38 }).fill(AppTheme.primarySoft)
          AppIcon({ name: 'sliders', iconSize: 20, color: AppTheme.primary })
        }
      }
      .width('100%')
      .padding({ top: 4, bottom: 6 })

      EnvSliderRow({
        label: '温度', unit: '℃', value: this.env.temperature,
        minValue: EnvReader.rangeOf(EnvKey.TEMPERATURE).min,
        maxValue: EnvReader.rangeOf(EnvKey.TEMPERATURE).max,
        stepValue: 0.1, digits: 1,
        onValue: (v: number) => {
          this.onEnvChange(EnvKey.TEMPERATURE, v);
        }
      })
      EnvSliderRow({
        label: '湿度', unit: '%', value: this.env.humidity,
        minValue: EnvReader.rangeOf(EnvKey.HUMIDITY).min,
        maxValue: EnvReader.rangeOf(EnvKey.HUMIDITY).max,
        stepValue: 1, digits: 0,
        onValue: (v: number) => {
          this.onEnvChange(EnvKey.HUMIDITY, v);
        }
      })
      EnvSliderRow({
        label: '光照', unit: 'lx', value: this.env.illuminance,
        minValue: EnvReader.rangeOf(EnvKey.ILLUMINANCE).min,
        maxValue: EnvReader.rangeOf(EnvKey.ILLUMINANCE).max,
        stepValue: 10, digits: 0,
        onValue: (v: number) => {
          this.onEnvChange(EnvKey.ILLUMINANCE, v);
        }
      })
      EnvSliderRow({
        label: '噪声', unit: 'dB', value: this.env.noise,
        minValue: EnvReader.rangeOf(EnvKey.NOISE).min,
        maxValue: EnvReader.rangeOf(EnvKey.NOISE).max,
        stepValue: 1, digits: 0,
        onValue: (v: number) => {
          this.onEnvChange(EnvKey.NOISE, v);
        }
      })

      Row({ space: 10 }) {
        Text('重新计算联动')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.primary)
          .layoutWeight(1)
          .height(44)
          .textAlign(TextAlign.Center)
          .backgroundColor(AppTheme.primarySoft)
          .borderRadius(16)
          .onClick(() => {
            TickRunner.tick();
            Ui.toast(this.getUIContext(), '已重新计算自动化');
          })
        Text('完成')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .layoutWeight(1)
          .height(44)
          .textAlign(TextAlign.Center)
          .backgroundColor(AppTheme.primary)
          .borderRadius(16)
          .onClick(() => {
            this.showEnv = false;
          })
      }
      .width('100%')
      .padding({ top: 4 })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 24 })
  }

  aboutToAppear(): void {
    this.seedTrend();
    setTimeout(() => {
      this.entered = true;
    }, 30);
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: 16 }) {
          if (this.searchMode) {
            Row({ space: 10 }) {
              Row({ space: 8 }) {
                AppIcon({ name: 'search', iconSize: 18, color: AppTheme.inkMuted })
                TextInput({ placeholder: '搜索设备或房间', text: this.keyword })
                  .layoutWeight(1)
                  .height(44)
                  .fontSize(14)
                  .backgroundColor(Color.Transparent)
                  .padding(0)
                  .onChange((value: string) => {
                    this.keyword = value;
                  })
              }
              .layoutWeight(1)
              .height(46)
              .padding({ left: 14, right: 14 })
              .backgroundColor(AppTheme.surface)
              .borderRadius(18)

              Text('取消')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppTheme.primary)
                .onClick(() => {
                  this.searchMode = false;
                  this.keyword = '';
                })
            }
            .width('100%')
          } else {
            Row() {
              Column({ space: 1 }) {
                Text(this.greeting())
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
                Text('我的家')
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ink)
                Row({ space: 5 }) {
                  Circle({ width: 5, height: 5 }).fill(AppTheme.success)
                  Text(`宿舍 A-302 · ${this.devices.length} 台设备`)
                    .fontSize(11)
                    .fontColor(AppTheme.inkMuted)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Row({ space: 8 }) {
                Stack() {
                  Circle({ width: 42, height: 42 }).fill(AppTheme.surface)
                  AppIcon({ name: 'search', iconSize: 20, color: AppTheme.ink, weight: 1.9 })
                }
                .width(42)
                .height(42)
                .shadow({ radius: 10, color: '#0C000000', offsetX: 0, offsetY: 4 })
                .onClick(() => {
                  this.searchMode = true;
                })

                Stack() {
                  Circle({ width: 42, height: 42 }).fill(AppTheme.surface)
                  AppIcon({ name: 'more', iconSize: 20, color: AppTheme.ink })
                }
                .width(42)
                .height(42)
                .shadow({ radius: 10, color: '#0C000000', offsetX: 0, offsetY: 4 })
                .rotate({ angle: this.showQuickPanel ? 90 : 0 })
                .animation({ curve: curves.springMotion(0.3, 0.72) })
                .onClick(() => {
                  this.showQuickPanel = !this.showQuickPanel;
                })
              }
            }
            .width('100%')
          }

          if (this.showQuickPanel) {
            Column({ space: 10 }) {
              Row() {
                Column({ space: 1 }) {
                  Text('全屋速控')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.ink)
                  Text('点击设备组即可批量切换')
                    .fontSize(10)
                    .fontColor(AppTheme.inkMuted)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('控制中心')
                  .fontSize(9)
                  .fontColor(AppTheme.primary)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .backgroundColor(AppTheme.primarySoft)
                  .borderRadius(9)
              }
              .width('100%')

              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                Column() {
                  this.groupTile('light', '灯光组', 'sun', AppTheme.primarySoft, AppTheme.primary)
                }
                .width('48.5%')
                Column() {
                  this.groupTile('ac', '空调', 'wind', AppTheme.blueSoft, AppTheme.blue)
                }
                .width('48.5%')
                .margin({ bottom: 8 })
                Column() {
                  this.groupTile('fan', '风扇', 'fan', AppTheme.successSoft, AppTheme.success)
                }
                .width('48.5%')
                Column() {
                  this.groupTile('curtain', '窗帘', 'curtain', AppTheme.violetSoft, AppTheme.violet)
                }
                .width('48.5%')
              }
              .width('100%')
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#EFFFFEFC')
            .backgroundBlurStyle(BlurStyle.Thin)
            .borderRadius(AppTheme.radiusL)
            .shadow({ radius: 14, color: '#0A000000', offsetX: 0, offsetY: 6 })
          }

          // 环境概览：大号温度作为视觉锚点，其余三项保持低噪声
          Stack({ alignContent: Alignment.TopStart }) {
            Circle({ width: 220, height: 220 })
              .fill('#12FFFFFF')
              .offset({ x: 230, y: -100 })
              .hitTestBehavior(HitTestMode.None)
            Circle({ width: 120, height: 120 })
              .fill('#0EFFFFFF')
              .offset({ x: -56, y: 150 })
              .hitTestBehavior(HitTestMode.None)

            Column({ space: 14 }) {
              Row() {
                Row({ space: 7 }) {
                  Circle({ width: 6, height: 6 }).fill(Color.White)
                  Text('室内环境')
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#EFFFFFFF')
                }
                Blank()
                Row({ space: 4 }) {
                  AppIcon({ name: 'spark', iconSize: 14, color: '#FFFFFF' })
                  Text(this.comfortLabel())
                    .fontSize(11)
                    .fontColor(Color.White)
                }
                .padding({ left: 9, right: 9, top: 5, bottom: 5 })
                .backgroundColor('#22FFFFFF')
                .borderRadius(12)
              }
              .width('100%')

              Row() {
                Column({ space: 2 }) {
                  Row() {
                    Text(Fmt.num(this.env.temperature, 1))
                      .fontSize(58)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Color.White)
                    Text('℃')
                      .fontSize(18)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#DFFFFFFF')
                      .margin({ left: 2, top: 9 })
                  }
                  .alignItems(VerticalAlign.Top)
                  Text('宿舍 A-302')
                    .fontSize(12)
                    .fontColor('#CFFFFFFF')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Column({ space: 7 }) {
                  HeroMetric({ icon: 'drop', value: `${Fmt.num(this.env.humidity, 0)}%`, label: '湿度' })
                  HeroMetric({ icon: 'sun', value: `${Fmt.num(this.env.illuminance, 0)} lx`, label: '光照' })
                  HeroMetric({ icon: 'wind', value: `${Fmt.num(this.env.noise, 0)} dB`, label: '噪声' })
                }
                .width(118)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              Row() {
                Text(`${this.runningCount()} 台设备运行中`)
                  .fontSize(11)
                  .fontColor('#DFFFFFFF')
                Blank()
                Row({ space: 4 }) {
                  Text('环境模拟')
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Color.White)
                  AppIcon({ name: 'chevron', iconSize: 13, color: '#FFFFFF' })
                }
                .padding({ left: 10, right: 8, top: 7, bottom: 7 })
                .backgroundColor('#22FFFFFF')
                .borderRadius(14)
                .onClick(() => {
                  this.showEnv = true;
                })
              }
              .width('100%')
            }
            .width('100%')
          }
          .width('100%')
          .height(224)
          .padding(20)
          .linearGradient({
            angle: 138,
            colors: [['#FF8A37', 0.0], ['#FF4D00', 1.0]]
          })
          .borderRadius(AppTheme.radiusXL)
          .clip(true)
          .shadow({ radius: 24, color: '#28FF6A1A', offsetX: 0, offsetY: 12 })
          .opacity(this.entered ? 1 : 0)
          .translate({ y: this.entered ? 0 : 14 })
          .animation({ duration: 420, curve: Curve.EaseOut })

          this.statusCard()

          Row() {
            Text('快捷场景')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
            Blank()
            Text(`${this.scenes.length} 个场景`)
              .fontSize(11)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          Scroll() {
            Row({ space: 10 }) {
              ForEach(this.scenes, (scene: SceneProfile, index: number) => {
                this.sceneCard(scene, index)
              }, (scene: SceneProfile) => `${scene.id}-${this.activeSceneId}`)
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)

          Column({ space: 12 }) {
            Row() {
              Column({ space: 1 }) {
                Text('温度走势')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ink)
                Text('最近 12 次环境采样')
                  .fontSize(10)
                  .fontColor(AppTheme.inkMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text(this.trendDelta())
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.trendDelta().startsWith('-') ? AppTheme.success : AppTheme.primary)
                .padding({ left: 9, right: 9, top: 5, bottom: 5 })
                .backgroundColor(this.trendDelta().startsWith('-') ? AppTheme.successSoft : AppTheme.primarySoft)
                .borderRadius(12)
            }
            .width('100%')

            Row() {
              ForEach(this.trend, (value: number, index: number) => {
                Column()
                  .width(11)
                  .height(this.barHeight(value))
                  .borderRadius(6)
                  .backgroundColor(this.isPeak(index) ? AppTheme.primary : '#FFD8C0')
                  .animation({ curve: curves.springMotion(0.34, 0.82) })
              }, (value: number, index: number) => `${index}-${value}`)
            }
            .width('100%')
            .height(64)
            .alignItems(VerticalAlign.Bottom)
            .justifyContent(FlexAlign.SpaceBetween)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.surface)
          .borderRadius(AppTheme.radiusL)

          if (this.lastPlan.length > 0) {
            Row({ space: 11 }) {
              Stack() {
                Circle({ width: 40, height: 40 })
                  .fill(this.conflictTip.length > 0 ? AppTheme.warningSoft : AppTheme.successSoft)
                AppIcon({
                  name: this.conflictTip.length > 0 ? 'smart' : 'check',
                  iconSize: 19,
                  color: this.conflictTip.length > 0 ? AppTheme.warning : AppTheme.success,
                  weight: 2
                })
              }
              .width(40)
              .height(40)

              Column({ space: 3 }) {
                Text(this.conflictTip.length > 0 ? '联动提示' : '刚刚完成')
                  .fontSize(10)
                  .fontColor(AppTheme.inkMuted)
                Text(this.lastPlan)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(AppTheme.ink)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
            .padding(13)
            .backgroundColor(AppTheme.surface)
            .borderRadius(AppTheme.radiusM)
          }

          Row({ space: 10 }) {
            this.quickAction('sliders', '模拟环境', '#EDF3FF', () => {
              this.showEnv = true;
            })
            this.quickAction('wind', '一键通风', AppTheme.successSoft, () => {
              this.ventilate();
            })
            this.quickAction('power', '全屋关闭', AppTheme.primarySoft, () => {
              this.allOff();
            })
          }
          .width('100%')
          .padding({ top: 13, bottom: 13 })
          .backgroundColor(AppTheme.surface)
          .borderRadius(AppTheme.radiusM)

          Row() {
            Text('我的设备')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
            Text(`  ${this.filtered().length}`)
              .fontSize(12)
              .fontColor(AppTheme.inkMuted)
            Blank()
            Text(this.keyword.length > 0 ? `搜索“${this.keyword}”` : '宿舍 A-302')
              .fontSize(11)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .padding({ left: 2, right: 2, top: 2 })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(this.filtered(), (dev: Device) => {
              Column() {
                DeviceTile({
                  device: dev,
                  onToggle: (id: string) => {
                    this.togglePower(id);
                  },
                  onOpen: (id: string) => {
                    this.sheetId = id;
                    this.showSheet = true;
                  }
                })
              }
              .width('48.6%')
              .margin({ bottom: 10 })
            }, (dev: Device) => `${dev.id}-${dev.power}-${dev.updatedAt}`)
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: AppTheme.pagePadding, right: AppTheme.pagePadding, top: 8, bottom: 108 })
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .bindSheet($$this.showSheet, this.deviceSheet(this.find(this.sheetId) ?? Defaults.devices()[0]), {
        height: 570,
        dragBar: true,
        backgroundColor: AppTheme.surface,
        showClose: false
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.bg)
    .bindSheet($$this.showEnv, this.envSheet(), {
      height: 560,
      dragBar: true,
      backgroundColor: AppTheme.surface,
      showClose: false
    })
  }
}

/** 概览卡里的一格指标。做成独立组件，确保环境值变化时刷新。 */
@Component
struct HeroMetric {
  @Prop icon: string = '';
  @Prop value: string = '';
  @Prop label: string = '';

  build() {
    Row({ space: 6 }) {
      AppIcon({ name: this.icon, iconSize: 14, color: '#DFFFFFFF', weight: 1.7 })
      Column({ space: 0 }) {
        Text(this.value)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
        Text(this.label)
          .fontSize(9)
          .fontColor('#AFFFFFFF')
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }
}

@Component
struct StatusMetric {
  @Prop value: string = '0';
  @Prop label: string = '';

  build() {
    Column({ space: 1 }) {
      Text(this.value)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.ink)
      Text(this.label)
        .fontSize(8)
        .fontColor(AppTheme.inkMuted)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }
}
