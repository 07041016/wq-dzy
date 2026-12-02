# 栖舍 Qishe · 智能宿舍联动实验室

> 《鸿蒙高级应用开发工程师认证》期末大作业 · 主题三「联动实验室」
> 面向智能宿舍的「当……就……」自动化规则编排 App，用可交互环境数据代替真实传感器与执行器。
>
> - 仓库：<https://github.com/07041016/wq-dzy/tree/main>
> - 作者：马瑶函（20230313211）· 独立完成
> - 包名：`com.example.myhdzy`
> - 期末报告：[鸿蒙高级应用开发工程师认证-20230313211-马瑶函-期末大作业报告.docx](鸿蒙高级应用开发工程师认证-20230313211-马瑶函-期末大作业报告.docx)

## 一、作品说明

宿舍里最麻烦的不是开灯关灯，而是“什么情况下该自动做什么”这条规矩。栖舍把这条规矩从人的记忆里搬到可编辑的规则里：

- **家庭总览**：首页以室内环境主卡、快捷场景、全屋速控和设备状态为核心，舒适分与温度趋势下沉为辅助信息；
- **全屋速控**：按灯光、空调、风扇、窗帘分组批量切换设备；
- **房间筛选**：设备按起居区、休息区和阳台动态分组，支持全部或单区域查看；
- **设备控制**：点按设备卡进入控制面板，可调整电源、模式和连续参数；
- **环境模拟**：温度、湿度、光照、噪声四路滑块，代替真实传感器；
- **规则引擎**：每条规则由 1~2 个条件 + 1~3 个设备动作组成，按优先级求值、裁决、留痕；
- **冲突消解**：同一台设备的同一个属性只允许一条规则生效，被挤掉的规则写进日志的「冲突」；
- **执行日志**：按“顺序 1、顺序 2……”记录触发条件、设备变化与冲突，可筛选和清空；
- **场景中心**：午休 / 夜读 / 离舍三组预设，根据当前环境给出执行建议；
- **浅色与深色**：主题颜色全部使用资源 Token，跟随系统模式切换；
- **动态字号**：最高支持 2 倍系统字号，并在大字号下重排环境指标、场景卡和规则条件；
- **冷启动恢复**：关掉进程再打开，规则、设备状态、环境值、日志都还在。

## 二、功能清单

| 能力 | 说明 | 代码位置 |
| --- | --- | --- |
| 4 类 5 台设备 | 顶灯 / 床头灯（照明）、空调（温控）、风扇（通风）、窗帘（遮光），分布于起居区、休息区和阳台 | `model/Defaults.ets` |
| 4 路环境可调 | 温度 −10~45 ℃、湿度 0~100 %、光照 0~2000 lx、噪声 0~100 dB | `pages/HomePage.ets`、`components/EnvSliderRow.ets` |
| 6 条规则（3 条双条件） | R-94 夜间自习、R-88 高温通风、R-75 晨起透光、R-60 午休助眠、R-45 闷湿排风（默认停用）、R-30 离舍断电 | `model/Defaults.ets` |
| 首页总览 | 深青环境主卡、快捷场景、类别色全屋速控、房间筛选、设备卡与环境洞察 | `pages/HomePage.ets` |
| 设备控制 | 4 类设备卡与底部控制面板，支持开关、模式和连续参数 | `components/DeviceTile.ets`、`components/DeviceIcon.ets` |
| 规则新增与编辑 | 名称、优先级 1~99、冷却时间、条件组、动作组 | `pages/RuleListPage.ets`、`pages/RuleEditPage.ets` |
| 规则引擎 | 过滤 → 求值 → 排序 → 冲突消解 → 冷却判定 → 生成 seq | `engine/` |
| 冲突处理 | targetKey 占用 + priority 降序 + createdSeq 升序 | `engine/ConflictResolver.ets` |
| 执行日志 | RDB 一张表，ts 倒序索引，上限 500 行；支持成功/冲突/跳过筛选 | `pages/LogPage.ets`、`store/LogRepository.ets` |
| 持久化 | Preferences 四键（rules / devices / env / scenes）+ RDB 一表 | `store/` |
| 视觉与动效 | 静奢玻璃控制中心、浅色/深色资源、类别色设备识别、动态字号与柔光玻璃底栏 | `pages/Index.ets`、`common/AppTheme.ets`、`common/AppIcon.ets` |
| 单元测试 | Hypium 10 条业务用例：正常 3 / 边界 4 / 异常 3，另含 1 条烟测 | `entry/src/test/RuleEngine.test.ets` |

