// Reads Dart sources and lists their top-level types: kind, supertypes and member
// names. It is a light text scanner (no Dart analyzer), enough for the name check
// in check-model.mjs because the code base is formatted with `dart format`.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import path from 'node:path';

/** Replaces comments and string contents by spaces, keeping offsets and newlines. */
export function blank(src) {
  let out = '';
  let i = 0;
  while (i < src.length) {
    const c = src[i];
    const n = src[i + 1];
    if (c === '/' && n === '/') {
      while (i < src.length && src[i] !== '\n') { out += ' '; i++; }
    } else if (c === '/' && n === '*') {
      while (i < src.length && !(src[i] === '*' && src[i + 1] === '/')) { out += src[i] === '\n' ? '\n' : ' '; i++; }
      out += '  ';
      i += 2;
    } else if (c === "'" || c === '"') {
      const triple = src.startsWith(c.repeat(3), i);
      const quote = triple ? c.repeat(3) : c;
      const raw = src[i - 1] === 'r';
      out += quote;
      i += quote.length;
      while (i < src.length && !src.startsWith(quote, i)) {
        if (!raw && src[i] === '\\') { out += '  '; i += 2; continue; }
        if (!triple && src[i] === '\n') break;
        out += src[i] === '\n' ? '\n' : ' ';
        i++;
      }
      out += quote;
      i += quote.length;
    } else {
      out += c;
      i++;
    }
  }
  return out;
}

function walk(dir, out = []) {
  for (const name of readdirSync(dir)) {
    if (name === '.dart_tool' || name === 'build' || name === 'node_modules') continue;
    const p = path.join(dir, name);
    if (statSync(p).isDirectory()) walk(p, out);
    else if (name.endsWith('.dart')) out.push(p);
  }
  return out;
}

const DECL = /^((?:abstract|base|final|interface|sealed|mixin)\s+)*(class|enum|mixin|typedef|extension\s+type)\s+(\w+)/gm;

/** Splits `text` at top-level commas (ignoring commas inside <>, () and []). */
function splitTop(text) {
  const parts = [];
  let depth = 0;
  let cur = '';
  for (const c of text) {
    if ('<([{'.includes(c)) depth++;
    if ('>)]}'.includes(c)) depth--;
    if (c === ',' && depth === 0) { parts.push(cur.trim()); cur = ''; } else cur += c;
  }
  if (cur.trim()) parts.push(cur.trim());
  return parts;
}

const baseName = (t) => t.replace(/<[\s\S]*$/, '').trim();

/** Header of a declaration: from the keyword to the first `{` or `;` at depth 0. */
function parseHeader(src, start) {
  let depth = 0;
  let i = start;
  for (; i < src.length; i++) {
    const c = src[i];
    if (c === '(' || c === '<' || c === '[') depth++;
    else if (c === ')' || c === '>' || c === ']') depth--;
    else if ((c === '{' || c === ';') && depth <= 0) break;
  }
  return { text: src.slice(start, i).replace(/\s+/g, ' ').trim(), end: i };
}

function bodyOf(src, open) {
  let depth = 0;
  for (let i = open; i < src.length; i++) {
    if (src[i] === '{') depth++;
    else if (src[i] === '}' && --depth === 0) return { body: src.slice(open + 1, i), end: i };
  }
  return { body: src.slice(open + 1), end: src.length };
}

/** Member headers at depth 0 of a class body: fields, methods, getters, constructors. */
export function members(body) {
  const out = [];
  let depth = 0;
  let cur = '';
  let skipExpr = false;
  for (let i = 0; i < body.length; i++) {
    const c = body[i];
    if (skipExpr) {
      if ('({['.includes(c)) depth++;
      else if (')}]'.includes(c)) depth--;
      else if (c === ';' && depth === 0) { skipExpr = false; out.push(cur.replace(/\s+/g, ' ').trim()); cur = ''; }
      continue;
    }
    if (depth === 0 && c === '=' && body[i + 1] === '>') { skipExpr = true; continue; }
    if (depth === 0 && c === '{') {
      let d = 0;
      let j = i;
      for (; j < body.length; j++) {
        if (body[j] === '{') d++;
        else if (body[j] === '}' && --d === 0) break;
      }
      out.push(cur.replace(/\s+/g, ' ').trim());
      cur = '';
      i = j;
      continue;
    }
    if ('(['.includes(c)) depth++;
    if (')]'.includes(c)) depth--;
    if (depth === 0 && c === ';') { out.push('#NB ' + cur.replace(/\s+/g, ' ').trim()); cur = ''; continue; }
    cur += c;
  }
  // '#P ' marks @protected members, '#NB ' members declared without a body
  return out
    .filter((m) => m.replace('#NB ', '').trim())
    .map((m) => {
      const prot = m.includes('@protected');
      const plain = m.replace(/@\w+(\([^)]*\))?\s*/g, '').trim();
      return (prot ? '#P ' : '') + plain;
    });
}

