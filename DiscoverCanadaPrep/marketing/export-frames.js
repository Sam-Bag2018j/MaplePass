// Export each captioned frame in frames.html to a 1290×2796 PNG.
//   npm i puppeteer
//   node marketing/export-frames.js
// Output: marketing/out-01.png … out-08.png  (upload these to App Store Connect)

const puppeteer = require('puppeteer');
const path = require('path');

(async () => {
  const browser = await puppeteer.launch();
  const page = await browser.newPage();
  await page.setViewport({ width: 1290, height: 2796, deviceScaleFactor: 1 });
  const url = 'file://' + path.resolve(__dirname, 'frames.html');
  await page.goto(url, { waitUntil: 'networkidle0' });
  // Disable the on-screen preview zoom so frames render at full size.
  await page.addStyleTag({ content: '.sheet{zoom:1 !important}' });

  const frames = await page.$$('.frame');
  for (let i = 0; i < frames.length; i++) {
    const n = String(i + 1).padStart(2, '0');
    await frames[i].screenshot({ path: path.resolve(__dirname, `out-${n}.png`) });
    console.log('wrote out-' + n + '.png');
  }
  await browser.close();
})();
