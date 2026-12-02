import { ChipItem, Device, EnvKey, EnvSnapshot, ExecutionPlan, SceneProfile } from '../model/Types';
import { DeviceReader, EnvReader, Fmt } from '../model/Readers';
import { Defaults } from '../model/Defaults';
import { EnvStore } from '../viewmodel/EnvStore';
import { TickRunner } from '../viewmodel/TickRunner';
import { RuleRepository } from '../store/RuleRepository';
import { EnvSliderRow } from '../components/EnvSliderRow';
import { DeviceTile } from '../components/DeviceTile';
import { DeviceIcon } from '../components/DeviceIcon';
import { AppSwitch } from '../components/AppSwitch';
import { ChipRow } from '../components/ChipRow';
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
  @StorageProp('fontScale') fontScale: number = 1;
  @State sheetId: string = '';
  @State showSheet: boolean = false;
  @State showEnv: boolean = false;
  @State searchMode: boolean = false;
  @State keyword: string = '';
  @State selectedRoom: string = '全部';
  @State trend: number[] = [];
  @State pressedSceneId: string = '';
  @State linkedPulse: boolean = false;
  @State pulseTargets: string[] = [];
  private pendingTick: number = -1;
  private pulseTimer: number = -1;

  private showLinkedPulse(plan: ExecutionPlan | undefined): void {
    const targets: string[] = [];
    if (plan !== undefined) {
      for (let i = 0; i < plan.steps.length; i++) {
        const step = plan.steps[i];
        for (let j = 0; j < step.actions.length; j++) {
          const id: string = step.actions[j].deviceId;
          if (targets.indexOf(id) < 0) {
            targets.push(id);
          }
        }
      }
    }
    this.pulseTargets = targets;
    this.linkedPulse = targets.length > 0;
    if (this.pulseTimer !== -1) {
      clearTimeout(this.pulseTimer);
    }
    this.pulseTimer = setTimeout(() => {
      this.pulseTimer = -1;
      this.linkedPulse = false;
      this.pulseTargets = [];
    }, 1100);
  }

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
      TickRunner.tick().then((plan: ExecutionPlan | undefined) => {
        this.showLinkedPulse(plan);
      });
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
    return this.devices.filter((d: Device) => {
      if (d.kind !== kind) {
        return false;
      }
      if (kind === 'curtain') {
        return d.props['position'] > 0;
      }
      return d.power;
    }).length > 0;
  }

  private contentBottom(): number {
    return this.fontScale > 1.5 ? 148 : 110;
  }

  private sceneCardWidth(): number {
    return this.fontScale > 1.5 ? 156 : 112;
  }

  private groupSummary(kind: string): string {
    const members: Device[] = this.devices.filter((d: Device) => d.kind === kind);
    const on: number = members.filter((d: Device) => {
      if (kind === 'curtain') {
        return d.props['position'] > 0;
      }
      return d.power;
    }).length;
    return this.fontScale > 1.5 ? `${on}/${members.length}` : `${on}/${members.length} 开启`;
  }

  private groupName(kind: string): string {
    if (kind === 'light') {
      return '灯光组';
    }
    if (kind === 'ac') {
      return '空调';
    }
    if (kind === 'fan') {
      return '风扇';
    }
    return '窗帘';
  }

  private groupIcon(kind: string): string {
    if (kind === 'light') {
      return 'sun';
    }
    if (kind === 'ac' || kind === 'fan') {
      return 'wind';
    }
    return 'curtain';
  }

  private toggleGroup(kind: string, next: boolean): void {
    const list: Device[] = DeviceReader.cloneAll(this.devices);
    for (let i = 0; i < list.length; i++) {
      if (list[i].kind !== kind) {
        continue;
      }
      list[i].power = next;
      if (kind === 'curtain') {
        list[i].props['position'] = next ? 100 : 0;
      }
      list[i].updatedAt = Date.now();
    }
    this.activeSceneId = '';
    this.commit(list);
    if (kind === 'curtain') {
      Ui.toast(this.getUIContext(), next ? '全屋窗帘已展开' : '全屋窗帘已关闭');
    } else {
      Ui.toast(this.getUIContext(), next ? '全屋设备已开启' : '全屋设备已关闭');
    }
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
    const k: string = this.keyword.toLowerCase();
    return this.devices.filter((d: Device) => {
      const roomMatch: boolean = this.selectedRoom === '全部' || d.room === this.selectedRoom;
      if (!roomMatch) {
        return false;
      }
      if (k.length === 0) {
        return true;
      }
      return d.name.toLowerCase().indexOf(k) >= 0 || d.room.toLowerCase().indexOf(k) >= 0;
    });
  }

  private roomItems(): ChipItem[] {
    const items: ChipItem[] = [{ value: '全部', label: '全部' }];
    const seen: string[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      const room: string = this.devices[i].room;
      if (room.length > 0 && seen.indexOf(room) < 0) {
        seen.push(room);
        items.push({ value: room, label: room });
      }
    }
    return items;
  }

  private deviceCardKey(dev: Device): string {
    const visibleProps: string[] = ['brightness', 'temperature', 'speed', 'position'];
    let key: string = `${dev.id}:${dev.power ? '1' : '0'}`;
    for (let i = 0; i < visibleProps.length; i++) {
      const name: string = visibleProps[i];
      if (Object.keys(dev.props).indexOf(name) >= 0) {
        key += `:${name}=${dev.props[name]}`;
      }
    }
    return key;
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
    TickRunner.tick().then((plan: ExecutionPlan | undefined) => {
      this.showLinkedPulse(plan);
    });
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

  private sceneInk(index: number): ResourceColor {
    if (index % 3 === 1) {
      return AppTheme.acInk;
    }
    if (index % 3 === 2) {
      return AppTheme.curtainInk;
    }
    return AppTheme.lightInk;
  }

  private sceneSoft(index: number): ResourceColor {
    if (index % 3 === 1) {
      return AppTheme.sceneMoonTint;
    }
    if (index % 3 === 2) {
      return AppTheme.sceneAwayTint;
    }
    return AppTheme.sceneSunTint;
  }

  private sceneEnd(index: number): ResourceColor {
    if (index % 3 === 1) {
      return AppTheme.sceneMoonTint;
    }
    if (index % 3 === 2) {
      return AppTheme.sceneAwayTint;
    }
    return AppTheme.lightTint;
  }

  private groupTint(kind: string): ResourceColor {
    if (kind === 'light') {
      return AppTheme.lightTint;
    }
    if (kind === 'ac') {
      return AppTheme.acTint;
    }
    if (kind === 'fan') {
      return AppTheme.fanTint;
    }
    return AppTheme.curtainTint;
  }

  private groupInk(kind: string): ResourceColor {
    if (kind === 'light') {
      return AppTheme.lightInk;
    }
    if (kind === 'ac') {
      return AppTheme.acInk;
    }
    if (kind === 'fan') {
      return AppTheme.fanInk;
    }
    return AppTheme.curtainInk;
  }

  @Builder
  envMetric(icon: string, value: string, label: string) {
    Column({ space: 5 }) {
      Row({ space: 5 }) {
        AppIcon({ name: icon, iconSize: 15, color: AppTheme.onHero, weight: 1.8 })
        Text(value)
          .fontSize(16)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(AppTheme.onHero)
          .maxLines(1)
      }
      Text(label)
        .fontSize(12)
        .fontColor(AppTheme.onHeroMuted)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  environmentPanel() {
    Column({ space: 15 }) {
      Row() {
        Column({ space: 2 }) {
          Text('室内环境')
            .fontSize(16)
            .fontWeight(AppTheme.weightTitle)
            .fontColor(AppTheme.onHero)
          Text(`${this.comfortLabel()} · ${this.runningCount()} 台设备运行`)
            .fontSize(12)
            .fontColor(AppTheme.onHeroMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 4 }) {
          AppIcon({ name: 'sliders', iconSize: 15, color: AppTheme.onHero, weight: 1.8 })
          Text('调节')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.onHero)
        }
        .height(44)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#26FFFFFF')
        .border({ width: 0.8, color: '#35FFFFFF' })
        .borderRadius(22)
        .accessibilityText('调节环境参数')
        .onClick(() => {
          this.showEnv = true;
        })
      }
      .width('100%')

      if (this.fontScale > 1.5) {
        Column({ space: 14 }) {
          Row({ space: 12 }) {
            this.envMetric('gauge', `${Fmt.num(this.env.temperature, 1)}°`, '温度')
            this.envMetric('drop', `${Fmt.num(this.env.humidity, 0)}%`, '湿度')
          }
          .width('100%')
          Row({ space: 12 }) {
            this.envMetric('sun', `${Fmt.num(this.env.illuminance, 0)} lx`, '光照')
            this.envMetric('wind', `${Fmt.num(this.env.noise, 0)} dB`, '噪声')
          }
          .width('100%')
        }
        .width('100%')
      } else {
        Row({ space: 8 }) {
          this.envMetric('gauge', `${Fmt.num(this.env.temperature, 1)}°`, '温度')
          this.envMetric('drop', `${Fmt.num(this.env.humidity, 0)}%`, '湿度')
          this.envMetric('sun', `${Fmt.num(this.env.illuminance, 0)} lx`, '光照')
          this.envMetric('wind', `${Fmt.num(this.env.noise, 0)} dB`, '噪声')
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(18)
    .linearGradient({
      angle: 138,
      colors: [[AppTheme.heroStart, 0.0], [AppTheme.heroEnd, 1.0]]
    })
    .borderRadius(AppTheme.radiusXL)
    .border({ width: 0.8, color: '#35FFFFFF' })
    .shadow(AppTheme.strongShadow())
  }

  @Builder
  sceneCard(scene: SceneProfile, index: number) {
    Column({ space: 10 }) {
      Row() {
        Stack() {
          Circle({ width: 36, height: 36 })
            .foregroundColor(AppTheme.surface)
          AppIcon({
            name: this.sceneIcon(index),
            iconSize: 19,
            color: this.sceneInk(index),
            weight: 1.8
          })
        }
        .width(36)
        .height(36)
        Blank()
        if (this.activeSceneId === scene.id) {
          Text('已启用')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.sceneInk(index))
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor(AppTheme.surface)
            .borderRadius(8)
        }
      }
      .width('100%')

      Column({ space: 2 }) {
        Text(scene.name)
          .fontSize(15)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(AppTheme.ink)
          .maxLines(1)
        Text(`${Fmt.num(scene.env.temperature, 0)}℃ · ${Fmt.num(scene.env.humidity, 0)}%`)
          .fontSize(12)
          .fontColor(AppTheme.inkMuted)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
    .width(this.sceneCardWidth())
    .constraintSize({ minHeight: 112 })
    .padding(12)
    .linearGradient({
      angle: 145,
      colors: [
        [this.sceneSoft(index), 0.0],
        [this.activeSceneId === scene.id ? this.sceneEnd(index) : AppTheme.surface, 1.0]
      ]
    })
    .borderRadius(AppTheme.radiusM)
    .border({
      width: 0.8,
      color: this.activeSceneId === scene.id ? this.sceneInk(index) : AppTheme.line
    })
    .shadow(this.activeSceneId === scene.id ? AppTheme.strongShadow() : AppTheme.cardShadow())
    .scale({ x: this.pressedSceneId === scene.id ? 0.97 : 1, y: this.pressedSceneId === scene.id ? 0.97 : 1 })
    .animation({ duration: AppTheme.durationFast, curve: AppTheme.motionCurve })
    .accessibilityText(`执行${scene.name}场景`)
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressedSceneId = scene.id;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressedSceneId = '';
      }
    })
    .onClick(() => {
      this.loadScene(scene);
    })
  }

  @Builder
  quickAction(icon: string, label: string, tint: ResourceColor, ink: ResourceColor, action: () => void) {
    Column({ space: 6 }) {
      Stack() {
        Circle({ width: 40, height: 40 }).foregroundColor(tint)
        AppIcon({ name: icon, iconSize: 20, color: ink, weight: 1.8 })
      }
      .width(40)
      .height(40)
      Text(label)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppTheme.inkSecondary)
    }
    .layoutWeight(1)
    .accessibilityText(label)
    .onClick(action)
  }

  @Builder
  groupTile(kind: string) {
    Row({ space: 8 }) {
      Stack({ alignContent: Alignment.Center }) {
        Circle({ width: 34, height: 34 })
          .foregroundColor(AppTheme.surface)
        AppIcon({
          name: this.groupIcon(kind),
          iconSize: 19,
          color: this.groupInk(kind),
          weight: 1.9,
          effectSeed: this.groupActive(kind) ? 1 : 0
        })
      }
      .width(34)
      .height(34)

      Column({ space: 2 }) {
        Text(this.groupName(kind))
          .fontSize(15)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(AppTheme.ink)
          .maxLines(1)
        Text(this.groupSummary(kind))
          .fontSize(12)
          .fontColor(AppTheme.inkMuted)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      AppSwitch({
        checked: this.groupActive(kind),
        compact: true,
        label: `${this.groupName(kind)}总开关`,
        onColor: this.groupInk(kind),
        onToggle: (next: boolean) => {
          this.toggleGroup(kind, next);
        }
      })
    }
    .width('49%')
    .constraintSize({ minHeight: 68 })
    .padding(10)
    .backgroundColor(this.groupTint(kind))
    .borderRadius(AppTheme.radiusM)
    .border({
      width: 0.8,
      color: this.groupActive(kind) ? this.groupInk(kind) : AppTheme.line
    })
    .margin({ bottom: 10 })
    .shadow(AppTheme.cardShadow())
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
            .fontSize(13)
            .fontColor(device.power ? AppTheme.success : AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ top: 4 })

      Stack() {
        Circle({ width: 116, height: 116 })
          .foregroundColor(device.power ? AppTheme.primaryContainer : AppTheme.surfaceMuted)
        Circle({ width: 92, height: 92 })
          .foregroundColor(device.power ? AppTheme.primary : AppTheme.surfaceSoft)
        AppIcon({
          name: 'power',
          iconSize: 36,
          color: device.power ? AppTheme.onPrimary : AppTheme.inkMuted,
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
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(device.power ? AppTheme.primary : AppTheme.inkMuted)
        if (device.power) {
          Circle({ width: 5, height: 5 }).foregroundColor(AppTheme.success)
        }
      }

      if (this.modeOptions(device.kind).length > 0) {
        Column({ space: 9 }) {
          Row() {
            Text('工作模式').fontSize(13).fontColor(AppTheme.inkSecondary)
            Blank()
            Text(this.modeName(device.kind, this.modeOf(device)))
              .fontSize(13)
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
        .fontSize(13)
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
        Circle({ width: 84, height: 84 }).foregroundColor(AppTheme.surfaceSoft)
        Progress({ value: this.comfortScore(), total: 100, type: ProgressType.Ring })
          .width(84)
          .height(84)
          .color(this.comfortScore() >= 75 ? AppTheme.success : AppTheme.warning)
          .style({ strokeWidth: 7 })
        Column({ space: 0 }) {
          Text(`${this.comfortScore()}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('舒适分')
            .fontSize(AppTheme.fontCaption)
            .fontColor(AppTheme.inkMuted)
        }
      }
      .width(84)
      .height(84)

      Column({ space: 9 }) {
        Row() {
          Column({ space: 2 }) {
            Text('今日环境状态')
              .fontSize(16)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
            Text(this.comfortLabel() + ' · 温湿光噪综合评分')
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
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
    .shadow(AppTheme.cardShadow())
    .animation({ curve: curves.springMotion(0.36, 0.84) })
  }

  @Builder
  trendCard() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 1 }) {
          Text('温度走势')
            .fontSize(AppTheme.fontBody)
            .fontWeight(AppTheme.weightTitle)
            .fontColor(AppTheme.ink)
          Text('最近 12 次环境采样')
            .fontSize(AppTheme.fontCaption)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Row({ space: 8 }) {
          Column({ space: 1 }) {
            Text('当前')
              .fontSize(AppTheme.fontCaption)
              .fontColor(AppTheme.inkMuted)
            Text(`${Fmt.num(this.env.temperature, 1)}℃`)
              .fontSize(20)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
          }
          .alignItems(HorizontalAlign.End)
          Text(this.trendDelta())
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.trendDelta().startsWith('-') ? AppTheme.success : AppTheme.primary)
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .backgroundColor(this.trendDelta().startsWith('-') ? AppTheme.successSoft : AppTheme.primarySoft)
            .borderRadius(10)
        }
        .alignItems(VerticalAlign.Bottom)
      }
      .width('100%')

      Row() {
        ForEach(this.trend, (value: number, index: number) => {
          Column()
            .width(11)
            .height(this.barHeight(value))
            .borderRadius(6)
            .backgroundColor(this.isPeak(index) ? AppTheme.primary : AppTheme.primaryContainer)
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
    .shadow(AppTheme.cardShadow())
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
            .fontSize(AppTheme.fontCaption)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Stack() {
          Circle({ width: 38, height: 38 }).foregroundColor(AppTheme.primarySoft)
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
          .borderRadius(AppTheme.radiusButton)
          .onClick(() => {
            TickRunner.tick();
            Ui.toast(this.getUIContext(), '已重新计算自动化');
          })
        Text('完成')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.onPrimary)
          .layoutWeight(1)
          .height(44)
          .textAlign(TextAlign.Center)
          .backgroundColor(AppTheme.primary)
          .borderRadius(AppTheme.radiusButton)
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
  }

  aboutToDisappear(): void {
    if (this.pendingTick !== -1) {
      clearTimeout(this.pendingTick);
      this.pendingTick = -1;
    }
    if (this.pulseTimer !== -1) {
      clearTimeout(this.pulseTimer);
      this.pulseTimer = -1;
    }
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
                .height(44)
                .width(44)
                .textAlign(TextAlign.Center)
                .accessibilityText('取消搜索')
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
                  .fontSize(AppTheme.fontCaption)
                  .fontColor(AppTheme.inkMuted)
                Text('我的家')
                  .fontSize(AppTheme.fontTitle)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.ink)
                Row({ space: 5 }) {
                  Circle({ width: 5, height: 5 }).foregroundColor(AppTheme.success)
                  Text(`宿舍 A-302 · ${this.devices.length} 台设备`)
                    .fontSize(AppTheme.fontCaption)
                    .fontColor(AppTheme.inkMuted)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Stack({ alignContent: Alignment.Center }) {
                Circle({ width: 44, height: 44 }).foregroundColor(AppTheme.surface)
                AppIcon({ name: 'search', iconSize: 19, color: AppTheme.ink, weight: 1.8 })
              }
              .width(44)
              .height(44)
              .border({ width: 0.8, color: AppTheme.line })
              .borderRadius(22)
              .accessibilityText('搜索设备')
              .onClick(() => {
                this.searchMode = true;
              })
            }
            .width('100%')
          }

          this.environmentPanel()

          Row() {
            Text('快捷场景')
              .fontSize(AppTheme.fontBody)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
            Blank()
            Text(`${this.scenes.length} 个场景`)
              .fontSize(AppTheme.fontCaption)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          Scroll() {
            Row({ space: 12 }) {
              ForEach(this.scenes, (scene: SceneProfile, index: number) => {
                this.sceneCard(scene, index)
              }, (scene: SceneProfile) => scene.id)
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)

          Row() {
            Column({ space: 2 }) {
              Text('全屋速控')
                .fontSize(AppTheme.fontBody)
                .fontWeight(AppTheme.weightTitle)
                .fontColor(AppTheme.ink)
              Text('每个分组都可直接控制，无需先选中')
                .fontSize(AppTheme.fontCaption)
                .fontColor(AppTheme.inkMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Text(`${this.runningCount()} 台运行`)
              .fontSize(AppTheme.fontCaption)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.primary)
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            this.groupTile('light')
            this.groupTile('ac')
            this.groupTile('fan')
            this.groupTile('curtain')
          }
          .width('100%')

          if (this.lastPlan.length > 0) {
            Row({ space: 11 }) {
              Stack() {
                Circle({ width: 40, height: 40 })
                  .foregroundColor(this.conflictTip.length > 0 ? AppTheme.warningSoft : AppTheme.successSoft)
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
                  .fontSize(13)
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
            .shadow(AppTheme.cardShadow())
          }

          Row({ space: 10 }) {
            this.quickAction('sliders', '模拟环境', AppTheme.acTint, AppTheme.acInk, () => {
              this.showEnv = true;
            })
            this.quickAction('wind', '一键通风', AppTheme.fanTint, AppTheme.fanInk, () => {
              this.ventilate();
            })
            this.quickAction('power', '关闭电器', AppTheme.dangerSoft, AppTheme.danger, () => {
              this.allOff();
            })
          }
          .width('100%')
          .padding({ top: 13, bottom: 13 })
          .backgroundColor(AppTheme.surface)
          .borderRadius(AppTheme.radiusM)
          .shadow(AppTheme.cardShadow())

          ChipRow({
            label: '房间',
            items: this.roomItems(),
            current: this.selectedRoom,
            onPick: (room: string) => {
              this.selectedRoom = room;
            }
          })

          Row() {
            Text('全部设备')
              .fontSize(AppTheme.fontBody)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
            Text(`  ${this.filtered().length}`)
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
            Blank()
            Text(this.selectedRoom === '全部' ? '宿舍 A-302' : this.selectedRoom)
              .fontSize(13)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .padding({ left: 2, right: 2, top: 2 })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(this.filtered(), (dev: Device) => {
              Column() {
                DeviceTile({
                  device: dev,
                  devicePower: dev.power,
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
              .padding(2)
              .backgroundColor(this.linkedPulse && this.pulseTargets.indexOf(dev.id) >= 0
                ? AppTheme.primarySoft : Color.Transparent)
              .border({
                width: this.linkedPulse && this.pulseTargets.indexOf(dev.id) >= 0 ? 1 : 0,
                color: this.linkedPulse && this.pulseTargets.indexOf(dev.id) >= 0
                  ? AppTheme.primaryContainer : Color.Transparent
              })
              .borderRadius(18)
              .shadow({
                radius: this.linkedPulse && this.pulseTargets.indexOf(dev.id) >= 0 ? 16 : 0,
                color: this.linkedPulse && this.pulseTargets.indexOf(dev.id) >= 0
                  ? AppTheme.primaryContainer : Color.Transparent,
                offsetX: 0,
                offsetY: 2
              })
              .animation({ duration: AppTheme.duration, curve: AppTheme.motionCurve })
            }, (dev: Device) => this.deviceCardKey(dev))
          }
          .width('100%')

          Row() {
            Text('环境洞察')
              .fontSize(AppTheme.fontBody)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
            Blank()
            Text('辅助信息')
              .fontSize(12)
              .fontColor(AppTheme.inkMuted)
          }
          .width('100%')
          .padding({ left: 2, right: 2, top: 8 })

          this.statusCard()
          this.trendCard()
        }
        .width('100%')
        .padding({ left: AppTheme.pagePadding, right: AppTheme.pagePadding, top: 8, bottom: this.contentBottom() })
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
    .backgroundColor(Color.Transparent)
    .bindSheet($$this.showEnv, this.envSheet(), {
      height: 560,
      dragBar: true,
      backgroundColor: AppTheme.surface,
      showClose: false
    })
  }
}

@Component
struct StatusMetric {
  @Prop value: string = '0';
  @Prop label: string = '';

  build() {
    Column({ space: 1 }) {
      Text(this.value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.ink)
      Text(this.label)
        .fontSize(13)
        .fontColor(AppTheme.inkMuted)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }
}
