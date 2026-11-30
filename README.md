# MoonStyle

**MoonStyle — Typed atomic CSS for MoonBit.** 为 MoonBit 提供类型安全的原子化 CSS。

MoonStyle 让组件作者用 MoonBit 定义样式、主题和可覆盖的属性。构建时，原生提取器把注册的样式编译成原子 CSS 和类型化的 MoonBit 映射。应用在运行时组合类名，用 CSS 自定义属性传递进度、颜色等动态值。仓库包含一个可以直接操作的 Rabbita 应用。

## 从公开 main 运行演示

以下命令适用于 Ubuntu 26.04 x64 的 Bash 终端。首次安装需要网络。已有 Git、curl、gzip 和 C 编译器时，可从克隆命令开始。保留 `git rev-parse HEAD` 打印的完整提交号，之后在克隆目录运行 `git checkout --detach <该提交号>` 即可复现同一版本。

```bash
sudo apt-get install -y build-essential ca-certificates curl git gzip
git clone --branch main https://github.com/lucavance/moonstyle.git
cd moonstyle
git rev-parse HEAD
```

构建和演示只用 MoonBit 与原生工具。已有匹配的编译器和 core 时，可以直接运行下方的 `moon update`。首次安装可在当前仓库的缓存目录使用与 CI 相同的安装器和校验和。

```bash
export MOON_HOME="$PWD/.cache/moonbit"
export PATH="$MOON_HOME/bin:$PATH"
mkdir -p .cache/installer
curl -fsSL https://cli.moonbitlang.com/install/unix.sh -o .cache/installer/moonbit-install.sh
(cd .cache/installer && sha256sum --check --strict ../../.github/actions/setup-moonbit/installer.sha256) &&
  bash .cache/installer/moonbit-install.sh '1.0.0-rc1+3c0520448'
```

```bash
moon update
moon run tools/check-toolchain.mbtx
moon run tools/dev.mbtx
```

打开终端打印的本地地址，点击 **Activate validation**。按钮变为 **Reset validation**，进度条从 37% 增长到 76%。再点一次恢复初始状态。在浏览器开发者工具中选中 `#meter`，可以直接看到元素上的 `--demo-progress` 随之改变。按 Alt/Option+Shift+S 可以检查应用到元素的样式。按 Ctrl+C 停止开发服务器。

## 从 MoonBit 到浏览器

演示中的 **System theme** 和 **Component theme** 两个按钮复用同一个组件包。切换浏览器的系统明暗偏好可以看到两个按钮一起变色。点击 **Activate validation** 后，只有 Component theme 使用手动品牌色。用开发者工具把任一区域的宽度从 319px 调到 320px，按钮内边距由 8px 变为 16px。打印预览使用更紧凑的间距。共享包声明品牌色和基础间距，按钮包引用它们，应用只声明局部覆盖。[共享 Token](validation/examples/design_tokens/palette.mbt) · [按钮实现](validation/examples/theme_button/button.mbt) · [独立应用复现](docs/quickstart.md)

示例把 `progress` 声明为长度类型的动态值，默认值为 `percent(37)`。样式包和页面各自只处理一部分工作。

```moonbit
// 样式包中的规则（节选）
@moonstyle.rule("meter").width(progress)

// Rabbita 页面把当前进度传给生成的映射
let meter_attrs = @css.attrs_or_abort(
  @styles.meter(@moonstyle.percent(model.progress)),
)
```

构建后，样式表含有 `width:var(--demo-progress)`，映射函数 `meter` 接受类型化参数。点击按钮只需更新绑定，宽度规则在构建时已经提取。可以从输入直接查到生成物和消费方。[样式定义](validation/examples/styles/styles.mbt) · [生成的 CSS](validation/src/generated/styles.generated.css) · [生成的映射](validation/src/generated/styles.generated.mbt) · [Rabbita 页面](validation/src/demo/main.mbt)

```bash
moon run tools/build-demo.mbtx
ls validation/dist/{index.html,app.js,styles.css}
moon run tools/validate.mbtx
```

`validation/dist/` 是可部署的静态站点。最后一条命令会重新生成文件、检查公开 API、测试编译失败用例、运行 Native、Wasm、Wasm GC 测试并构建独立消费者。成功时终端打印 `Native validation passed without Node, Bun, npm or Vite.`。

## 十一月黑客松评审

