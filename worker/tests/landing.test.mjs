import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const read = f => readFileSync(new URL(`../../landing/${f}`, import.meta.url), 'utf8');
/** Runs en.js as a browser with these languages would, and returns the language it picks and its translations. */
const run = (languages, saved = null) => {
  const document = { documentElement: { style: {} }, addEventListener() {} };
  const EN = vm.runInNewContext(`${read('assets/en.js')};EN`, { document, navigator: { languages }, localStorage: { getItem: () => saved } });
  return { EN, lang: document.documentElement.lang };
};

test('landing page: the browser picks the language, the visitor can override it', () => {
  assert.equal(run(['vi-VN', 'en']).lang, 'vi');
  assert.equal(run(['en-US', 'vi']).lang, 'vi');
  assert.equal(run(['en-US']).lang, 'en');
  assert.equal(run(['ja']).lang, 'en');
  assert.equal(run(['vi'], 'en').lang, 'en');
  assert.equal(run(['en'], 'vi').lang, 'vi');
});

test('landing page: every Vietnamese sentence has English, and no translation is left over', () => {
  const html = read('index.html').replaceAll('&#8209;', '\u2011');
  const texts = html.replace(/<(svg|pre).*?<\/\1>/gs, '<>').split(/<[^>]*>/);
  const attributes = [...html.matchAll(/ (?:alt|aria-label|content)="([^"]*)"/g)].map(m => m[1]);
  const used = new Set([...texts, ...attributes].map(t => t.trim()));
  const { EN } = run(['en']);
  assert.deepEqual([...used].filter(t => /[À-ỹ]/.test(t) && !EN[t]), []);
  assert.deepEqual(Object.keys(EN).filter(k => !used.has(k)), []);
});
