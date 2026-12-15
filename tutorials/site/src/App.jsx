import { useEffect, useState } from 'react';
import { Link, Navigate, NavLink, Outlet, Route, Routes, useLocation, useParams } from 'react-router-dom';
import Home from './pages/Home.jsx';
import Level from './pages/Level.jsx';
import Tutorial from './pages/Tutorial.jsx';
import About from './pages/About.jsx';
import NotFound from './pages/NotFound.jsx';
import { LANGUAGES, textsOf } from './i18n.js';
import { counterpart, findTutorial, levels } from './tutorials.js';

export const REPOSITORY = 'https://github.com/InzLukaszFuszara/RbROS2_AI';

// Language of the current page ("pl" or "en").
export function useLang() {
  const { lang } = useParams();
  return LANGUAGES.includes(lang) ? lang : 'pl';
}

function preferredLanguage() {
  return (navigator.language || '').toLowerCase().startsWith('pl') ? 'pl' : 'en';
}

// Path of the current page in the other language.
function switchedPath(pathname, lang, other) {
  const match = /^\/[a-z]{2}\/tutorial\/([^/]+)\/([^/]+)/.exec(pathname);
  if (match) {
    const tutorial = findTutorial(lang, match[1], match[2]);
    const target = tutorial && counterpart(tutorial, other);
    return target ? `/${other}/tutorial/${target.id}` : `/${other}`;
  }
  return pathname.replace(/^\/[a-z]{2}/, `/${other}`);
}

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => { window.scrollTo(0, 0); }, [pathname]);
  return null;
}

function Navigation({ lang }) {
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => { setOpen(false); }, [pathname]);
  const texts = textsOf(lang);
  const other = lang === 'pl' ? 'en' : 'pl';

  return (
    <nav className="navbar navbar-expand-lg navbar-dark bg-dark sticky-top">
      <div className="container-xl">
        <Link className="navbar-brand fw-semibold" to={`/${lang}`}>💎 {texts.brand}</Link>
        <button className="navbar-toggler" type="button" aria-label="Menu" aria-expanded={open}
          onClick={() => setOpen(!open)}>
          <span className="navbar-toggler-icon" />
        </button>
        <div className={`collapse navbar-collapse${open ? ' show' : ''}`}>
          <ul className="navbar-nav me-auto">
            {levels(lang).map((level) => (
              <li className="nav-item" key={level.id}>
                <NavLink className="nav-link" to={`/${lang}/level/${level.id}`}>{level.name}</NavLink>
              </li>
            ))}
            <li className="nav-item">
              <NavLink className="nav-link" to={`/${lang}/testing`}>{texts.testing}</NavLink>
            </li>
          </ul>
          <div className="d-flex gap-2">
            <Link className="btn btn-light btn-sm" to={switchedPath(pathname, lang, other)} hrefLang={other}
              title={texts.switchTo}>
              {other.toUpperCase()}
            </Link>
            <a className="btn btn-outline-light btn-sm" href={REPOSITORY}>GitHub</a>
          </div>
        </div>
      </div>
    </nav>
  );
}

function Layout() {
  const lang = useLang();
  const { lang: given } = useParams();
  useEffect(() => { document.documentElement.lang = lang; }, [lang]);
  if (given !== lang) return <Navigate to={`/${preferredLanguage()}`} replace />;

  return (
    <>
      <ScrollToTop />
      <Navigation lang={lang} />
      <main className="container-xl py-4"><Outlet /></main>
      <footer className="border-top py-3 text-center text-body-secondary small">{textsOf(lang).footer}</footer>
    </>
  );
}

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<Navigate to={`/${preferredLanguage()}`} replace />} />
      <Route path="/:lang" element={<Layout />}>
        <Route index element={<Home />} />
        <Route path="level/:level" element={<Level />} />
        <Route path="tutorial/:level/:slug" element={<Tutorial />} />
        <Route path="testing" element={<About />} />
        <Route path="*" element={<NotFound />} />
      </Route>
    </Routes>
  );
}
