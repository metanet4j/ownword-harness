# OwnWord 设计与设计系统

## 1. 文档定位

本文是 OwnWord 设计工作的总指南，负责组织设计判断、设计系统使用、设计能力协作、原型验证和实现检查。

职责边界：

- `_task/system-design/spec/domain/核心认知-共有.md` 与各领域核心认知 `domain/<领域>/核心认知-*.md` 定义跨模块、跨版本稳定的产品事实与设计约束；
- 当前版本设计文档定义该版本的页面、流程、信息架构、状态、视觉方向和验收；
- 本文负责把上述约束组织成可执行的设计方法；
- Spectrum S2 提供组件、Token、交互和 Accessibility 基线；
- design skill 提供具体执行能力，不得建立新的产品事实或第二套设计系统。

设计任务发生冲突时，按以下顺序处理：

1. 核心认知；
2. 本设计指南；
3. 当前版本设计文档；
4. 项目绑定版本的 Spectrum S2；
5. design skill 的通用建议。

当前版本设计文档可以在前述约束内做具体设计选择；不得覆盖核心认知、本文的设计治理规则或更换主设计系统。

## 2. 设计方法

设计 OwnWord 页面时，按以下顺序完成判断：

1. 明确用户任务；
2. 建立信息层级；
3. 判断内容关系；
4. 确定操作顺序；
5. 选择 Spectrum S2 组件、Token 和交互模式；
6. 完成品牌表达、响应式和视觉细节；
7. Preview 并验证实际实现。

不得从组件库、视觉套路或某个 skill 的默认模板反推产品结构。

### 2.1 实现前的设计方案与自评

新页面、重设计或影响信息呈现的改动，加载 [frontend-design](../.agents/skills/frontend-design/SKILL.md) 和 `claude-design` 的 [craft.md](../.agents/skills/claude-design/artifact-type/reference/craft.md)，先形成简短方案，再对照当前版本设计文档自评。采用其中的内容、构图与表达方法；frontend-design 的选色、字体配对与自建 token 建议不适用于 OwnWord 页面，颜色、字体和组件继续来自绑定的 Spectrum S2。小改动的说明聚焦目标与受影响范围，方案交付及开工确认仍按第 6.3 节执行；已由当前文档或本次会话确定的约束直接沿用，仅询问会改变结果的缺口。

方案说明以下内容：

- 本页主要对象与用户要完成的任务，以及对应内容依据；
- 内容分组、主次、对齐、阅读与操作顺序；
- 本次使用的 S2 组件、Token 和字体角色；
- 重点表达、装饰或动效分别帮助用户理解什么，以及涉及哪些状态。

按第 3 节的四项原则自评，检查每项选择是否服务于本次内容与任务。方向确有歧义时先比较少量低保真方案，每个说明探索维度和取舍；已经确定的业务流程与信息优先级直接沿用。设计依据与说明可放在本次任务说明或现有版本设计文档的相关位置，不为每次迭代另建一份设计文档。

模板化检查关注缺少依据的默认选择。已有 S2 组件、字体、状态和同级布局按其用途使用；对卡片、配色、编号或标点的一律禁用不能替代设计判断。

## 3. 设计原则

核心认知第 10.5.1 节定义四项跨版本稳定原则。本文负责将其用于设计判断：

1. **秩序清晰**：检查同级信息的对齐基准、排列逻辑、页面结构和层级是否一致。
2. **关系可感知**：检查亲密性、相似性、连续性、封闭性、对称性以及主体与背景关系是否准确表达信息关系。
3. **密度适当**：根据任务和阅读节奏控制信息密度；强关联内容保持紧密，不同模块形成清晰分隔。
4. **表达准确**：图片、图标、文字和品牌视觉准确表达内容、状态与功能，并保持构图、层次、风格和视觉品质。

外部 skill 可以提供方法和视觉建议，但不得替换或重新定义这四项原则。