const MODIFIERS = new Set(['static', 'const', 'final', 'late', 'var', 'covariant', 'external', 'abstract']);

/** Splits `Type name` at the last top-level space; returns { type, name }. */
function typeAndName(text) {
  let depth = 0;
  let cut = -1;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if ('<([{'.includes(c)) depth++;
    else if ('>)]}'.includes(c)) depth--;
    else if (c === ' ' && depth === 0) cut = i;
  }
  return cut < 0 ? { type: '', name: text.trim() } : { type: text.slice(0, cut).trim(), name: text.slice(cut + 1).trim() };
}

/**
 * Parses one member header of `className` (see members()). Returns null for
 * constructors, operators and the members every class has (hashCode, toString).
 * { kind: 'field' | 'getter' | 'method', name, type, params: [{name, type}], isStatic,
 *   isPrivate, isAbstract, isProtected }
 */
export function parseMember(raw, className) {
  let h = raw;
  const isProtected = h.startsWith('#P ');
  if (isProtected) h = h.slice(3);
  const noBody = h.startsWith('#NB ');
  if (noBody) h = h.slice(4);
  h = h.trim();
  if (!h || /^operator\b|\boperator\s*[=<>+\-*/%~\[]/.test(h) || /\b(hashCode|toString)\b/.test(h.split('(')[0])) return null;
  if (/^(const\s+)?(factory\s+)?[A-Z]\w*(\.\w+)?\s*\(/.test(h) && new RegExp(`^(const\\s+)?(factory\\s+)?${className}\\b`).test(h)) return null;
  if (/^(const\s+)?[A-Z]\w*\.\w+\s*\(/.test(h)) return null; // named constructor of another spelling
  // a record return type such as `(int, int) name()` would look like a parameter list
  // (the same goes for records inside generic arguments, `Result<(int, int), E> name()`)
  const records = [];
  {
    let out = '';
    let angle = 0;
    const lead = h.match(/^(static\s+)?/)[0].length;
    for (let i = 0; i < h.length; i++) {
      const c = h[i];
      if (c === '<') angle++;
      else if (c === '>' && h[i - 1] !== '=') angle--;
      if (c === '(' && (angle > 0 || i === lead)) {
        let d = 0, k = i;
        for (; k < h.length; k++) {
          if (h[k] === '(') d++;
          else if (h[k] === ')' && --d === 0) break;
        }
        records.push(h.slice(i, k + 1));
        out += `Record_${records.length - 1}_`;
        i = k;
      } else out += c;
    }
    h = out;
  }
  const fixType = (r) => (records.length && r.type ? { ...r, type: r.type.replace(/Record_(\d+)_/g, (_, i) => records[+i]) } : r);
  const flat = h.replace(/\bFunction\s*\([^)]*\)/g, 'Function');
  const words = (s) => s.trim().split(/\s+/);
  const mods = new Set();
  let rest = flat;
  for (;;) {
    const w = words(rest)[0];
    if (MODIFIERS.has(w)) { mods.add(w); rest = rest.slice(rest.indexOf(w) + w.length).trim(); } else break;
  }
  { // drop the initializer of a field (`= expr`), which may itself contain parentheses
    let d = 0;
    for (let i = 0; i < rest.length; i++) {
      const c = rest[i];
      if ('(<[{'.includes(c)) d++;
      else if (')>]}'.includes(c)) d--;
      else if (c === '=' && d === 0 && rest[i + 1] !== '>' && rest[i + 1] !== '=' && !'!<>='.includes(rest[i - 1] || ' ')) { rest = rest.slice(0, i).trim(); break; }
    }
  }
  const getter = rest.match(/^(.*?)\s*\bget\s+(\w+)$/);
  if (getter) {
    return fixType({ kind: 'getter', name: getter[2], type: getter[1].trim(), params: [], isStatic: mods.has('static'), isPrivate: getter[2].startsWith('_'), isAbstract: noBody, isProtected });
  }
  const paren = rest.indexOf('(');
  if (paren >= 0) {
    const head = rest.slice(0, paren).replace(/<[^<>]*(<[^<>]*>[^<>]*)*>\s*$/, '').trim();
    const { type, name } = typeAndName(head);
    // parameters come from the original text so that function-typed ones survive
    const open = h.indexOf('(', h.indexOf(name));
    let d = 0;
    let close = open;
    for (; close < h.length; close++) {
      if (h[close] === '(') d++;
      else if (h[close] === ')' && --d === 0) break;
    }
    const inner = h.slice(open + 1, close).replace(/^[\s,]*[{[]/, '').replace(/[}\]][\s,]*$/, '');
    const params = [];
    for (const part of splitTop(inner)) {
      let p = part.replace(/\brequired\b/g, '').replace(/\bcovariant\b/g, '').replace(/\s*=\s*[\s\S]*$/, '').trim();
      if (!p || /^(this|super)\./.test(p)) continue;
      const tn = typeAndName(p);
      params.push({ name: tn.name, type: tn.type });
    }
    return fixType({ kind: 'method', name, type, params, isStatic: mods.has('static'), isPrivate: name.startsWith('_'), isAbstract: noBody, isProtected });
  }
  const decl = rest.replace(/\s*=\s*[\s\S]*$/, '').trim();
  const tn = typeAndName(decl);
  return fixType({ kind: 'field', name: tn.name, type: tn.type, params: [], isStatic: mods.has('static'), isConst: mods.has('const'), isPrivate: tn.name.startsWith('_'), isAbstract: false, isProtected });
}

/** Identifier a member header declares (method, getter or field); '' for constructors. */
export function memberName(header, className = '') {
  return parseMember(header, className)?.name || '';
}

/** Scans the given directories; returns Map<typeName, info>. */
export function scan(dirs) {
  const types = new Map();
  for (const dir of dirs) {
    for (const file of walk(dir)) {
      const src = blank(readFileSync(file, 'utf8'));
      DECL.lastIndex = 0;
      let m;
      while ((m = DECL.exec(src))) {
        const [whole, , keyword, name] = m;
        if (keyword === 'typedef') {
          types.set(name, { name, file, kind: 'typedef', mods: [], supers: { extends: [], with: [], implements: [] }, superTypes: {}, members: [], values: [], body: '' });
          continue;
        }
        const { text, end } = parseHeader(src, m.index);
        const mods = whole.split(/\s+/).filter((w) => ['abstract', 'base', 'final', 'interface', 'sealed', 'mixin'].includes(w));
        const after = text.slice(text.indexOf(name) + name.length);
        let rest = after;
        let typeParams = '';
        if (rest.startsWith('<')) {
          let d = 0;
          let k = 0;
          for (; k < rest.length; k++) {
            if (rest[k] === '<') d++;
            else if (rest[k] === '>' && --d === 0) break;
          }
          typeParams = rest.slice(1, k).trim();
          rest = rest.slice(k + 1);
        }
        const supers = { extends: [], with: [], implements: [], on: [] };
        const superTypes = {};
        const re = /\b(extends|with|implements|on)\b/g;
        const marks = [...rest.matchAll(re)].map((x) => ({ kw: x[1], at: x.index }));
        let depthOK = marks.filter((x) => {
          const before = rest.slice(0, x.at);
          let d = 0;
          for (const c of before) { if (c === '<' || c === '(') d++; if (c === '>' || c === ')') d--; }
          return d === 0;
        });
        depthOK.forEach((x, k) => {
          const to = k + 1 < depthOK.length ? depthOK[k + 1].at : rest.length;
          const clause = rest.slice(x.at + x.kw.length, to).replace(/^\s*=\s*/, '');
          for (const raw of splitTop(clause)) {
            const b = baseName(raw);
            if (!b) continue;
            supers[x.kw].push(b);
            superTypes[b] = raw.replace(/\s+/g, ' ');
          }
        });
        let mem = [];
        let values = [];
        let text2 = '';
        if (src[end] === '{') {
          const { body } = bodyOf(src, end);
          text2 = body;
          if (keyword === 'enum') {
            let d = 0;
            let stop = body.length;
            for (let i = 0; i < body.length; i++) {
              if ('({<'.includes(body[i])) d++;
              else if (')}>'.includes(body[i])) d--;
              else if (body[i] === ';' && d === 0) { stop = i; break; }
            }
            values = splitTop(body.slice(0, stop)).map((v) => v.match(/^\s*(\w+)/)?.[1]).filter(Boolean);
            mem = members(body.slice(Math.min(stop + 1, body.length)));
          } else mem = members(body);
        }
        types.set(name, {
          name,
          file,
          kind: keyword === 'extension type' ? 'extension' : keyword,
          mods,
          header: text,
          typeParams,
          supers,
          superTypes,
          members: mem,
          values,
          body: text2 + ' ' + text,
        });
      }
    }
  }
  return types;
}
