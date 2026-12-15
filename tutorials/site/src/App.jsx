import { useEffect, useState } from 'react';
import { Link, NavLink, Route, Routes, useLocation } from 'react-router-dom';
import Home from './pages/Home.jsx';
import Level from './pages/Level.jsx';
import Tutorial from './pages/Tutorial.jsx';
import About from './pages/About.jsx';
import NotFound from './pages/NotFound.jsx';
import { LEVELS } from './tutorials.js';

export const REPOSITORY = 'https://github.com/InzLukaszFuszara/RbROS2_AI';

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => { window.scrollTo(0, 0); }, [pathname]);
  return null;
}

function Navigation() {
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => { setOpen(false); }, [pathname]);

  return (
    <nav className="navbar navbar-expand-lg navbar-dark bg-dark sticky-top">
      <div className="container-xl">
        <Link className="navbar-brand fw-semibold" to="/">💎 rbros2 · tutoriale</Link>
        <button className="navbar-toggler" type="button" aria-label="Menu" aria-expanded={open}
          onClick={() => setOpen(!open)}>
          <span className="navbar-toggler-icon" />
        </button>
        <div className={`collapse navbar-collapse${open ? ' show' : ''}`}>
          <ul className="navbar-nav me-auto">
            {LEVELS.map((level) => (
              <li className="nav-item" key={level.id}>
                <NavLink className="nav-link" to={`/poziom/${level.id}`}>{level.name}</NavLink>
              </li>
            ))}
            <li className="nav-item">
              <NavLink className="nav-link" to="/testy">Jak testujemy</NavLink>
            </li>
          </ul>
          <a className="btn btn-outline-light btn-sm" href={REPOSITORY}>GitHub</a>
        </div>
      </div>
    </nav>
  );
}

export default function App() {
  return (
    <>
      <ScrollToTop />
      <Navigation />
      <main className="container-xl py-4">
        <Routes>
          <Route path="/" element={<Home />} />
          <Route path="/poziom/:level" element={<Level />} />
          <Route path="/tutorial/:level/:slug" element={<Tutorial />} />
          <Route path="/testy" element={<About />} />
          <Route path="*" element={<NotFound />} />
        </Routes>
      </main>
      <footer className="border-top py-3 text-center text-body-secondary small">
        Tutoriale gemu <code>rbros2</code> · dokumentacja na licencji CC BY-SA 4.0, kod na licencji GPL-3.0
      </footer>
    </>
  );
}
