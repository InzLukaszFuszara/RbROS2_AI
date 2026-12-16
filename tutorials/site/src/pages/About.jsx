import Markdown from '../components/Markdown.jsx';
import { useLang } from '../App.jsx';
import english from '../../../README.md?raw';
import polish from '../../../README.pl.md?raw';

// tutorials/README.md / README.pl.md: how the tutorials are organised and tested.
export default function About() {
  const readme = useLang() === 'pl' ? polish : english;
  return <article className="tutorial-body col-lg-9"><Markdown>{readme}</Markdown></article>;
}