## 4. 主设计系统：Spectrum S2

OwnWord 固定使用 React Spectrum 2（Spectrum S2）作为唯一主设计系统。设计任务不重新选择主设计系统，外部 skill 不得引入 Material、Fluent、Carbon、shadcn/ui、Radix Themes 等体系并行主导页面。

Spectrum S2 负责：

- Design Token；
- 通用组件；
- 组件状态；
- 交互行为；
- Accessibility；
- 通用视觉与行为一致性。

Spectrum S2 不决定：

- 产品事实；
- 页面信息架构；
- 内容关系；
- 业务流程；
- 品牌叙事与页面构图。

OwnWord 特有的 Hero、Identity 表达、Content Showcase、Artifact 表达可以使用自定义布局和视觉组合，但应优先复用 Spectrum S2 Token 和通用组件；自定义组件继续遵守 Spectrum S2 的状态、交互和 Accessibility 基线。

## 5. Spectrum S2 版本与符合性

设计和评审必须以**项目绑定版本**为依据，不自动采用最新版或其他 Spectrum 版本。

开始前，按原型实际载体读取绑定证据：

| 载体 | 绑定与来源证据 |
| --- | --- |
| 现有 HTML、JSX 或应用工程 | 绑定证据分三部分：版本（`_d_meta.json` 的 `version`、`runtime`、`entry`，缺失时用 `design-system/source-origin.json` 或依赖锁文件补充）、来源（`source-origin.json` 记录的上游包与 Token 版本）、实际加载（`vendor/build-manifest.json` 与构建产物）。`_ds/<namespace>/_ds_prompt.md` 只证明导入资料的版本，不能证明页面实际加载。 |
| Design 画布 | 读取 `project/canvas.json` 的 `designSystems` 记录与 `project/ds/<namespace>/tokens.json`；`designSystems` 为空时没有绑定证据，不能据此判定符合性。记录中的 `version: null` 不能作为版本证明。 |

沿用现有原型工程时，继承其绑定与官方来源，不为切换技能重复导入设计系统。完成版本与实际加载资源核对后，再判断组件、Token、交互和视觉。

官方实现优先核对：

`reference/react-spectrum-main/react-spectrum-main/packages/@react-spectrum/s2/`

并使用对应 `package.json` 确认版本。资料不足时再查官方文档，并核对其与项目绑定版本是否适用。

必须区分：

- 官方 Spectrum S2 源码与规范；
- 本地导入的设计资料（`designs/react-spectrum-s2/`）；
- 消费副本（原型内 `_ds/<namespace>/` 的复制资料与生成 bundle）；
- 原型封装（原型对官方组件的业务适配层，如 `official-s2.jsx`）；
- 页面实际加载的组件、bundle、CSS 和 Token；
- OwnWord 自定义覆盖。

`designs/react-spectrum-s2/` 和原型内的 `_ds/react-spectrum-s2/` 不因名称包含 S2 就等同于官方生产实现。生成的 bundle、CSS 和消费副本不能反向定义 Spectrum S2。

判断页面是否符合 S2 时：

- 给出绑定版本依据；
- 核实页面实际加载内容；
- 明确 S2、原型封装和 OwnWord 定制的边界；
- 记录与官方实现的实际差异；
- 未核实项标记为“待核实”。

不能仅凭组件名称宣称符合，也不能仅凭原生 HTML、自定义 CSS 或自定义图标宣称不符合。

## 6. 设计能力体系

### 6.1 默认主技能：claude-design

[claude-design](../.agents/skills/claude-design/SKILL.md) 是 OwnWord 原型设计与迭代的默认主技能，负责：

- 理解任务和设计上下文；
- 按本文组织设计判断；
- 使用 Spectrum S2；
- 新建原型、修改既有原型，完成高保真设计和交互；
- Preview、验证和迭代。

OwnWord 已固定 Spectrum S2。若其通用流程要求选择设计系统，直接采用项目绑定的 Spectrum S2。

