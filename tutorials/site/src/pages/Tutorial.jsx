import { Link, useParams } from 'react-router-dom';
import CodeFile from '../components/CodeFile.jsx';
import Markdown, { fence } from '../components/Markdown.jsx';
import NotFound from './NotFound.jsx';
import { REPOSITORY } from '../App.jsx';
import { TUTORIALS, findTutorial, levelOf, tutorialsOf } from '../tutorials.js';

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
  const level = levelOf(tutorial.level);
  return (
    <nav className="sidebar sticky-lg-top">
      <div className="small text-uppercase text-body-secondary fw-semibold mb-2">{level.name}</div>
      <ol className="list-unstyled small">
        {tutorialsOf(level.id).map((t) => (
          <li key={t.id} className="mb-1">
            <Link className={t.id === tutorial.id ? 'fw-bold text-decoration-none' : 'text-decoration-none'}
              to={`/tutorial/${t.id}`}>
              {t.number}. {t.title}
            </Link>
          </li>
        ))}
      </ol>
    </nav>
  );
}

function Pager({ tutorial }) {
  const index = TUTORIALS.indexOf(tutorial);
  const [previous, next] = [TUTORIALS[index - 1], TUTORIALS[index + 1]];
  return (
    <div className="d-flex justify-content-between gap-3 my-4">
      {previous ? <Link className="btn btn-outline-secondary" to={`/tutorial/${previous.id}`}>← {previous.title}</Link> : <span />}
      {next ? <Link className="btn btn-primary" to={`/tutorial/${next.id}`}>{next.title} →</Link> : <span />}
    </div>
  );
}

export default function Tutorial() {
  const { level, slug } = useParams();
  const tutorial = findTutorial(level, slug);
  if (!tutorial) return <NotFound />;

  const feature = tutorial.files['tutorial.feature'];
  const runTest = `cd RbROS2_AI\nsource /opt/ros/jazzy/setup.bash\nbundle exec cucumber ${tutorial.repoPath}/tutorial.feature`;

  return (
    <div className="row g-4">
      <aside className="col-lg-3 order-lg-1 order-2"><Sidebar tutorial={tutorial} /></aside>
      <article className="col-lg-9 order-lg-2 order-1 tutorial-body">
        <nav aria-label="breadcrumb">
          <ol className="breadcrumb small">
            <li className="breadcrumb-item"><Link to="/">Tutoriale</Link></li>
            <li className="breadcrumb-item"><Link to={`/poziom/${tutorial.level}`}>{levelOf(tutorial.level).name}</Link></li>
            <li className="breadcrumb-item active">{tutorial.number}</li>
          </ol>
        </nav>
        <h1>{tutorial.title}</h1>
        <p className="lead">{tutorial.summary}</p>
        <p className="small">
          Pliki tutorialu: <a href={`${REPOSITORY}/tree/main/${tutorial.repoPath}`}><code>{tutorial.repoPath}</code></a>
        </p>

        {sections(tutorial).map((part, i) => (part.file
          ? <CodeFile key={i} name={part.file} content={tutorial.files[part.file] ?? `Brak pliku ${part.file}`} />
          : <Markdown key={i}>{part.text}</Markdown>))}

        {feature && (
          <section className="mt-5">
            <h2 className="h4">Sprawdzone testem</h2>
            <p>
              Ten scenariusz Cucumber wykonuje powyższe polecenia w prawdziwym środowisku ROS 2 Jazzy i
              sprawdza, czy wynik jest taki, jak opisano w tutorialu:
            </p>
            <CodeFile name="tutorial.feature" content={feature} />
            <Markdown>{fence('bash', runTest)}</Markdown>
          </section>
        )}
        <Pager tutorial={tutorial} />
      </article>
    </div>
  );
}
