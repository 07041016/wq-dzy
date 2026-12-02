import { Device, EnvSnapshot, SceneProfile } from '../model/Types';
import { DeviceReader, Fmt } from '../model/Readers';
import { Defaults } from '../model/Defaults';
import { EnvStore } from '../viewmodel/EnvStore';
import { TickRunner } from '../viewmodel/TickRunner';
import { Boot } from '../viewmodel/Boot';
import { RuleRepository } from '../store/RuleRepository';
import { AppIcon } from '../common/AppIcon';
import { AppTheme } from '../common/AppTheme';
import { Ui } from '../common/Ui';
import { util } from '@kit.ArkTS';
import { curves } from '@kit.ArkUI';

/**
 * 场景页：大尺寸氛围卡、环境说明与一键执行。
 * 每个预置场景现在拥有不同的真实设备状态，不再只是同一份设备快照换名字。
 */
@Component
export struct ScenePage {
  @StorageProp('sceneList') scenes: SceneProfile[] = Defaults.scenes();
  @StorageLink('activeSceneId') activeSceneId: string = '';
  @StorageLink('envSnapshot') env: EnvSnapshot = Defaults.env();
  @StorageLink('deviceList') devices: Device[] = Defaults.devices();
  @StorageProp('fontScale') fontScale: number = 1;

  private contentBottom(): number {
    return this.fontScale > 1.5 ? 140 : 108;
  }

  private tileWidth(): string {
    return this.fontScale > 1.5 ? '100%' : '48.6%';
  }

  private apply(scene: SceneProfile): void {
    const env: EnvSnapshot = {
      temperature: scene.env.temperature,
      humidity: scene.env.humidity,
      illuminance: scene.env.illuminance,
      noise: scene.env.noise,
      updatedAt: Date.now()
    };
    this.env = env;
    EnvStore.publish(env);
    const list: Device[] = DeviceReader.cloneAll(scene.devices);
    this.devices = list;
    RuleRepository.saveDevices(list);
    this.activeSceneId = scene.id;
    Ui.toast(this.getUIContext(), `「${scene.name}」已执行`);
    TickRunner.tick();
  }

  private saveCurrent(): void {
    const list: SceneProfile[] = this.scenes.slice();
    const scene: SceneProfile = {
      id: `S-${util.generateRandomUUID(false).substring(0, 6)}`,
      name: `自定义 ${list.length + 1}`,
      env: this.env,
      devices: DeviceReader.cloneAll(this.devices),
      createdAt: Date.now()
    };
    list.push(scene);
    Boot.saveScenes(list);
    Ui.toast(this.getUIContext(), '当前环境与设备已保存为场景');
  }

  private suggestedIndex(): number {
    if (this.env.illuminance <= 100) {
      return 1;
    }
    if (this.env.temperature >= 28) {
      return 0;
    }
    return 2;
  }

  private suggestionTitle(): string {
    if (this.env.illuminance <= 100) {
      return '光线偏暗，适合切换到夜读';
    }
    if (this.env.temperature >= 28) {
      return '宿舍偏热，试试安静午休';
    }
    return '环境舒适，离舍时别忘了节能';
  }

  private applySuggestion(): void {
    if (this.scenes.length === 0) {
      return;
    }
    const index: number = this.suggestedIndex();
    const safeIndex: number = index < this.scenes.length ? index : 0;
    this.apply(this.scenes[safeIndex]);
  }

