from pathlib import Path
import gzip
import sys
root=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).parent/'dist'
p=root/'index.wasm'
if p.exists():
 (root/'engine.bin').write_bytes(gzip.compress(p.read_bytes(),compresslevel=9))
 p.unlink()
h=root/'index.html'
s=h.read_text()
if 'const originalFetch' not in s:
 s=s.replace('<head>','''<head><script>
const originalFetch = window.fetch.bind(window);
window.fetch = async function(resource, options) {
 const url = typeof resource === 'string' ? resource : resource.url || String(resource);
 if (url.split('?')[0].endsWith('index.wasm')) {
  const compressed = await originalFetch(new URL('engine.bin', location.href), options);
  if (!compressed.ok) throw new Error('Could not load game engine');
  return new Response(compressed.body.pipeThrough(new DecompressionStream('gzip')), {headers:{'Content-Type':'application/wasm'}});
 }
 return originalFetch(resource, options);
};
</script>''')
if 'evan-games-link' not in s:
 s=s.replace('</body>', '<a id="evan-games-link" href="../../#games" style="position:fixed;bottom:8px;right:12px;z-index:10;color:white;background:#143c49;padding:6px 12px;border-radius:8px;font:14px system-ui;text-decoration:none" aria-label="Return to Evan’s Universe games">Games</a></body>')
h.write_text(s)
