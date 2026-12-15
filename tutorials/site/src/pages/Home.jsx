import { Link } from 'react-router-dom';
import Markdown from '../components/Markdown.jsx';
import { LEVELS, tutorialsOf } from '../tutorials.js';

const QUICK_START = `\`\`\`bash
sudo apt install ros-jazzy-ros-base ros-jazzy-example-interfaces
source /opt/ros/jazzy/setup.bash
gem install rbros2
\`\`\``;

export default function Home() {
  return (
    <>
      <section className="p-4 p-md-5 mb-4 bg-body-tertiary rounded-3">
        <h1 className="display-5 fw-bold">ROS 2 w Ruby</h1>
        <p className="lead col-lg-9">
          Tutoriale gemu <code>rbros2</code> - bindingów Ruby do biblioteki <code>rclcpp</code> (ROS 2 Jazzy).
          Każdy tutorial to działające skrypty, które uruchamiasz w terminalu, oraz test Cucumber, który
          wykonuje dokładnie te same polecenia w prawdziwym środowisku ROS 2.
        </p>
        <div className="col-lg-8"><Markdown>{QUICK_START}</Markdown></div>
        <Link className="btn btn-primary btn-lg" to="/tutorial/basic/01-pierwszy-skrypt">Zacznij od pierwszego skryptu</Link>
      </section>

      <div className="row g-4">
        {LEVELS.map((level) => (
          <div className="col-md-4" key={level.id}>
            <div className="card h-100 shadow-sm">
              <div className="card-body">
                <h2 className="h4 card-title">
                  {level.name}{' '}
                  <span className={`badge text-bg-${level.badge}`}>{tutorialsOf(level.id).length}</span>
                </h2>
                <p className="card-text">{level.description}</p>
                <ol className="small ps-3 mb-0">
                  {tutorialsOf(level.id).slice(0, 5).map((t) => (
                    <li key={t.id}><Link to={`/tutorial/${t.id}`}>{t.title}</Link></li>
                  ))}
                </ol>
              </div>
              <div className="card-footer bg-transparent border-0 pb-3">
                <Link className="btn btn-outline-primary" to={`/poziom/${level.id}`}>Wszystkie tutoriale</Link>
              </div>
            </div>
          </div>
        ))}
      </div>
    </>
  );
}
