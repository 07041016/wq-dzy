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
  @State entered: boolean = false;

  aboutToAppear(): void {
    setTimeout(() => {
      this.entered = true;
    }, 30);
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
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ink)
          Text('一键切换整个宿舍的氛围')
            .fontSize(12)
            .fontColor(AppTheme.inkMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 5 }) {
          AppIcon({ name: 'plus', iconSize: 15, color: AppTheme.primary, weight: 2 })
          Text('另存当前')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.primary)
        }
        .padding({ left: 12, right: 14, top: 9, bottom: 9 })
        .backgroundColor(AppTheme.primarySoft)
        .borderRadius(17)
        .onClick(() => {
          this.saveCurrent();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 14 })

      Scroll() {
        Column({ space: 14 }) {
          Stack({ alignContent: Alignment.TopStart }) {
            Circle({ width: 220, height: 220 })
              .fill('#10FFFFFF')
              .offset({ x: 245, y: -105 })
              .hitTestBehavior(HitTestMode.None)
            Circle({ width: 92, height: 92 })
              .fill('#0FFFFFFF')
              .offset({ x: -26, y: 132 })
              .hitTestBehavior(HitTestMode.None)

            Column({ space: 15 }) {
              Row() {
                Row({ space: 6 }) {
                  AppIcon({ name: 'spark', iconSize: 16, color: '#4C2B00' })
                  Text('智能建议')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#4C2B00')
                }
                .padding({ left: 9, right: 9, top: 5, bottom: 5 })
                .backgroundColor('#35FFFFFF')
                .borderRadius(12)
                Blank()
                Text(`当前 ${Fmt.num(this.env.temperature, 1)}℃`)
                  .fontSize(11)
                  .fontColor('#9B5E20')
              }
              .width('100%')

              Column({ space: 5 }) {
                Text('此刻建议')
                  .fontSize(12)
                  .fontColor('#A96B2B')
                Text(this.suggestionTitle())
                  .fontSize(23)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#2D1B0A')
                  .maxLines(2)
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')

              Row() {
                Text('立即执行')
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                  .padding({ left: 16, right: 16, top: 9, bottom: 9 })
                  .backgroundColor('#2C1C0D')
                  .borderRadius(15)
                  .onClick(() => {
                    this.applySuggestion();
                  })
                Blank()
                Text('根据亮度与温度推荐')
                  .fontSize(10)
                  .fontColor('#A96B2B')
              }
              .width('100%')
            }
            .width('100%')
          }
          .width('100%')
          .height(190)
          .padding(18)
          .linearGradient({
            angle: 138,
            colors: [['#FFE7B2', 0.0], ['#FFC879', 1.0]]
          })
          .borderRadius(AppTheme.radiusXL)
          .clip(true)
          .shadow({ radius: 20, color: '#20DFA93F', offsetX: 0, offsetY: 9 })
          .opacity(this.entered ? 1 : 0)
          .translate({ y: this.entered ? 0 : 14 })
          .animation({ duration: 400, curve: Curve.EaseOut })

          Row() {
            Text('全部场景')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ink)
            Text(`  ${this.scenes.length}`)
              .fontSize(11)
              .fontColor(AppTheme.inkMuted)
            Blank()
            if (this.activeSceneId.length > 0) {
              Row({ space: 4 }) {
                Circle({ width: 5, height: 5 }).fill(AppTheme.success)
                Text('场景已生效')
                  .fontSize(10)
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
              .width('48.6%')
              .margin({ bottom: 10 })
            }, (scene: SceneProfile) => `${scene.id}-${this.activeSceneId}`)
          }
          .width('100%')

          Row({ space: 10 }) {
            Stack() {
              Circle({ width: 40, height: 40 }).fill(AppTheme.blueSoft)
              AppIcon({ name: 'clock', iconSize: 20, color: AppTheme.blue })
            }
            .width(40)
            .height(40)
            Column({ space: 3 }) {
              Text('场景会保存环境与设备快照')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppTheme.ink)
              Text('另存当前后，可随时恢复此刻的完整状态')
                .fontSize(10)
                .fontColor(AppTheme.inkMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(AppTheme.surface)
          .borderRadius(AppTheme.radiusM)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 108 })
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
struct SceneTile {
  @Prop scene: SceneProfile;
  @Prop index: number = 0;
  @Prop active: boolean = false;
  @State pressed: boolean = false;
  onApply: () => void = () => {
  };

  private gradientStart(): string {
    const starts: string[] = ['#FFE4C4', '#E9E2FF', '#DDF5EC', '#DFEBFF', '#FFE8E0'];
    return starts[this.index % starts.length];
  }

  private gradientEnd(): string {
    const ends: string[] = ['#FFB980', '#B8A8FF', '#8AD9C7', '#9BC3FF', '#FFB4A2'];
    return ends[this.index % ends.length];
  }

  private ink(): string {
    const colors: string[] = ['#A94D0C', '#5D45C6', '#116F61', '#285FA7', '#A74432'];
    return colors[this.index % colors.length];
  }

  private icon(): string {
    const icons: string[] = ['sun', 'moon', 'away', 'wind', 'spark'];
    return icons[this.index % icons.length];
  }

  private subInk(): string {
    const colors: string[] = ['#9A5A2D', '#6754B8', '#317C6C', '#456E9B', '#945849'];
    return colors[this.index % colors.length];
  }

  private running(): number {
    return this.scene.devices.filter((d: Device) => d.power).length;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Circle({ width: 120, height: 120 })
        .fill('#24FFFFFF')
        .offset({ x: 118, y: -48 })
        .hitTestBehavior(HitTestMode.None)
      Circle({ width: 66, height: 66 })
        .fill('#18FFFFFF')
        .offset({ x: -22, y: 126 })
        .hitTestBehavior(HitTestMode.None)

      Column({ space: 12 }) {
        Row() {
          Stack() {
            Circle({ width: 42, height: 42 }).fill('#2CFFFFFF')
            AppIcon({ name: this.icon(), iconSize: 22, color: this.ink(), weight: 1.9 })
          }
          .width(42)
          .height(42)
          Blank()
          if (this.active) {
            Row({ space: 4 }) {
              Circle({ width: 5, height: 5 }).fill(this.ink())
              Text('生效中')
                .fontSize(9)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.ink())
            }
            .padding({ left: 8, right: 8, top: 5, bottom: 5 })
            .backgroundColor('#38FFFFFF')
            .borderRadius(11)
          } else {
            Stack() {
              Circle({ width: 28, height: 28 }).fill('#2CFFFFFF')
              AppIcon({ name: 'chevron', iconSize: 14, color: this.ink(), weight: 2 })
            }
          }
        }
        .width('100%')

        Blank()

        Column({ space: 4 }) {
          Text(this.scene.name)
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor('#342315')
            .maxLines(1)
          Text(`${Fmt.num(this.scene.env.temperature, 0)}℃ · ${Fmt.num(this.scene.env.humidity, 0)}% · ${this.running()} 台运行`)
            .fontSize(10)
            .fontColor(this.subInk())
            .maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height(170)
    .padding(14)
    .linearGradient({
      angle: 145,
      colors: [[this.gradientStart(), 0.0], [this.gradientEnd(), 1.0]]
    })
    .borderRadius(AppTheme.radiusL)
    .clip(true)
    .scale({ x: this.pressed ? 0.97 : 1, y: this.pressed ? 0.97 : 1 })
    .animation({ curve: curves.springMotion(0.28, 0.72) })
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
