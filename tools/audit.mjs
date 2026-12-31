#!/usr/bin/env node
// Babynou code audit: catches the mistakes a single-file app is prone to.
// Run: node tools/audit.mjs        (exit code 1 when there are errors)
//
// ERRORS (must fix)
//   css-shadow    a new bare `.x{}` rule further down restyles a class another component already uses (`.y .x`)
//   css-clash     the same simple class (e.g. `.mcb`) is styled in two separate places with
//                 different values for the same property, so the later one silently changes the first
//   dup-function  a function is declared twice; the second one replaces the first everywhere
//   dup-const     a top-level const/let is declared twice (a syntax error at load)
//   no-handler    a button has data-act="x" but nothing handles action "x", so the tap does nothing
//   i18n-clash    a translation key is listed twice with different translations; only the first is used
//   js-syntax     the main script doesn't parse
// WARNINGS (review)
//   css-unused    a class is styled but never used in the markup or code
//   unused-handler an action is handled but no button uses it
//
// Intentional exceptions go in tools/audit-allow.json: { "css-clash": [".foo"], "no-handler": ["bar"], ... }

import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import os from 'node:os';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
let allow = {};
try { allow = JSON.parse(fs.readFileSync(path.join(root, 'tools/audit-allow.json'), 'utf8')); } catch {}
const allowed = (kind, name) => (allow[kind] || []).includes(name);

const lineOf = idx => html.slice(0, idx).split('\n').length;
const errors = [], warnings = [];
const err = (kind, name, msg) => { if (!allowed(kind, name)) errors.push(`${kind.padEnd(14)} ${msg}`); };
const warn = (kind, name, msg) => { if (!allowed(kind, name)) warnings.push(`${kind.padEnd(14)} ${msg}`); };

/* ---------------- CSS ---------------- */
const styleOpen = html.indexOf('<style>'), styleClose = html.indexOf('</style>', styleOpen);
const cssStart = styleOpen + '<style>'.length;
const css = html.slice(cssStart, styleClose);

// Walk the CSS, tracking @media/@supports nesting, and collect plain rules with their context.
const rules = [];
{
  const src = css.replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' ')); // keep offsets
  const ctx = []; let i = 0, buf = '', bufStart = 0;
  while (i < src.length) {
    const ch = src[i];
    if (ch === '{') {
      const head = buf.trim();
      if (head.startsWith('@')) { ctx.push(head.replace(/\s+/g, ' ')); buf = ''; i++; bufStart = i; continue; }
      const close = src.indexOf('}', i);
      const body = src.slice(i + 1, close);
      rules.push({ selector: head, body, ctx: ctx.join(' > '), line: lineOf(cssStart + bufStart + (buf.length - buf.trimStart().length)) });
      i = close + 1; buf = ''; bufStart = i; continue;
    }
    if (ch === '}') { ctx.pop(); i++; buf = ''; bufStart = i; continue; }
    if (!buf) bufStart = i;
    buf += ch; i++;
  }
}
const props = body => {
  const out = {};
  body.split(';').forEach(d => { const k = d.indexOf(':'); if (k > 0) out[d.slice(0, k).trim().toLowerCase()] = d.slice(k + 1).trim().replace(/\s*!important$/, ''); });
  return out;
};
// A "simple" selector is just one class, optionally with pseudo-classes, e.g. `.mcb` or `.mcb:hover`.
const simple = new Map();   // ".mcb" -> [{line, ctx, props}]
for (const r of rules) {
  for (const sel of r.selector.split(',').map(s => s.trim())) {
    const m = sel.match(/^(\.[A-Za-z_][\w-]*)$/);
    if (!m) continue;
    const key = m[1] + (r.ctx ? `  @ ${r.ctx}` : '');
    if (!simple.has(key)) simple.set(key, []);
    simple.get(key).push({ line: r.line, props: props(r.body) });
  }
}
for (const [key, defs] of simple) {
  if (defs.length < 2) continue;
  const cls = key.split('  @ ')[0];
  for (let a = 0; a < defs.length; a++) for (let b = a + 1; b < defs.length; b++) {
    const A = defs[a], B = defs[b];
    if (Math.abs(A.line - B.line) < 3) continue;          // same spot, written as two lines on purpose
    const clash = Object.keys(A.props).filter(p => p in B.props && A.props[p] !== B.props[p]);
    const both = Object.keys(A.props).filter(p => p in B.props);
    if (clash.length) err('css-clash', cls, `${key} is styled at lines ${A.line} and ${B.line} with different ${clash.join(', ')}`);
    else if (both.length === 0 && B.line - A.line > 80) warn('css-split', cls, `${key} is styled in two far-apart places (lines ${A.line} and ${B.line}); is it the same component?`);
  }
}

