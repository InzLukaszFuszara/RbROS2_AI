import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';
import rehypeHighlight from 'rehype-highlight';
import ruby from 'highlight.js/lib/languages/ruby';
import bash from 'highlight.js/lib/languages/bash';
import yaml from 'highlight.js/lib/languages/yaml';
import gherkin from 'highlight.js/lib/languages/gherkin';

const languages = { ruby, bash, sh: bash, yaml, gherkin };

const components = {
  table: (props) => <table className="table table-sm table-bordered" {...props} />,
  blockquote: (props) => <blockquote className="alert alert-info py-2" {...props} />,
};

export default function Markdown({ children }) {
  return (
    <ReactMarkdown
      remarkPlugins={[remarkGfm]}
      rehypePlugins={[[rehypeHighlight, { languages, detect: false }]]}
      components={components}
    >
      {children}
    </ReactMarkdown>
  );
}

// A fenced code block of the given language.
export function fence(language, code) {
  const ticks = code.includes('```') ? '````' : '```';
  return `${ticks}${language}\n${code.replace(/\n$/, '')}\n${ticks}`;
}
