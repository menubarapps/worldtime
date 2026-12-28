#!/usr/bin/env node
// Generates the release list in changelog.html from CHANGELOG.md.
// Usage: node build-changelog.mjs   (no dependencies)
//
// Same CHANGELOG.md format as the other menu bar apps, rendered into this site's (Cfbar-style) markup.
// Replaces everything between <!-- changelog:start --> and <!-- changelog:end -->.

import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const dir = dirname(fileURLToPath(import.meta.url));
const mdPath = join(dir, 'CHANGELOG.md');
const htmlPath = join(dir, 'changelog.html');

const TONES = ['violet', 'sky', 'teal', 'orange', 'pink', 'aqua'];
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const inline = s => esc(s).replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/`(.+?)`/g, '<span class="mono">$1</span>');

function fail(msg) { console.error(`CHANGELOG.md: ${msg}`); process.exit(1); }

function parse(md) {
  const releases = [];
  let rel = null, group = null;
  for (const raw of md.split('\n')) {
    const line = raw.trimEnd();
    let m;
    if ((m = line.match(/^##\s+(\S+)\s+[—–-]\s+(\d{4})-(\d{2})-(\d{2})\s*$/))) {
      rel = { version: m[1], iso: `${m[2]}-${m[3]}-${m[4]}`, date: `${MONTHS[+m[3] - 1]} ${+m[4]}, ${m[2]}`, meta: {}, groups: [] };
      releases.push(rel); group = null;
    } else if (!rel) {
      continue; // preamble before the first release
    } else if ((m = line.match(/^###\s+(.+)$/))) {
      group = { name: m[1].trim(), items: [] }; rel.groups.push(group);
    } else if ((m = line.match(/^-\s+(.+)$/))) {
      if (!group) fail(`bullet outside a ### group in ${rel.version}`);
      group.items.push(m[1]);
    } else if (!group && (m = line.match(/^(label|tone|icon|title|summary):\s*(.+)$/))) {
      rel.meta[m[1]] = m[2].trim();
    }
  }
  if (!releases.length) fail('no "## version — YYYY-MM-DD" headings found');
  for (const r of releases) {
    const { tone = 'violet', icon = 'zap', title, summary = '' } = r.meta;
    if (!title) fail(`${r.version} is missing "title:"`);
    if (!TONES.includes(tone)) fail(`${r.version}: tone "${tone}" must be one of ${TONES.join(', ')}`);
    r.meta = { label: r.meta.label || title, tone, icon, title, summary };
  }
  return releases;
}

// Group kind badge: "Fixed" groups are orange, "Changed"/"Improved" violet, everything else "New".
function kind(name) {
  if (/fix/i.test(name)) return ['fixed', 'Fixed'];
  if (/chang|improv/i.test(name)) return ['improved', 'Improved'];
  return ['new', 'New'];
}

const svg = (icon, size) => `<svg width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><use href="#i-${esc(icon)}"/></svg>`;

// A bullet is "- **Lead.** Text.", optionally starting with an icon in braces: "- {coin} **Currency.** Text."
function renderItem(text, tone, icons) {
  let icon = 'check';
  const pre = text.match(/^\{([a-z-]+)\}\s*(.*)$/);
  if (pre) { icon = pre[1]; text = pre[2]; }
  if (!icons.has(icon)) fail(`icon "${icon}" has no <symbol id="i-${icon}"> in changelog.html`);
  const m = text.match(/^\*\*(.+?)\*\*\s*(.*)$/);
  const head = m ? `<div class="item__title">${inline(m[1].replace(/\.$/, ''))}</div>` : '';
  const body = m ? m[2] : text;
  return `                <li class="item">
                  <span class="b__dot tone--${tone}">${svg(icon, 14)}</span>
                  <div class="item__text">${head}${body ? `<p class="item__desc">${inline(body)}</p>` : ''}</div>
                </li>`;
}

function renderRelease(r, i, icons) {
  const { label, tone, icon, title, summary } = r.meta;
  if (!icons.has(icon)) fail(`${r.version}: icon "${icon}" has no <symbol id="i-${icon}"> in changelog.html`);
  const id = `v${r.version}`;
  const groups = r.groups.map(g => {
    const [k, kLabel] = kind(g.name);
    const tag = g.name.toLowerCase() === kLabel.toLowerCase() ? '' : `<span class="label">${esc(g.name)}</span>`;
    return `            <div class="group">
              <div class="group__head"><span class="kind kind--${k}">${kLabel}</span>${tag}</div>
              <ul class="items">
${g.items.map(t => renderItem(t, tone, icons)).join('\n')}
              </ul>
            </div>`;
  }).join('\n\n');
  return `        <article class="release" id="${esc(id)}" data-reveal>
          <div class="release__rail">
            <a class="release__ver" href="#${esc(id)}">${esc(r.version)}</a>
            <time class="release__date" datetime="${r.iso}">${r.date}</time>${i === 0 ? '\n            <span class="badge badge--latest">Latest</span>' : ''}
          </div>
          <div class="release__card">
            <div class="release__eyebrow"><span class="b__dot tone--${tone}">${svg(icon, 14)}</span><span class="label">${inline(label)}</span></div>
            <h2 class="release__title">${inline(title)}</h2>
            ${summary ? `<p class="release__summary">${inline(summary)}</p>` : ''}

${groups}
          </div>
        </article>
`;
}

const releases = parse(readFileSync(mdPath, 'utf8'));
const html = readFileSync(htmlPath, 'utf8');
const icons = new Set([...html.matchAll(/<symbol id="i-([a-z-]+)"/g)].map(m => m[1]));
const start = '<!-- changelog:start -->', end = '<!-- changelog:end -->';
const a = html.indexOf(start), b = html.indexOf(end);
if (a < 0 || b < 0 || b < a) fail('markers not found in changelog.html');

const body = releases.map((r, i) => renderRelease(r, i, icons)).join('\n');
writeFileSync(htmlPath, `${html.slice(0, a + start.length)}\n${body}        ${html.slice(b)}`);
console.log(`changelog.html: ${releases.length} release${releases.length === 1 ? '' : 's'} (${releases.map(r => r.version).join(', ')})`);