  @Builder
  sceneTile(scene: SceneProfile, index: number) {
    SceneTile({
      scene: scene,
      index: index,
      active: this.activeSceneId === scene.id,
      onApply: () => {
        this.apply(scene);
      }
    })
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('场景')
            .fontSize(AppTheme.fontTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('一键切换整个宿舍的氛围')
            .fontSize(AppTheme.fontCaption)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 5 }) {
          AppIcon({ name: 'plus', iconSize: 15, color: AppTheme.primary, weight: 2 })
          Text('另存当前')
            .fontSize(AppTheme.fontCaption)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.primary)
        }
        .padding({ left: 12, right: 14, top: 9, bottom: 9 })
        .height(44)
        .backgroundColor(AppTheme.primarySoft)
        .borderRadius(AppTheme.radiusButton)
        .accessibilityText('另存当前场景')
        .onClick(() => {
          this.saveCurrent();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 12 }) {
            Row() {
              Row({ space: 6 }) {
                AppIcon({ name: 'spark', iconSize: 16, color: AppTheme.primary })
                Text('智能建议')
                  .fontSize(13)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.primary)
              }
              Blank()
              Text(`当前 ${Fmt.num(this.env.temperature, 1)}℃`)
                .fontSize(12)
                .fontColor(AppTheme.inkMuted)
            }
            .width('100%')

            Text(this.suggestionTitle())
              .fontSize(20)
              .fontWeight(AppTheme.weightTitle)
              .fontColor(AppTheme.ink)
              .maxLines(2)
              .width('100%')

            if (this.fontScale > 1.5) {
              Column({ space: 8 }) {
                Text('立即执行')
                  .fontSize(14)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.onPrimary)
                  .height(44)
                  .padding({ left: 18, right: 18 })
                  .textAlign(TextAlign.Center)
                  .backgroundColor(AppTheme.primary)
                  .borderRadius(22)
                  .accessibilityText('立即执行智能推荐场景')
                  .onClick(() => {
                    this.applySuggestion();
                  })
                Text('根据亮度与温度推荐')
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            } else {
              Row() {
                Text('立即执行')
                  .fontSize(14)
                  .fontWeight(AppTheme.weightTitle)
                  .fontColor(AppTheme.onPrimary)
                  .height(44)
                  .padding({ left: 18, right: 18 })
                  .textAlign(TextAlign.Center)
                  .backgroundColor(AppTheme.primary)
                  .borderRadius(22)
                  .accessibilityText('立即执行智能推荐场景')
                  .onClick(() => {
                    this.applySuggestion();
                  })
                Blank()
                Text('根据亮度与温度推荐')
                  .fontSize(12)
                  .fontColor(AppTheme.inkMuted)
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.primarySoft)
          .border({ width: 0.8, color: AppTheme.primaryContainer })
          .borderRadius(AppTheme.radiusSheet)
          .shadow(AppTheme.cardShadow())

          Row() {
            Text('全部场景')
              .fontSize(AppTheme.fontTitle)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
            Text(`  ${this.scenes.length}`)
              .fontSize(AppTheme.fontCaption)
              .fontColor(AppTheme.inkMuted)
            Blank()
            if (this.activeSceneId.length > 0) {
              Row({ space: 4 }) {
                Circle({ width: 5, height: 5 }).foregroundColor(AppTheme.success)
                Text('场景已生效')
                  .fontSize(AppTheme.fontCaption)
                  .fontColor(AppTheme.success)
              }
            }
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(this.scenes, (scene: SceneProfile, index: number) => {
              Column() {
                this.sceneTile(scene, index)
              }
              .width(this.tileWidth())
              .margin({ bottom: 10 })
            }, (scene: SceneProfile) => scene.id)
          }
          .width('100%')

          Row({ space: 10 }) {
            Stack() {
              Circle({ width: 40, height: 40 }).foregroundColor(AppTheme.blueSoft)
              AppIcon({ name: 'clock', iconSize: 20, color: AppTheme.blue })
            }
            .width(40)
            .height(40)
            Column({ space: 3 }) {
              Text('场景会保存环境与设备快照')
                .fontSize(AppTheme.fontBody)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppTheme.ink)
              Text('另存当前后，可随时恢复此刻的完整状态')
                .fontSize(AppTheme.fontCaption)
                .fontColor(AppTheme.inkMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(AppTheme.surface)
          .borderRadius(AppTheme.radiusCard)
          .shadow(AppTheme.cardShadow())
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
struct SceneTile {
  @Prop scene: SceneProfile;
  @Prop index: number = 0;
  @Prop active: boolean = false;
  @State pressed: boolean = false;
  onApply: () => void = () => {
  };

  private ink(): ResourceColor {
    if (this.index % 3 === 1) {
      return AppTheme.acInk;
    }
    if (this.index % 3 === 2) {
      return AppTheme.curtainInk;
    }
    return AppTheme.lightInk;
  }

  private tint(): ResourceColor {
    if (this.index % 3 === 1) {
      return AppTheme.sceneMoonTint;
    }
    if (this.index % 3 === 2) {
      return AppTheme.sceneAwayTint;
    }
    return AppTheme.sceneSunTint;
  }

  private icon(): string {
    const icons: string[] = ['sun', 'moon', 'away', 'wind', 'spark'];
    return icons[this.index % icons.length];
  }

  private subInk(): ResourceColor {
    return AppTheme.primaryDeep;
  }

  private running(): number {
    return this.scene.devices.filter((d: Device) => d.power).length;
  }

  private actionSummary(): string {
    const light: number = this.scene.devices.filter((d: Device) =>
      d.kind === 'light' && d.power).length;
    const ac: Device | undefined = this.scene.devices.find((d: Device) => d.kind === 'ac');
    const curtain: Device | undefined = this.scene.devices.find((d: Device) => d.kind === 'curtain');
    const air: string = ac !== undefined && ac.power
      ? `空调 ${Fmt.num(ac.props['temperature'], 0)}℃`
      : '空调关闭';
    const shade: string = curtain !== undefined && curtain.props['position'] > 0
      ? `窗帘 ${Fmt.num(curtain.props['position'], 0)}%`
      : '窗帘收起';
    return `${light > 0 ? '灯光开启' : '灯光关闭'} · ${air} · ${shade}`;
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Stack({ alignContent: Alignment.Center }) {
          Circle({ width: 38, height: 38 }).foregroundColor(AppTheme.surface)
          AppIcon({ name: this.icon(), iconSize: 20, color: this.ink(), weight: 1.9 })
        }
        .width(38)
        .height(38)
        Blank()
        if (this.active) {
          Text('生效中')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.ink())
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(AppTheme.surface)
            .borderRadius(10)
        } else {
          AppIcon({ name: 'chevron', iconSize: 15, color: AppTheme.inkMuted, weight: 2 })
        }
      }
      .width('100%')

      Column({ space: 3 }) {
        Text(this.scene.name)
          .fontSize(20)
          .fontWeight(AppTheme.weightTitle)
          .fontColor(AppTheme.ink)
          .maxLines(1)
        Text(`${Fmt.num(this.scene.env.temperature, 0)}℃ · ${Fmt.num(this.scene.env.humidity, 0)}% · ${this.running()} 台运行`)
          .fontSize(12)
          .fontColor(this.subInk())
          .maxLines(2)
        Text(this.actionSummary())
          .fontSize(12)
          .fontColor(AppTheme.inkMuted)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
    .width('100%')
    .constraintSize({ minHeight: 152 })
    .padding(14)
    .linearGradient({
      angle: 145,
      colors: [[this.tint(), 0.0], [AppTheme.surface, 1.0]]
    })
    .borderRadius(AppTheme.radiusCard)
    .border({
      width: 0.8,
      color: this.active ? this.ink() : AppTheme.line
    })
    .shadow(AppTheme.cardShadow())
    .scale({ x: this.pressed ? 0.97 : 1, y: this.pressed ? 0.97 : 1 })
    .animation({ curve: curves.springMotion(0.28, 0.72) })
    .accessibilityText(`执行${this.scene.name}场景`)
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      this.onApply();
    })
  }
}
