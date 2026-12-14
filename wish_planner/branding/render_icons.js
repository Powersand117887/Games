// Renders the SVG sources in this folder into Android launcher PNGs.
// Usage: node branding/render_icons.js   (run from the wish_planner folder;
// needs Playwright with Chromium available).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const here = __dirname;
const res = path.join(here, '..', 'android', 'app', 'src', 'main', 'res');
const svg = (name) => fs.readFileSync(path.join(here, name), 'utf8');
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

function page(inner, size, transparent) {
  return `<!DOCTYPE html><html><body style="margin:0;background:${transparent ? 'transparent' : '#000'}">
  <div id="c" style="width:${size}px;height:${size}px;position:relative">${inner}</div></body></html>`;
}
const layer = (s) => s.replace('<svg ', '<svg style="position:absolute;inset:0;width:100%;height:100%" ');

// Legacy (pre-Android 8) icon: background + foreground zoomed slightly, rounded corners.
const legacy = (size) => `<div style="width:${size}px;height:${size}px;border-radius:${size * 0.2}px;overflow:hidden;position:relative">
  <div style="position:absolute;left:${-size * 0.1}px;top:${-size * 0.1}px;width:${size * 1.2}px;height:${size * 1.2}px">
  ${layer(svg('background.svg'))}${layer(svg('foreground.svg'))}</div></div>`;

(async () => {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ deviceScaleFactor: 1 });
  const p = await ctx.newPage();
  async function shot(html, size, out, transparent = true) {
    await p.setViewportSize({ width: size, height: size });
    await p.setContent(page(html, size, transparent));
    fs.mkdirSync(path.dirname(out), { recursive: true });
    await p.locator('#c').screenshot({ path: out, omitBackground: transparent });
  }
  for (const [d, s] of Object.entries(densities)) {
    const dir = path.join(res, `mipmap-${d}`);
    await shot(layer(svg('foreground.svg')), 108 * s, path.join(dir, 'ic_launcher_foreground.png'));
    await shot(layer(svg('background.svg')), 108 * s, path.join(dir, 'ic_launcher_background.png'), false);
    await shot(layer(svg('monochrome.svg')), 108 * s, path.join(dir, 'ic_launcher_monochrome.png'));
    await shot(legacy(48 * s), 48 * s, path.join(dir, 'ic_launcher.png'));
  }
  await shot(legacy(512), 512, path.join(here, 'icon-512.png'));
  await browser.close();
})();
