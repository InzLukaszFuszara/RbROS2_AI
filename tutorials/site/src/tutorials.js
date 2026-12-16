// Loads every tutorial from ../../{pl,en}/{basic,intermediate,expert}/NN-slug/
// at build time: README.md (front matter + text) and its files (scripts, YAML,
// tutorial.feature).
import { textsOf } from './i18n.js';

const readmes = import.meta.glob('../../{pl,en}/{basic,intermediate,expert}/*/README.md', {
  query: '?raw', import: 'default', eager: true,
});
const files = import.meta.glob('../../{pl,en}/{basic,intermediate,expert}/*/*.{rb,yaml,feature}', {
  query: '?raw', import: 'default', eager: true,
});

const LEVEL_IDS = ['basic', 'intermediate', 'expert'];
const BADGES = { basic: 'success', intermediate: 'warning', expert: 'danger' };

// Levels with names and descriptions in +lang+.
export function levels(lang) {
  return LEVEL_IDS.map((id) => {
    const [name, description] = textsOf(lang).levels[id];
    return { id, name, description, badge: BADGES[id] };
  });
}

export const levelOf = (lang, id) => levels(lang).find((level) => level.id === id);

// Parses "---\nkey: value\n---\nbody".
function parseFrontMatter(text) {
  const match = /^---\n([\s\S]*?)\n---\n?/.exec(text);
  if (!match) return { meta: {}, body: text };
  const meta = {};
  for (const line of match[1].split('\n')) {
    const at = line.indexOf(':');
    if (at > 0) meta[line.slice(0, at).trim()] = line.slice(at + 1).trim();
  }
  return { meta, body: text.slice(match[0].length) };
}

function filesOf(dir) {
  const result = {};
  for (const [path, content] of Object.entries(files)) {
    if (path.startsWith(`${dir}/`)) result[path.slice(dir.length + 1)] = content;
  }
  return result;
}

export const TUTORIALS = Object.entries(readmes)
  .map(([path, text]) => {
    const dir = path.slice(0, path.lastIndexOf('/'));
    const [lang, level, slug] = dir.split('/').slice(-3);
    const { meta, body } = parseFrontMatter(text);
    return {
      id: `${level}/${slug}`,
      lang,
      level,
      slug,
      number: Number.parseInt(slug, 10),
      title: meta.title || slug,
      summary: meta.summary || '',
      body,
      files: filesOf(dir),
      repoPath: `tutorials/${lang}/${level}/${slug}`,
    };
  })
  .sort((a, b) => a.lang.localeCompare(b.lang)
    || LEVEL_IDS.indexOf(a.level) - LEVEL_IDS.indexOf(b.level)
    || a.number - b.number);

export const tutorialsIn = (lang) => TUTORIALS.filter((t) => t.lang === lang);

export const tutorialsOf = (lang, level) => tutorialsIn(lang).filter((t) => t.level === level);

export const findTutorial = (lang, level, slug) => tutorialsIn(lang).find((t) => t.level === level && t.slug === slug);

// The same tutorial (level and number) in another language.
export const counterpart = (tutorial, lang) => tutorialsOf(lang, tutorial.level).find((t) => t.number === tutorial.number);