11 月 3 日的首版建立了样式声明、提取和运行时组合。11 月 4 日加入日常 CSS 与类型化自定义属性注册，将属性生成、CLI、构建和开发服务器迁入原生 MoonBit 工作流。0.4.0 在此基础上加入 v15 类型化 Token 图、条件主题、跨包派生值和可复现的扇出基准。Mooncakes 包为 `lampclaw/moonstyle@0.4.0`。复现本页使用 Git 提交号，安装已发布的库使用 Mooncakes 版本号。[赛事验收与评分标准](https://moonbitlang.github.io/Hackathon2026/) · [本月提交](https://github.com/lucavance/moonstyle/commits/main/?since=2026-11-01&until=2026-11-30) · [0.4.0 发布](docs/releases/0.4.0.md) · [0.3.0 发布](docs/releases/0.3.0.md) · [Mooncakes](https://mooncakes.io/docs/lampclaw/moonstyle)

| 评审维度 | 可以核对的实现与结果 |
| --- | --- |
| 工程深度与实现强度 | 在上面的演示切换状态、检查 CSS 变量，再做静态构建。从同一份样式声明得到 CSS、映射和带依赖摘要的 v15 产物。重复生成会核对文件字节。[提取器](src/extract/extract.mbt) · [确定性检查](tools/check-generated.mbtx) |
| 技术贡献与攻关 | 编译器为简写和长写记录冲突项，运行时按应用顺序覆盖。动态 `padding` 能清除较早的 `padding-left` 并保留变量绑定。运行 `moon test src/style_wbtest.mbt --target native` 可核对两个顺序及 hover 的类名。[编译器](src/core/core.mbt) · [回归测试](src/style_wbtest.mbt) |
| 生态增量 | MoonBit 使用者可以发布类型化组件契约，由独立应用消费。WebRef 8.8.1 的 842 个属性名中，392 个有经审查的类型化入口。运行 `moon run tools/verify-consumer.mbtx` 可从干净提交安装 CLI、提取组件、构建 Rabbita 应用，报告写入 `.generated/consumer.json`。[消费者示例](docs/quickstart.md) · [属性覆盖数据](src/properties/property-coverage.json) |
| 开发与验证能力 | 非法值和越权覆盖有编译失败用例。扩展验证用已发布的 StyleX 做差异对照，执行 JS 后端测试，并在三种浏览器上检查实际页面。提取器另有 100、6,000、10,000 条规则的两次实测记录和预算。[反例](tests/compile-fail/) · [浏览器断言](verification/tests/e2e.mjs) · [基准记录](benchmarks/) |

### 复现完整 CI

在同一干净检出、同一 Bash 终端执行。扩展验证使用 Vite+ 1.8.0、Node 26.13.1、Bun 1.4.5 和 Playwright 1.65.1。已有对应 Vite+ 环境时，可直接从 `vp env use` 开始。`--with-deps` 会通过 sudo 安装 Ubuntu 系统依赖。已具备这些系统库时，运行 `node verification/install-browsers.mjs` 即可下载三个浏览器引擎。[工具链清单](toolchain.json) · [Vite+ 安装说明](https://viteplus.dev/guide/global-cli)

```bash
export VP_HOME="${VP_HOME:-$HOME/.vite-plus}"
curl -fsSL https://vite.plus/install.sh | VP_VERSION=1.8.0 VP_NODE_MANAGER=yes bash
. "$VP_HOME/env"
vp env use 26.13.1 bun@1.4.5
vp -C verification install --frozen-lockfile
vp -C tools/stylex-oracle install --frozen-lockfile
node verification/install-browsers.mjs --with-deps
moon run tools/validate-ci.mbtx
```

成功时 `.generated/e2e-results.json` 的 Chromium、Firefox、WebKit 三项均为 `passed`。`.generated/consumer.json` 应显示 `passed: true`、`snapshot: false`，且 `revision` 等于开头记录的 SHA。在公开 CI 中选择该 SHA，可核对原生和扩展作业以及浏览器、消费者和性能报告。[main 分支 CI](https://github.com/lucavance/moonstyle/actions/workflows/ci.yml?query=branch%3Amain)

## 移植范围与分发

MoonStyle 按 MIT 许可证移植了 StyleX 的部分哈希、原子规则和覆盖语义。差异测试固定到 **StyleX 0.19.2**（`d7e6174`），显式启用 `application-order`。这个发布版默认按属性特定性处理冲突，上游在后续 `main` 改回按应用顺序。11 月 29 日审阅的参考源码为 `30618e37`。MoonBit 的作者 API、类型化 Token/Slot、组件契约及原生工具由本项目实现。[发布基线](https://github.com/meta/stylex/releases/tag/0.19.2) · [上游默认值变更](https://github.com/meta/stylex/pull/2056) · [参考提交](https://github.com/meta/stylex/commit/30618e370f108bcd85da06c04dae06a20d5c00fa) · [兼容矩阵](docs/stylex-compatibility.md)

MoonBit is the only supported authoring language. Rabbita is the only Tier-1 framework integration. 核心与运行时支持 JS、Wasm、Wasm GC 和 Native。Luna 适配器处于实验阶段。要在自己的项目中使用同一提交的 CLI，可在仓库根目录运行 `moon install ./tooling/native/src/cmd/moonstyle`。[编写指南](docs/authoring.md) · [Luna 适配器](packages/moonstyle-luna/README.md) · [可选 Vite 接口](tooling/vite/README.md) · [文档索引](docs/README.md)

许可证及上游版权声明随代码发布。标准数据来自 WebRef、MDN Browser Compat Data 和 css-tree。[LICENSE](LICENSE) · [NOTICE](NOTICE) · [数据来源](docs/data-sources.md) · [依赖许可证](docs/dependency-license-audit.md)
