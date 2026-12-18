// Exporta las ilustraciones conceptuales a PNG: node conceptos/render.cjs
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const b = await chromium.launch();
  for (const [v, w, h] of [['gato', 1080, 1080], ['perro', 1080, 1080], ['ficha', 1080, 1350]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
    await p.goto('file://' + path.join(__dirname, 'conceptos.html') + '?v=' + v);
    await p.waitForFunction(() => window.READY === true);
    const out = path.join(__dirname, `arnes-frente-${v}.png`);
    await p.locator('svg').screenshot({ path: out });
    console.log(out);
    await p.close();
  }
  await b.close();
})();