技能选择与文件载体分别处理：

- **原型工程**：默认在用户指定的现有仓库或 worktree 中工作，直接修改 HTML、JSX、CSS 等可维护源码，沿用目录、资源引用、构建、预览和检查入口。加载该技能的设计方法，不要求改名为 `.dc.html`、新增 `canvas.json` 或迁移页面。新建原型延续项目已有工程方式。
- **可编辑画布**：用户要求画布编辑器，或目标本来已有 `project/canvas.json` 时，使用 Design 画布格式（`project/canvas.json` 与 `.dc.html`）及其 `scripts/artifact.mjs`。仅此路径适用技能正文中的画布文件格式、上传和编辑器命令；接入既有原型内容时，按本轮已确认范围处理。

前端/UI 的方案、自评与实际页面评审按第 2.1、8.1 节执行。原型工程使用其现有命令构建和预览。画布按技能 Creating／Revising 的顺序执行：写入 `project/` 文件后 `open <画布根目录>` 启动编辑器，构图完成后 `check <画布根目录>`；修订时先 `check` 再 `open`。两种载体都完成项目要求的浏览器验证。

需要在真实页面上评论或使用完整画布编辑器时，使用 `claude-design` 的[通用原型接入工具](../.agents/skills/claude-design/scripts/prototype-review/README.md)。同一工具按目录复用，提供真实交互、直接评论与原生完整画布入口；用户选择画布编辑时，将当前页面作为可编辑元素的设计副本接入，保留业务原型。设计稿与 React 源码分别保存，不能把画布编辑宣称为业务源码已同步；不以整页截图冒充可编辑元素。评审意见的实施范围、方案确认及验收继续按第 6.3 节执行。该工具只适用于可直接静态加载的已构建原型目录，仅在本机提供；页面评论保存在原型目录内，需要你在对话中通知代理读取。画布编辑生成当前视口的样式快照，不回写源码。

原型设计与迭代由 `claude-design` 承接，不依赖其他设计技能。设计技能不能定义 OwnWord 产品事实，也不能覆盖核心认知、本文或当前版本已经确定的设计约束。

### 6.2 实现检查：react-spectrum

[react-spectrum](../.agents/skills/react-spectrum/SKILL.md) 负责核对实际组件来源、Token、组件状态、键盘交互、焦点和无障碍行为。具体检查步骤统一维护在该技能中。

检查以第 5 节的版本与来源证据为依据，沿用第 4 节对 S2 职责的划分，不重新定义产品事实、信息架构与内容关系、品牌视觉方向。

### 6.3 原型迭代流程：prototype-iteration

[prototype-iteration](../.agents/skills/prototype-iteration/SKILL.md) 负责高保真原型新增与修改的方案确认和验收交付。新增页面、功能或交互，修改布局、视觉、文案或修复原型问题时加载。

方案页、开工确认、基准证据、对照页及验收状态的执行要求统一维护在该技能中；设计执行按第 6.1 节选择载体，实现检查由 `react-spectrum` 负责，原型提交与版本递增按 `prototype-versioning` 执行。

### 6.4 可编辑产物与图表：Artifact 技能

以下五项技能按产物需要调用，主设计职责见第 6.1 节。安装来源见根目录 `skills-lock.json`；其 `computedHash` 与本地 `SKILL.md` 内容不一致，不能作为本地内容校验依据。`claude-design` 包含 OwnWord 入口与通用原型接入工具，画布格式和原生编辑器沿用其上游实现。

