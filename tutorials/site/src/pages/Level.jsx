import { Link, useParams } from 'react-router-dom';
import NotFound from './NotFound.jsx';
import { useLang } from '../App.jsx';
import { textsOf } from '../i18n.js';
import { levelOf, tutorialsOf } from '../tutorials.js';

export default function Level() {
  const lang = useLang();
  const level = levelOf(lang, useParams().level);
  if (!level) return <NotFound />;

  return (
    <>
      <h1 className="mb-2">{textsOf(lang).level}: {level.name}</h1>
      <p className="lead">{level.description}</p>
      <div className="list-group">
        {tutorialsOf(lang, level.id).map((t) => (
          <Link key={t.id} className="list-group-item list-group-item-action py-3" to={`/${lang}/tutorial/${t.id}`}>
            <div className="d-flex align-items-baseline gap-3">
              <span className={`badge rounded-pill text-bg-${level.badge}`}>{t.number}</span>
              <div>
                <div className="fw-semibold">{t.title}</div>
                <div className="small text-body-secondary">{t.summary}</div>
              </div>
            </div>
          </Link>
        ))}
      </div>
    </>
  );
}
