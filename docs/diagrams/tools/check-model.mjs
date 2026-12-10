// Compares the class model (src/class-model.mjs) with the Dart sources.
//
//   node check-model.mjs [--src <dir>]...
//
// Reports (exit code 1 when any error is found):
//   - classes of the diagram that do not exist in the code;
//   - public classes of the code that the diagram neither draws nor lists as omitted;
//   - stereotypes, generic parameters, attributes and operations that differ from the code;
//   - inheritance/implementation arrows that the code does not have, and the ones it has
//     between two drawn classes that the diagram misses;
//   - aggregation, composition and "uses" arrows whose source never mentions the target;
//   - words that must not appear in the diagrams (the banned feature words, plan or finding IDs).
// Default source roots: the four packages under packages/*/lib and lib/ of this repository.
// `--src` adds roots, for example the lib/ of a branch that is not merged yet.
import { readdirSync, readFileSync, existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { blank, parseMember, scan } from './dart-scan.mjs';

const texts_ = new Map();
const fileText = (file) => {
  if (!texts_.has(file)) texts_.set(file, blank(readFileSync(file, 'utf8')));
  return texts_.get(file);
};

const tools = path.dirname(fileURLToPath(import.meta.url));
const diagrams = path.resolve(tools, '..');
const repo = path.resolve(diagrams, '..', '..');
const extra = [];
for (let i = 2; i < process.argv.length; i++) if (process.argv[i] === '--src') extra.push(path.resolve(process.argv[++i]));
const roots = [
  ...['hexa_engine', 'hexa_variants', 'hexa_application', 'hexa_adapters'].map((p) => path.join(repo, 'packages', p, 'lib')),
  path.join(repo, 'lib'),
  ...extra,
].filter((d) => existsSync(d));

const model = await import(pathToFileURL(path.join(diagrams, 'src', 'class-model.mjs')).href);
const code = scan(roots);
const errors = [];
const warnings = [];
const err = (m) => errors.push(m);

const baseName = (n) => n.replace(/<[\s\S]*$/, '');
const paramNames = (list) => {
  const out = [];
  let depth = 0, cur = '';
  for (const c of list + ',') {
    if ('<(['.includes(c)) depth++;
    if ('>)]'.includes(c)) depth--;
    if (c === ',' && depth === 0) { out.push(cur.trim().split(/\s+/)[0]); cur = ''; } else cur += c;
  }
  return out.filter(Boolean);
};
const wordIn = (text, w) => new RegExp(`\\b${w}\\b`).test(text);
const stereoOf = (t) => {
  if (t.kind === 'enum') return 'enum';
  if (t.mods.includes('interface')) return 'interface';
  if (t.mods.includes('abstract') && !t.mods.includes('final')) return 'abstract';
  if (t.mods.includes('sealed')) return 'abstract';
  return '';
};

// ---------------------------------------------------------------- 1. classes
const byId = Object.fromEntries(model.classes.map((c) => [c.id, c]));
const drawn = new Set();
const pending = [];
for (const c of model.classes) {
  if (c.names) {
    for (const n of c.names) {
      if (code.has(n)) drawn.add(n);
      else if (c.pending) pending.push(`${c.name}: ${n} (not in the sources read)`);
      else err(`"${n}" (in the box "${c.name}") does not exist in the code`);
    }
    if (c.pending) pending.push(`${c.name}: box still marked "to check"`);
    continue;
  }
  const n = baseName(c.name);
  const t = code.get(n);
  if (!t) { err(`class ${n} does not exist in the code`); continue; }
  drawn.add(n);
  if (n !== c.id) err(`class ${n}: id "${c.id}" differs from the name`);
  const want = stereoOf(t);
  const have = c.st === 'abstract' || c.st === 'interface' || c.st === 'enum' ? c.st : '';
  if (c.port && want !== 'interface') err(`${n}: marked as port but the code says ${want || 'class'}`);
  if (want !== have) err(`${n}: stereotype is «${have || 'class'}» but the code says «${want || 'class'}»`);
  // generic parameters
  const shown = c.name.includes('<') ? paramNames(c.name.slice(c.name.indexOf('<') + 1, c.name.lastIndexOf('>'))) : [];
  const real = t.typeParams ? paramNames(t.typeParams) : [];
  if (shown.join() !== real.join()) err(`${n}: type parameters <${shown}> differ from the code <${real}>`);
  // members
  if (t.kind === 'enum') {
    for (const v of c.attrs) if (!t.values.includes(v)) err(`${n}: enum value "${v}" is not in the code`);
    for (const v of t.values) if (!c.attrs.includes(v)) err(`${n}: enum value "${v}" is missing from the diagram`);
  }
  const names = new Map(); // code member name -> private?
  for (const raw of t.members) {
    const m = parseMember(raw, n);
    if (m) {
      const key = m.name.replace(/^_/, '');
      if (!names.has(key)) names.set(key, new Set());
      names.get(key).add(m.isPrivate);
    }
  }
  const lines = t.kind === 'enum' ? c.ops : [...c.attrs, ...c.ops];
  for (const line of lines) {
    const m = line.match(/^([+\-#])\s+(\w+)/);
    if (!m) { err(`${n}: cannot read the member line "${line}"`); continue; }
    const key = m[2].replace(/^_/, '');
    if (!names.has(key)) { err(`${n}: member "${m[2]}" is not in the code`); continue; }
    if (!names.get(key).has(m[1] === '-')) err(`${n}: member "${m[2]}" has visibility ${m[1]} but the code says ${names.get(key).has(true) ? 'private' : 'public'}`);
  }
}

// ---------------------------------------------------------------- 2. important classes missing
const omitted = new Set(Object.values(model.omitted || {}).flat());
for (const t of code.values()) {
  if (t.name.startsWith('_') || t.kind === 'typedef' || t.kind === 'extension') continue;
  if (!drawn.has(t.name) && !omitted.has(t.name)) err(`${t.name} (${path.relative(repo, t.file)}) is in the code but neither drawn nor listed as omitted`);
}
for (const o of omitted) if (!code.has(o)) warnings.push(`omitted name ${o} no longer exists in the code`);

// ---------------------------------------------------------------- 3. arrows
const have = new Set();
for (const [s, type, t] of model.rels) {
  const a = byId[s], b = byId[t];
  if (!a || !b) { err(`relation ${s} -> ${t}: unknown class`); continue; }
  const sn = a.names ? null : baseName(a.name), tn = b.names ? null : baseName(b.name);
  if (!sn || !tn) continue;
  have.add(`${sn}>${tn}`);
  const cs = code.get(sn);
  if (!cs) continue;
  if (type === 'impl') {
    if (!cs.supers.implements.includes(tn) && !cs.supers.with.includes(tn)) err(`arrow ${sn} implements ${tn}: not in the code`);
  } else if (type === 'ext') {
    if (!cs.supers.extends.includes(tn)) err(`arrow ${sn} inherits ${tn}: not in the code`);
  } else if (!wordIn(fileText(cs.file), tn)) {
    err(`arrow ${sn} ${type} ${tn}: the file of ${sn} never mentions ${tn}`);
  }
}
const grouped = new Set(model.classes.flatMap((c) => c.names || [])); // names inside one summary box
for (const n of drawn) {
  const t = code.get(n);
  for (const kind of ['extends', 'implements', 'with']) for (const base of t.supers[kind]) {
    if (grouped.has(n) || grouped.has(base)) continue;
    if (drawn.has(base) && !have.has(`${n}>${base}`)) err(`the code has ${n} ${kind} ${base} but the diagram has no arrow`);
  }
}

// ---------------------------------------------------------------- 4. forbidden words
const texts = [['class-model.mjs', JSON.stringify([model.classes, model.rels, model.views, model.notes, model.groups])]];
for (const dir of ['src', 'img']) {
  const d = path.join(diagrams, dir);
  if (existsSync(d)) for (const f of readdirSync(d)) if (/\.(svg|puml)$/.test(f)) texts.push([`${dir}/${f}`, readFileSync(path.join(d, f), 'utf8')]);
}
const FORBIDDEN = [[new RegExp('sol' + 'ver|sol' + 'vab', 'i'), 'a banned feature word'], [/\b(APP|TD|OD|L3)-\d+\b|\b[GKMQ]-\d{2}\b/, 'a plan or finding id']];
for (const [file, text] of texts) for (const [re, what] of FORBIDDEN) {
  const m = text.match(re);
  if (m) err(`${file}: mentions ${what} ("${m[0]}")`);
}

// ---------------------------------------------------------------- report
console.log(`checked ${model.classes.length} boxes, ${model.rels.length} arrows against ${code.size} types in ${roots.length} source roots`);
for (const w of warnings) console.log('warning: ' + w);
for (const p of pending) console.log('pending: ' + p);
for (const e of errors) console.log('error: ' + e);
console.log(errors.length ? `${errors.length} difference(s)` : 'the diagram and the code match');
process.exit(errors.length ? 1 : 0);