## 三、开发环境

| 项 | 版本 |
| --- | --- |
| DevEco Studio | 6.0.0 Release |
| HarmonyOS SDK | 6.1.1 Release（API 24） |
| 模型 | Stage 模型，ArkTS + ArkUI 声明式 |
| 状态管理 | V1（`@State` / `@Prop` / `@StorageLink` / `@StorageProp`） |
| 测试框架 | Hypium 1.0.25 + Hamock 1.0.0 |
| 运行载体 | Phone 模拟器（API 26 镜像）；工程兼容 HarmonyOS 6.1.1(API 24) |

## 四、目录结构

```
entry/src/main/ets/
├── model/            Types（数据模型与量程常量）、Readers（读写与格式化）、
│                     Defaults（种子数据）、Keys（AppStorage 键与事件名）
├── engine/           ConditionEvaluator、ConflictResolver、ConditionTextBuilder、
│                     RuleValidator、RuleEngine
├── store/            Prefs（Preferences 封装）、RuleRepository（规则/设备/环境）、
│                     SceneRepository（场景）、LogRepository（RDB 日志）
├── viewmodel/        Boot（冷启动恢复与落盘）、TickRunner（一次 tick 的执行入口）、
│                     EnvStore（环境 clamp 与防抖）
├── pages/            Index（Tabs 主界面）、HomePage、RuleListPage、
│                     ScenePage、LogPage、RuleEditPage（路由页）
├── components/       DeviceTile、DeviceIcon、EnvSliderRow、ChipRow、NumberField
└── common/           AppTheme、AppIcon、Ui

docs/
├── 软件需求说明书.md
├── HASHES.txt                    # 源码 SHA-256 指纹清单
├── 验收与测试记录.md             # 最终构建、测试和强杀恢复记录
├── qishe-demo.mp4                # 模拟器演示录屏
└── screenshots/                  # 当前版本实机截图
```

## 五、怎么跑起来

1. DevEco Studio 打开本目录，等待 oh-package 同步完成（首次会下载 Hypium）；
2. 签名已配置（`build-profile.json5` 的 `signingConfigs`），若要换账号：
   `File → Project Structure → Project → Signing Configs → 勾选 Automatically generate signature`；
3. 选择 Phone 模拟器或真机，点 Run；
4. 首次启动会写入 6 条种子规则、5 台设备、3 组场景；
5. 在首页点「环境模拟」拖动温度滑块到 28 ℃ 以上，观察设备卡状态变化，再切到「日志」页查看执行顺序。

命令行构建与安装：

```bash
hvigorw --mode module -p module=entry@default -p product=default assembleHap --no-daemon
hdc install -r entry/build/default/outputs/default/entry-default-signed.hap
hdc shell aa start -a EntryAbility -b com.example.myhdzy
```

> 建议的验收路径：新建规则 → 调整环境 → 观察联动与日志 → 碰到冲突后改优先级 → 保存场景 → 从最近任务划掉 → 重新打开确认状态还在。

## 六、跑单元测试

```bash
hvigorw --mode module -p module=entry@default test --no-daemon
```

命令行入口使用 `entry/src/test/` 下的本地单测文件；同一套 10 条业务用例也保留在
`entry/src/ohosTest/ets/test/RuleEngine.test.ets`，可在 DevEco 中作为设备测试运行。

10 条业务用例覆盖：

