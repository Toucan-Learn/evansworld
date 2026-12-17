import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';
const source = new URL('../../burj-ascent/dist/', import.meta.url);
const output = new URL('../public/games/burj-ascent/', import.meta.url);
if (!existsSync(new URL('index.html', source))) {
  if (!existsSync(new URL('index.html', output))) throw new Error('Build Burj Ascent before publishing the portal.');
  console.log('Using committed Burj Ascent browser build.');
} else {
  for (const name of ['index.html', 'index.js', 'index.pck', 'engine.bin'])
    if (!existsSync(new URL(name, source))) throw new Error(`Burj Ascent is missing ${name}; export and run prepare-web.py first.`);
  mkdirSync(output, { recursive: true });
  cpSync(source, output, { recursive: true });
  const page = new URL('index.html', output);
  let html = readFileSync(page, 'utf8');
  const revision = createHash('sha256').update(readFileSync(new URL('index.pck', source))).update(readFileSync(new URL('index.js', source))).digest('hex').slice(0,12);
  const cache = `<script>const releaseFetch=window.fetch.bind(window);window.fetch=(resource,options)=>{const url=new URL(typeof resource==='string'?resource:resource.url||String(resource),document.baseURI);if(url.origin===location.origin&&/\\/(index\\.(pck|wasm)|engine\\.bin)$/.test(url.pathname)){url.searchParams.set('v','${revision}');resource=resource instanceof Request?new Request(url,resource):url.href;}return releaseFetch(resource,options);};</script>`;
  html = html.replace('<head>', '<head>'+cache).replace('src="index.js"', `src="index.js?v=${revision}"`);
  const back = '<a id="universe-games" href="../../#games" style="position:fixed;left:50%;transform:translateX(-50%);top:28px;z-index:12;color:#d6e4e8;background:#102c3bdb;border:1px solid #bedbe338;border-radius:7px;padding:7px 13px;font:13px system-ui;text-decoration:none;touch-action:manipulation" aria-label="Return to Evan’s Universe games">Games</a>';
  writeFileSync(page, html.replace('</body>', back + '</body>').trimEnd()+'\n');
  console.log(`Synced canonical Burj Ascent build to ${fileURLToPath(output)}`);
}
