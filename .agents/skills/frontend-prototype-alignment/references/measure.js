// 在 agent-browser 中对原型和前端各执行一次，比较同名选择器的计算样式与布局盒。
//
// 用法（同一页面/视口/会话内）：
//   agent-browser set viewport 1440 900
//   agent-browser eval --stdin < references/measure.js
//
// 修改 SELECTORS 为两侧都存在的同一组选择器。缺失元素返回 missing，
// 不要把 missing 当成“无差异”。样例数据不同时比较 rect/font/layout，
// 不要把 text 宽度差异直接判为样式问题。
(() => {
  const SELECTORS = [
    "h1",
    "body",
    ".chain-record-variant-compact",
    ".chain-record-row",
    ".chain-record-actions",
  ];

  const info = (selector) => {
    const el = document.querySelector(selector);
    if (!el) return { missing: true };
    const cs = getComputedStyle(el);
    const r = el.getBoundingClientRect();
    return {
      text: (el.innerText || "").replace(/\s+/g, " ").slice(0, 80),
      rect: [r.x, r.y, r.width, r.height].map((n) => Math.round(n * 100) / 100),
      fontFamily: cs.fontFamily,
      fontSize: cs.fontSize,
      fontWeight: cs.fontWeight,
      lineHeight: cs.lineHeight,
      letterSpacing: cs.letterSpacing,
      color: cs.color,
      display: cs.display,
      gridTemplateColumns: cs.gridTemplateColumns,
      gap: cs.gap,
      alignItems: cs.alignItems,
      justifyContent: cs.justifyContent,
      margin: [cs.marginTop, cs.marginRight, cs.marginBottom, cs.marginLeft].join(" "),
      padding: [cs.paddingTop, cs.paddingRight, cs.paddingBottom, cs.paddingLeft].join(" "),
      border: `${cs.borderTopWidth} ${cs.borderTopStyle} ${cs.borderTopColor}`,
      borderRadius: cs.borderRadius,
      boxSizing: cs.boxSizing,
    };
  };

  return JSON.stringify(
    {
      url: location.href,
      viewport: [innerWidth, innerHeight],
      lang: document.documentElement.lang,
      colorScheme: document.documentElement.dataset.colorScheme || null,
      items: Object.fromEntries(SELECTORS.map((selector) => [selector, info(selector)])),
    },
    null,
    1,
  );
})();
