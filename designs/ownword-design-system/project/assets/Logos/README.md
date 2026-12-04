# Logos

穹印（Dome & Horizon）：一道厚弧与一条等宽地平线。这是 OwnWord 唯一的品牌标志，所有组合都从主标派生。

| 文件 | 用途 | 尺寸 / 固定色 |
| --- | --- | --- |
| `ownword-mark.svg` | 标准主标，蓝色 | 64×64，`#3b63fb`（S2 Blue 900） |
| `ownword-small.svg` | favicon 与 16px 光学校正版 | 16×16，`#3b63fb` |
| `ownword-mono.svg` | 单色压印、印刷 | 64×64，`#131313`（S2 Gray 900） |
| `ownword-reverse.svg` | 深色底、反白 | 64×64，`#ffffff` |

- 安全留白：四周至少为图标宽度的 1/4；组合字标时用 `s2-spacing-100` 间距。
- 最小尺寸：16px 用 `ownword-small.svg`；24px 及以上用 `ownword-mark.svg`。
- 固定色资产：不随 Light / Dark 主题改变，不在 SVG 内做主题换色，也不重绘轮廓或改变弧线与地平线的比例。
- 深色底用反白版，浅色底用蓝色或单色版；不要给标志加阴影、描边、渐变或容器底色。
- 源文件与生成说明见原型工程 `designs/own-word-prototype-pick/brand/`；修改主标后由其 `generate-variants.mjs` 生成单色与反白版本。
