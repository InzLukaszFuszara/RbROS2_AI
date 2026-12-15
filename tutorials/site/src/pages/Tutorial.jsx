import { Link, useParams } from 'react-router-dom';
import CodeFile from '../components/CodeFile.jsx';
import Markdown, { fence } from '../components/Markdown.jsx';
import NotFound from './NotFound.jsx';
import { REPOSITORY, useLang } from '../App.jsx';
import { textsOf } from '../i18n.js';
import { findTutorial, levelOf, tutorialsIn, tutorialsOf } from '../tutorials.js';

const INCLUDE = /<!--\s*file:\s*(\S+)\s*-->/g;

// Splits the README at <!-- file: NAME --> markers into text and files.
function sections(tutorial) {
  const parts = [];
  let last = 0;
  for (const match of tutorial.body.matchAll(INCLUDE)) {
    parts.push({ text: tutorial.body.slice(last, match.index) });
    parts.push({ file: match[1] });
    last = match.index + match[0].length;
  }
  parts.push({ text: tutorial.body.slice(last) });
  return parts;
}

function Sidebar({ tutorial }) {
  const { lang } = tutorial;
  const level = levelOf(lang, tutorial.level);
  return (
    <nav className="sidebar sticky-lg-top">
      <div className="small text-uppercase text-body-secondary fw-semibold mb-2">{level.name}</div>
      <ol className="list-unstyled small">
        {tutorialsOf(lang, level.id).map((t) => (
          <li key={t.id} className="mb-1">
            <Link className={t.id === tutorial.id ? 'fw-bold text-decoration-none' : 'text-decoration-none'}
              to={`/${lang}/tutorial/${t.id}`}>
              {t.number}. {t.title}
            </Link>
          </li>
        ))}
      </ol>
    </nav>
  );
}

function Pager({ tutorial }) {
  const all = tutorialsIn(tutorial.lang);
  const index = all.indexOf(tutorial);
  const [previous, next] = [all[index - 1], all[index + 1]];
  const path = (t) => `/${t.lang}/tutorial/${t.id}`;
  return (
    <div className="d-flex justify-content-between gap-3 my-4">
      {previous ? <Link className="btn btn-outline-secondary" to={path(previous)}>← {previous.title}</Link> : <span />}
      {next ? <Link className="btn btn-primary" to={path(next)}>{next.title} →</Link> : <span />}
    </div>
  );
}

export default function Tutorial() {
  const lang = useLang();
  const { level, slug } = useParams();
  const tutorial = findTutorial(lang, level, slug);
  if (!tutorial) return <NotFound />;
  const texts = textsOf(lang);

  const feature = tutorial.files['tutorial.feature'];
  const runTest = `cd RbROS2_AI\nsource /opt/ros/jazzy/setup.bash\nbundle exec cucumber ${tutorial.repoPath}/tutorial.feature`;

  return (
    <div className="row g-4">
      <aside className="col-lg-3 order-lg-1 order-2"><Sidebar tutorial={tutorial} /></aside>
      <article className="col-lg-9 order-lg-2 order-1 tutorial-body">
        <nav aria-label="breadcrumb">
          <ol className="breadcrumb small">
            <li className="breadcrumb-item"><Link to={`/${lang}`}>{texts.tutorials}</Link></li>
            <li className="breadcrumb-item"><Link to={`/${lang}/level/${tutorial.level}`}>{levelOf(lang, tutorial.level).name}</Link></li>
            <li className="breadcrumb-item active">{tutorial.number}</li>
          </ol>
        </nav>
        <h1>{tutorial.title}</h1>
        <p className="lead">{tutorial.summary}</p>
        <p className="small">
          {texts.files}: <a href={`${REPOSITORY}/tree/main/${tutorial.repoPath}`}><code>{tutorial.repoPath}</code></a>
        </p>

        {sections(tutorial).map((part, i) => (part.file
          ? <CodeFile key={i} name={part.file} content={tutorial.files[part.file] ?? `${texts.missingFile} ${part.file}`} />
          : <Markdown key={i}>{part.text}</Markdown>))}

        {feature && (
          <section className="mt-5">
            <h2 className="h4">{texts.tested}</h2>
            <p>{texts.testedText}</p>
            <CodeFile name="tutorial.feature" content={feature} />
            <Markdown>{fence('bash', runTest)}</Markdown>
          </section>
        )}
        <Pager tutorial={tutorial} />
      </article>
    </div>
  );
}