1. 正常：三条规则命中且按优先级排序
2. 正常：目标值与当前值相同 → 幂等跳过
3. 正常：两条规则争同一 targetKey → 记 1 条冲突
4. 边界：温度恰好等于阈值 28.0 → 命中
5. 边界：温度 27.99 → 不命中，返回空计划
6. 边界：冷却窗口内 → 跳过但留痕
7. 异常：环境值 NaN → 不抛异常、不命中
8. 异常：条件组为空 → 校验拒绝
9. 异常：schemaVersion 不符 / JSON 损坏 → 回落 6 条种子规则
10. 边界：当前时间不在规则生效时段 → 不参与求值

本次验证在 DevEco 6.0.0 / Windows 本地 UnitTestArkTS 执行，结果为 10 条业务用例
加 1 条模板烟测共 11 条通过、0 失败。用例输入由确定性对象字面量构造，`now`
由测试注入；当前测试集不依赖 `Hamock` 操作真实 RDB。持久化另由模拟器强杀重启验证。

## 七、持久化设计

| 存储 | 键 / 表 | 内容 | 为什么放这儿 |
| --- | --- | --- | --- |
| Preferences | `qishe.rules` | 规则（带 schemaVersion 信封） | 体量小、每次整体读写 |
| Preferences | `qishe.devices` | 5 台设备当前状态 | 同上 |
| Preferences | `qishe.env` | 四路环境值 | 同上，写入防抖 400 ms |
| Preferences | `qishe.scenes` | 3 组预设 + 自定义场景 | 同上 |
| RDB | `execution_log` | 执行记录流水 | 持续增长，需要按时间分页与裁剪 |

## 八、运行截图

| 首页 | 全屋速控 |
| --- | --- |
| ![首页：环境概览、舒适分与快捷场景](docs/screenshots/01-home.jpeg) | ![全屋速控：灯光、空调、风扇与窗帘分组切换](docs/screenshots/02-control-center.jpeg) |

| 自动化规则 | 场景中心 |
| --- | --- |
| ![自动化：规则总览、筛选与启停](docs/screenshots/04-rules.jpeg) | ![场景：智能建议与三组场景卡](docs/screenshots/03-scenes.jpeg) |

| 执行日志 | 环境模拟 |
| --- | --- |
| ![日志：成功、冲突、跳过筛选与执行明细](docs/screenshots/05-logs.jpeg) | ![环境模拟：四路参数与控制反馈](docs/screenshots/06-environment.jpeg) |

| 规则编辑 | 冷启动恢复 |
| --- | --- |
| ![规则编辑：自动化预览与条件、动作配置](docs/screenshots/07-rule-editor.jpeg) | ![冷启动恢复后的规则状态](docs/screenshots/08-restore-after.jpeg) |

## 九、界面预览

[![点击播放当前界面预览](docs/screenshots/00-demo-preview.gif)](docs/qishe-demo.mp4)

点击上方预览可打开 [当前界面预览视频 qishe-demo.mp4](docs/qishe-demo.mp4)。预览时长 12 秒，分辨率 750×1618，H.264 编码，由当前六个核心界面的实机截图生成，用于快速确认最新视觉状态。

| 镜头 | 当前界面 | 观察点 |
| --- | --- | --- |
| 1 | 首页 | 环境主卡、快捷场景、全屋速控与环境洞察 |
| 2 | 全屋速控与房间筛选 | 类别色分组开关、起居区/休息区/阳台筛选 |
| 3 | 场景中心 | 智能建议与午休、夜读、离舍三组场景 |
| 4 | 自动化 | 运行摘要、规则筛选与启停状态 |
| 5 | 执行日志 | 成功、冲突、跳过筛选和中性日志卡 |
| 6 | 规则编辑器 | 自动化预览、条件与动作配置 |

> 截图环境：Phone 模拟器（API 26 镜像），浅色系统模式，1 倍字号。GIF 是预览视频的轻量版本。

## 十、提交历史

按模块分组提交，每条提交对应一个可独立编译的功能点（详见 `docs/软件需求说明书.md` 第 7 节里程碑）。查看方式：

```bash
git log --oneline --author=07041016
```
