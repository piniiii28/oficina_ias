// Fondos con etiquetas de los planos del parque (PNG 1080×1920): node tools/etiquetas.cjs [vy vh sufijo]
// vy, vh = posición y alto de la ventana del video (por defecto 497 y 926, los del anuncio de 15 s).
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [vy = '497', vh = '926', suf = ''] = process.argv.slice(2);
  const dir = path.join(__dirname, '..');
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
  for (const k of ['perro', 'gato']) {
    await p.goto('file://' + path.join(dir, 'index.html') + `?chips=${k}&vy=${vy}&vh=${vh}`);
    await p.waitForFunction(() => window.READY === true);
    const out = path.join(dir, 'out', `etiqueta_${k}${suf}.png`);
    await p.screenshot({ path: out });
    console.log(out);
  }
  await b.close();
})();
