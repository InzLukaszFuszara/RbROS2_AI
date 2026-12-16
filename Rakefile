# frozen_string_literal: true

require 'rake/extensiontask'
require 'rake/testtask'
require 'rdoc/task'
require 'rubocop/rake_task'

Rake::ExtensionTask.new('rbros2') { |ext| ext.lib_dir = 'lib/rbros2' }

Rake::TestTask.new(test: :compile) do |t|
  t.libs << 'test'
  t.test_files = FileList['test/**/test_*.rb']
end

RDoc::Task.new do |rdoc|
  rdoc.rdoc_dir = 'doc'
  rdoc.main = 'README.md'
  rdoc.rdoc_files.include('README.md', 'lib/**/*.rb')
end

RuboCop::RakeTask.new

task default: %i[rubocop test]

desc 'Run examples/benchmark.rb (message conversion, pub/sub, service and action rates)'
task benchmark: :compile do
  ruby '-Ilib', 'examples/benchmark.rb'
end

desc 'Run the tutorial acceptance tests (Cucumber, needs ROS 2 Jazzy)'
task tutorials: :compile do
  sh 'bundle exec cucumber'
end
