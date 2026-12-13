// Rebuilds the client diagrams and the self-contained interactive viewer:
//   - img/class-<view>.svg (one per view) and src/class-diagram.puml are laid out from
//     src/class-model.mjs;
//   - img/clean-architecture-layers.svg and img/extensibility-diagram.svg are copied from the
//     hand-written sources in src/;
//   - viewer.html embeds all of them.
//
// Usage (needs Node.js only):
//   cd docs/diagrams/tools
//   npm ci          # first time: installs the layout library (elkjs)
//   node build.mjs
import { execFileSync } from 'node:child_process';
import { copyFileSync, mkdirSync, readdirSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const tools = path.dirname(fileURLToPath(import.meta.url));
const diagrams = path.resolve(tools, '..');
const imgDir = path.join(diagrams, 'img');
const img = (name) => path.join(imgDir, name);
const src = (name) => path.join(diagrams, 'src', name);
const modelFile = src('class-model.mjs');
const model = await import(pathToFileURL(modelFile).href);

mkdirSync(imgDir, { recursive: true });
const expectedSvgs = new Set(model.views.map((v) => `class-${v.id}.svg`));
for (const entry of readdirSync(imgDir)) {
  if (/^class-.*\.svg$/.test(entry) && !expectedSvgs.has(entry)) {
    unlinkSync(path.join(imgDir, entry));
  }
}
execFileSync(process.execPath, [path.join(tools, 'build-class-diagram.mjs'), modelFile, imgDir, src('class-diagram.puml')], { stdio: 'inherit' });
copyFileSync(src('clean-architecture-layers.svg'), img('clean-architecture-layers.svg'));
copyFileSync(src('extensibility-diagram.svg'), img('extensibility-diagram.svg'));

// Exactly three tabs: unified Class Diagram, Layers, Extensibility.
const tabs = [
  ...model.views.map((v) => ({ label: v.label, title: `class-${v.id}`, id: v.id, tall: true, file: img(`class-${v.id}.svg`) })),
  { label: 'Layers', title: 'clean-architecture-layers', tall: false, file: img('clean-architecture-layers.svg') },
  { label: 'Extensibility', title: 'extensibility-diagram', tall: false, file: img('extensibility-diagram.svg') },
];

const embedded = tabs.map(({ file, ...tab }) => {
  const svg = readFileSync(file, 'utf8');
  return { ...tab, svg: svg.slice(svg.indexOf('<svg')) };
});
const template = readFileSync(path.join(tools, 'viewer.template.html'), 'utf8');
const html = template.replace('/*__SVGS__*/[]', () => JSON.stringify(embedded).replace(/<\//g, '<\\/'));
writeFileSync(path.join(diagrams, 'viewer.html'), html);
console.log(`Wrote viewer.html (${Math.round(html.length / 1024)} KB) with ${embedded.length} diagram(s)`);
