import { Link } from 'react-router-dom';

export default function NotFound() {
  return (
    <div className="text-center py-5">
      <h1>Nie ma takiej strony</h1>
      <Link to="/">Wróć do listy tutoriali</Link>
    </div>
  );
}