| 技能 | 使用范围与入口 |
| --- | --- |
| [claude-design](../.agents/skills/claude-design/SKILL.md) | 默认承接原型工程的设计与迭代；需要可编辑多画板画布时，使用 `project/canvas.json` 与 `project/<名称>.dc.html`。画布须先完成设计系统安装（`project/ds/<folder>/tokens.json` 与 `designSystems` 记录）；画板运行时为 React 18，S2 1.6.0 要求 React 19，挂载真实 S2 组件前须核对兼容性。 |
| [claude-slides](../.agents/skills/claude-slides/SKILL.md) | 可编辑幻灯片，入口为 `project/deck.json` 与 `project/slides/<id>.html`（每页一个 `<section>`），编辑器可导出 PDF、HTML、PPTX。 |
| [claude-design-system](../.agents/skills/claude-design-system/SKILL.md) | 可编辑的设计系统资料，入口为 `project/design-system.json`。属可选能力；OwnWord 现役 S2 以第 5 节的绑定证据为准，不作为版本依据或符合性证明。 |
| [claude-dashboard](../.agents/skills/claude-dashboard/SKILL.md) | 有数据集与来源追溯的独立仪表盘、数据报告；数据集与页面以文档经 `write-db` 写入 `db/`，附件文件存 `_blobs/`。 |
| [dataviz](../.agents/skills/dataviz/SKILL.md) | 按需补充图表选型、颜色验证、标记、交互和无障碍方法。 |

OwnWord 使用这些技能时：

- 按第 1 节的优先级处理冲突。`claude-design`、`claude-slides`、`claude-dashboard` 中“仅运行自带 check，未经请求不得额外验证”的要求不能取消项目的 Preview、截图评审和实现检查；`dataviz` 本就要求渲染目检，`claude-design-system` 未设该限制。“未经请求不提交”的默认要求按根 `AGENTS.md` 的提交规则处理。用户明确要求的范围与授权继续有效。
- 沿用绑定的 Spectrum S2，不因技能提示重新选择设计系统、采用默认品牌字体或另建配色。使用 `dataviz` 时，先从绑定 S2 取色阶填入其八项参数并运行 `validate_palette.js`，配色写入当前版本设计文档；S2 状态色与其默认状态色不一致的部分记为待核实项，不反向修改官方 Token。
- 以下技能直接适用于现有原型工程；启用画布编辑器及其格式转换按第 6.1 节处理。消费副本与实际组件仍按第 5、7 节核实。
- `claude-dashboard` 的页面运行时不支持 React（其页面脚本不使用网络、模块或 React）；OwnWord 产品仪表盘由 `claude-design` 沿用 S2 工程实现，独立数据报告可使用 `claude-dashboard`。

## 7. 与原型实现配合

按第 6.1 节在原型工程或画布中实施，沿用对应载体的资源接入、组件组合、预览和验证方式，并遵守以下规则：

- 符合性以项目绑定版本的官方 S2 为准，导入 bundle 是原型实现资源，不构成符合性依据；
- 绑定文件或封装与官方实现有差异时，记录差异、影响和证据位置，写入当前版本设计文档的待核实项，不能以封装行为反向定义 S2；
- 原型页面改动修改原型可维护源码并运行原型构建，不直接修改生成 bundle 或消费副本；
- 设计系统资料改动修改 `designs/react-spectrum-s2/sources/` 后，运行其 `tools/regenerate.mjs` 与原型内 `build-design-system.mjs` 重新导入；该链路当前 `--check` 未通过，修复前不作为可用流程；
- 源文件不完整时，记录缺少的资源、影响范围与验证方式，写入当前版本设计文档的待核实项；完成 bundle 接入不代表已经符合 S2；
- OwnWord 基础 UI 使用绑定版本的 S2 Token，不采用与项目约束冲突的自由扩色规则；
- 品牌表达不得覆盖组件必要的交互状态和 Accessibility 行为。

## 8. 设计执行流程

```text
核心认知（产品事实与稳定约束）
        ↓
OwnWord 设计与设计系统（设计总指南）
        ↓
当前版本设计文档（版本设计契约）
        ↓
确认项目绑定 Spectrum S2
        ↓
claude-design + frontend-design（设计方案与自评）
        ↓
prototype-iteration（方案页与开工确认）
        ↓
保存修改前基准与版本信息
        ↓
Prototype / Preview
        ↓
截图设计评审与定点修订
        ↓
react-spectrum 实现检查
        ↓
Verify
        ↓
prototype-versioning（版本递增、构建清单与提交）
        ↓
prototype-iteration（对照页与验收交付）
```

