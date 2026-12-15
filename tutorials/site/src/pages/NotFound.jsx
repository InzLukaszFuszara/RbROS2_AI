import { Link } from 'react-router-dom';
import { useLang } from '../App.jsx';
import { textsOf } from '../i18n.js';

export default function NotFound() {
  const lang = useLang();
  const texts = textsOf(lang);
  return (
    <div className="text-center py-5">
      <h1>{texts.notFound}</h1>
      <Link to={`/${lang}`}>{texts.back}</Link>
    </div>
  );
}
