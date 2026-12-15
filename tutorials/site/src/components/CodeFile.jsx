import { useState } from 'react';
import Markdown, { fence } from './Markdown.jsx';

const LANGUAGES = { rb: 'ruby', yaml: 'yaml', feature: 'gherkin' };

export function languageOf(name) {
  return LANGUAGES[name.split('.').pop()] || '';
}

// A file of the tutorial with its name and a copy button.
export default function CodeFile({ name, content }) {
  const [copied, setCopied] = useState(false);
  const copy = async () => {
    await navigator.clipboard.writeText(content);
    setCopied(true);
    setTimeout(() => setCopied(false), 1500);
  };

  return (
    <div className="card code-file mb-3">
      <div className="card-header d-flex justify-content-between align-items-center py-1">
        <code className="text-body">{name}</code>
        <button type="button" className="btn btn-sm btn-outline-secondary" onClick={copy}>
          {copied ? 'Skopiowano' : 'Kopiuj'}
        </button>
      </div>
      <div className="card-body p-0">
        <Markdown>{fence(languageOf(name), content)}</Markdown>
      </div>
    </div>
  );
}