执行时：

1. 读取核心认知；
2. 读取本文；
3. 定位当前版本相关设计文档；
4. 明确用户任务、信息层级、内容关系和操作顺序；
5. 确认 Spectrum S2 绑定版本和实际实现来源；
6. 新增或修改高保真原型时加载 `prototype-iteration`，使用 `claude-design` 按第 2.1 节完成方案与自评，交付方案页并满足该技能的开工确认要求；
7. 保存修改前基准：按 `prototype-iteration` 第 1 节记录版本、入口、样例数据、视口、语言、主题与页面状态，并保存受影响区域截图；
8. 按已确认方案实现原型，Preview；
9. 按第 8.1 节评审实际页面并定点修订；
10. 使用 `react-spectrum` 检查组件、Token、交互与 Accessibility；
11. 按 `prototype-versioning` 递增原型版本、更新构建清单并提交原型；
12. 验证页面同时满足核心认知、本文、版本设计文档和绑定版本 S2，记录实际检查与待核实项，并按 `prototype-iteration` 交付对照页供用户验收。

### 8.1 实际页面的设计评审

通过 HTTP 载入原型，使用 `agent-browser` 查看受影响页面及截图，按第 3 节的四项原则判断设计。原型验证范围遵循[任务规则](../_task/system-design/AGENTS.md#原型验证范围)，不因视觉自评默认扩大为全量回归。

评审检查：

- 首屏、主要对象和主要操作是否符合版本设计文档中的优先级；
- 分组、对齐、间距和密度是否准确表达内容关系，同级信息是否保持一致；
- 卡片、标签、编号、强调、背景与动效是否有具体的信息或操作作用；
- 文案是否具体，动作名称是否一致，空状态与错误是否给出可执行的下一步。

每条意见记录“页面或区域 → 观察 → 对用户任务的影响 → 修改方向 → 复核结果”。优先处理影响主要任务的问题；修改前重读目标文件，在当前版本上定点修改，再复核受影响页面。

只评判实际看到或验证的内容。单张截图无法确认的 hover、键盘、其他视口或状态留待相应验证；不编造视觉评分或把未检查项写成通过。设计自评、实现验证与人工审阅分别记录，资产状态按用户的实际审阅结果更新。

### 8.2 优化效果的前后对照

视觉优化默认提供前后对照，便于用户直接判断变化。改动前保存基准截图，完成后在相同数据、页面状态、语言、主题和视口下采集结果，等待字体与媒体加载稳定；在现有对照页展示，并简述修改区域及其作用。截图支持查看原尺寸。

按本轮影响选择必要页面和区域，小改动不扩大为全站截图报告。不同轮次的原始证据分别保留，对照入口优先展示当前成果；前后对照用于说明视觉变化，交互与状态仍按第 8.1 节单独验证。

## 9. 变更准入检查

新增设计规则、视觉 skill 或组件前逐项确认：

- 是否属于产品事实；属于时先处理核心认知；
- 是否属于跨版本设计规则；属于时更新本文；
- 是否只是当前版本的页面决策；属于时写入版本设计文档；
- Spectrum S2 是否已有对应 Token、组件或模式；
- 新能力属于默认主技能、专项检查技能还是通用约束（分别对应第 6.1、6.2、6.3 节）；
- 是否与现有设计能力重复；
- 是否会形成第二套设计系统；
- 是否会改变既定业务流程、信息层级、状态语义或 Accessibility 基线。

任一项为否，先更新对应权威文档，再继续设计与实现。设计知识只保留一个权威定义；其他位置使用引用或描述其应用方式。