// Shadowing: a bare `.x{...}` rule far away from another component's `.y .x{...}` rules usually means two
// different things got the same class name (the Trends bug: a month-card `.mcb` badge restyled the Trends `.mc .mcb`).
const BOX = ['width','height','border-radius','background','display','position','font-size','padding','margin','flex','grid-template-columns'];
{
  const bare = new Map(), nested = new Map();
  for (const r of rules) for (const sel of r.selector.split(',').map(x => x.trim())) {
    const last = sel.split(/[\s>+~]+/).pop();
    const m = last.match(/^\.([A-Za-z_][\w-]*)(?::[\w-]+(?:\([^)]*\))?)*$/); if (!m) continue;
    const c = m[1];
    if (/^\.[A-Za-z_][\w-]*$/.test(sel) && !r.ctx) (bare.get(c) || bare.set(c, []).get(c)).push({ line: r.line, props: props(r.body) });
    else if (/[\s>+~]/.test(sel)) (nested.get(c) || nested.set(c, []).get(c)).push({ line: r.line, sel });
  }
  for (const [c, bs] of bare) {
    const ns = nested.get(c); if (!ns) continue;
    for (const b of bs) {
      // Only a bare rule added AFTER (further down than) the other component's rules: adjusting a component
      // further down (".covhd .vitals" after ".vitals") is normal; a new generic ".x" below "... .x" is the bug.
      const earlier = ns.filter(n => b.line - n.line > 80);
      const near = ns.some(n => Math.abs(n.line - b.line) <= 80);
      const boxy = Object.keys(b.props).filter(p => BOX.includes(p));
      if (earlier.length && !near && boxy.length >= 2) err('css-shadow', '.' + c, `.${c} at line ${b.line} sets ${boxy.join(', ')} for every .${c}, but "${earlier[0].sel}" (line ${earlier[0].line}) already uses .${c} for something else`);
    }
  }
}

// Classes styled anywhere vs classes used anywhere outside the <style> block.
const styledClasses = new Set();
for (const r of rules) for (const m of r.selector.matchAll(/\.([A-Za-z_][\w-]*)/g)) styledClasses.add(m[1]);
const code = html.slice(0, styleOpen) + html.slice(styleClose);
const usedWords = new Set(code.match(/[A-Za-z_][\w-]*/g));
for (const c of styledClasses) {
  if (usedWords.has(c)) continue;
  // dynamic class names built like `st-${x}`, `blur-${...}`: accept when the prefix is used with ${
  const prefix = c.replace(/-[^-]+$/, '-');
  if (prefix !== c && (code.includes(prefix + '${') || code.includes(`'${prefix}'+`) || code.includes(`"${prefix}"+`) || code.includes(`'${prefix}' +`))) continue;
  warn('css-unused', c, `.${c} is styled but never used`);
}

