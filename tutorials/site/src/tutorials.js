// Loads every tutorial from ../../{basic,intermediate,expert}/NN-slug/ at
// build time: README.md (front matter + text) and its files (scripts, YAML,
// tutorial.feature).

const readmes = import.meta.glob('../../{basic,intermediate,expert}/*/README.md', {
  query: '?raw', import: 'default', eager: true,
});
const files = import.meta.glob('../../{basic,intermediate,expert}/*/*.{rb,yaml,feature}', {
  query: '?raw', import: 'default', eager: true,
});

export const LEVELS = [
  { id: 'basic', name: 'Podstawowy', badge: 'success',
    description: 'Węzły, tematy, usługi, parametry, czas i executor - wszystko, czego potrzeba do pierwszego programu ROS 2 w Ruby.' },
  { id: 'intermediate', name: 'Średnio zaawansowany', badge: 'warning',
    description: 'Akcje, węzły zarządzane, grupy callbacków, parametry innych węzłów i wiadomości generyczne.' },
  { id: 'expert', name: 'Ekspercki', badge: 'danger',
    description: 'WaitSet, własne Waitable, kontenery komponentów, czas symulowany i zdarzenia QoS.' },
];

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
    const [level, slug] = dir.split('/').slice(-2);
    const { meta, body } = parseFrontMatter(text);
    return {
      id: `${level}/${slug}`,
      level,
      slug,
      number: Number.parseInt(slug, 10),
      title: meta.title || slug,
      summary: meta.summary || '',
      body,
      files: filesOf(dir),
      repoPath: `tutorials/${level}/${slug}`,
    };
  })
  .sort((a, b) => LEVELS.findIndex((l) => l.id === a.level) - LEVELS.findIndex((l) => l.id === b.level)
    || a.number - b.number);

export const levelOf = (id) => LEVELS.find((level) => level.id === id);

export const tutorialsOf = (levelId) => TUTORIALS.filter((t) => t.level === levelId);

export const findTutorial = (level, slug) => TUTORIALS.find((t) => t.level === level && t.slug === slug);
