import Markdown from '../components/Markdown.jsx';
import readme from '../../../README.md?raw';

// tutorials/README.md: how the tutorials are organised and tested.
export default function About() {
  return <article className="tutorial-body col-lg-9"><Markdown>{readme}</Markdown></article>;
}