/* ---------------- JavaScript ---------------- */
const scripts = [...html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/g)];
const main = scripts.sort((a, b) => b[1].length - a[1].length)[0];
const js = main[1], jsStart = main.index + main[0].indexOf(main[1]);
{
  const tmp = path.join(os.tmpdir(), 'babynou-audit.mjs');
  fs.writeFileSync(tmp, js);
  try { execFileSync(process.execPath, ['--check', tmp], { stdio: 'pipe' }); }
  catch (e) { err('js-syntax', 'main', String(e.stderr || e.message).split('\n').slice(0, 4).join(' | ')); }
}
// duplicate top-level function / const / let
const decl = new Map();
for (const m of js.matchAll(/^(?:async\s+)?function\s+([A-Za-z_$][\w$]*)\s*\(/gm)) {
  const n = m[1]; (decl.get('f:' + n) || decl.set('f:' + n, []).get('f:' + n)).push(lineOf(jsStart + m.index));
}
for (const m of js.matchAll(/^(?:const|let)\s+([A-Za-z_$][\w$]*)\s*=/gm)) {
  const n = m[1]; (decl.get('c:' + n) || decl.set('c:' + n, []).get('c:' + n)).push(lineOf(jsStart + m.index));
}
for (const [k, lines] of decl) if (lines.length > 1) {
  const [t, n] = [k[0], k.slice(2)];
  if (t === 'f') err('dup-function', n, `function ${n} is declared ${lines.length} times (lines ${lines.join(', ')}); only the last one runs`);
  else err('dup-const', n, `${n} is declared ${lines.length} times at top level (lines ${lines.join(', ')})`);
}

// data-act values used vs handled
const acts = new Map();
for (const m of html.matchAll(/data-act=\\?["']([A-Za-z_][\w-]*)\\?["']/g)) if (!acts.has(m[1])) acts.set(m[1], lineOf(m.index));
const handled = new Set();
for (const m of js.matchAll(/\ba\s*===\s*['"]([A-Za-z_][\w-]*)['"]/g)) handled.add(m[1]);
for (const m of js.matchAll(/case\s+['"]([A-Za-z_][\w-]*)['"]\s*:/g)) handled.add(m[1]);
for (const [a, line] of acts) if (!handled.has(a)) err('no-handler', a, `data-act="${a}" (line ${line}) has no handler`);
for (const a of handled) if (!acts.has(a) && !new RegExp(`['"\`]${a}['"\`]`).test(html.replace(new RegExp(`a\\s*===\\s*['"]${a}['"]`, 'g'), ''))) warn('unused-handler', a, `action "${a}" is handled but no button uses it`);

// translation table: duplicate keys with different values (object literal keeps the LAST one)
{
  const i = js.indexOf('const I18D={');
  if (i >= 0) {
    let depth = 0, j = i + 'const I18D='.length, inStr = null;
    for (; j < js.length; j++) {
      const ch = js[j];
      if (inStr) { if (ch === '\\') j++; else if (ch === inStr) inStr = null; continue; }
      if (ch === '"' || ch === "'") inStr = ch;
      else if (ch === '{') depth++;
      else if (ch === '}' && --depth === 0) break;
    }
    const lit = js.slice(i + 'const I18D='.length, j + 1);
    const seen = new Map();
    for (const m of lit.matchAll(/("(?:[^"\\]|\\.)*")\s*:\s*(\[[^\]]*\])/g)) {
      const k = JSON.parse(m[1]);
      if (seen.has(k) && seen.get(k) !== m[2]) err('i18n-clash', k, `translation for "${k.slice(0, 60)}" is listed twice with different text; the last one wins`);
      if (!seen.has(k)) seen.set(k, m[2]);
    }
  }
}

/* ---------------- report ---------------- */
const out = [];
if (errors.length) out.push(`ERRORS (${errors.length})`, ...errors.map(e => '  ' + e));
if (warnings.length && !process.argv.includes('--quiet')) out.push(`WARNINGS (${warnings.length})`, ...warnings.map(w => '  ' + w));
out.push(errors.length ? `\n✗ ${errors.length} error(s)` : `\n✓ no errors (${warnings.length} warning${warnings.length === 1 ? '' : 's'})`);
console.log(out.join('\n'));
process.exit(errors.length ? 1 : 0);
