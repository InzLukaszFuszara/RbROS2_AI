import { Link } from 'react-router-dom';
import Markdown from '../components/Markdown.jsx';
import { useLang } from '../App.jsx';
import { textsOf } from '../i18n.js';
import { levels, tutorialsOf } from '../tutorials.js';

const QUICK_START = `\`\`\`bash
sudo apt install ros-jazzy-ros-base ros-jazzy-example-interfaces
source /opt/ros/jazzy/setup.bash
gem install rbros2
\`\`\``;

export default function Home() {
  const lang = useLang();
  const texts = textsOf(lang);
  const first = tutorialsOf(lang, 'basic')[0];

  return (
    <>
      <section className="p-4 p-md-5 mb-4 bg-body-tertiary rounded-3">
        <h1 className="display-5 fw-bold">{texts.heroTitle}</h1>
        <p className="lead col-lg-9">{texts.heroText}</p>
        <div className="col-lg-8"><Markdown>{QUICK_START}</Markdown></div>
        {first && <Link className="btn btn-primary btn-lg" to={`/${lang}/tutorial/${first.id}`}>{texts.start}</Link>}
      </section>

      <div className="row g-4">
        {levels(lang).map((level) => (
          <div className="col-md-4" key={level.id}>
            <div className="card h-100 shadow-sm">
              <div className="card-body">
                <h2 className="h4 card-title">
                  {level.name}{' '}
                  <span className={`badge text-bg-${level.badge}`}>{tutorialsOf(lang, level.id).length}</span>
                </h2>
                <p className="card-text">{level.description}</p>
                <ol className="small ps-3 mb-0">
                  {tutorialsOf(lang, level.id).slice(0, 5).map((t) => (
                    <li key={t.id}><Link to={`/${lang}/tutorial/${t.id}`}>{t.title}</Link></li>
                  ))}
                </ol>
              </div>
              <div className="card-footer bg-transparent border-0 pb-3">
                <Link className="btn btn-outline-primary" to={`/${lang}/level/${level.id}`}>{texts.allTutorials}</Link>
              </div>
            </div>
          </div>
        ))}
      </div>
    </>
  );
}
