import { Link, useParams } from 'react-router-dom';
import NotFound from './NotFound.jsx';
import { levelOf, tutorialsOf } from '../tutorials.js';

export default function Level() {
  const level = levelOf(useParams().level);
  if (!level) return <NotFound />;

  return (
    <>
      <h1 className="mb-2">Poziom: {level.name}</h1>
      <p className="lead">{level.description}</p>
      <div className="list-group">
        {tutorialsOf(level.id).map((t) => (
          <Link key={t.id} className="list-group-item list-group-item-action py-3" to={`/tutorial/${t.id}`}>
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
