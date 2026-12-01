// Rebuilds the class diagram (SVG + PlantUML copy) from src/class-model.mjs and
// the self-contained interactive viewer (docs/diagrams/viewer.html).
//
// Usage (needs Node.js only):
//   cd docs/diagrams/tools
//   npm ci          # first time: installs the layout library (elkjs)
//   node build.mjs
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const tools = path.dirname(fileURLToPath(import.meta.url));
const diagrams = path.resolve(tools, '..');
const classSvg = path.join(diagrams, 'img', 'class-diagram.svg');

execFileSync(
  process.execPath,
  [
    path.join(tools, 'build-class-diagram.mjs'),
    path.join(diagrams, 'src', 'class-model.mjs'),
    classSvg,
    path.join(diagrams, 'src', 'class-diagram.puml'),
  ],
  { stdio: 'inherit' },
);

// One tab per diagram. `tall` diagrams open fitted to the width.
const tabs = [{ label: 'Class diagram (§4.1)', title: 'class-diagram', tall: true, file: classSvg }];

const embedded = tabs.map(({ file, ...tab }) => {
  const svg = readFileSync(file, 'utf8');
  return { ...tab, svg: svg.slice(svg.indexOf('<svg')) };
});
const template = readFileSync(path.join(tools, 'viewer.template.html'), 'utf8');
const html = template.replace('/*__SVGS__*/[]', JSON.stringify(embedded).replace(/<\//g, '<\\/'));
writeFileSync(path.join(diagrams, 'viewer.html'), html);
console.log(`Wrote viewer.html (${Math.round(html.length / 1024)} KB) with ${embedded.length} diagram(s)`);
