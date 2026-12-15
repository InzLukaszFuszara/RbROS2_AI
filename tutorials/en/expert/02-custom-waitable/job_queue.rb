# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('job_queue')

# A custom event source for the executor: jobs from other threads go into a
# queue, and the executor runs them together with the node's other callbacks.
class JobQueue < RbROS2::Waitable
  def initialize
    super
    @jobs = Queue.new
  end

  def push(job)
    @jobs << job
    trigger # tells the executor we are ready
  end

  # Called by the executor when the Waitable is ready.
  def take_data
    @jobs.pop(true)
  rescue ThreadError
    nil
  end

  def execute(job)
    job&.call
  end
end

queue = JobQueue.new
node.node_waitables_interface.add_waitable(queue)

done = 0
workers = 3.times.map do |i|
  Thread.new do
    sleep 0.2 * (i + 1)
    queue.push(lambda {
      done += 1
      node.logger.info("Job from thread #{i} ran in the executor (#{done}/3)")
      RbROS2.shutdown if done == 3
    })
  end
end

heartbeat = node.create_wall_timer(RbROS2::Duration.new(0, 250_000_000)) { node.logger.info('Timer still running') }
RbROS2.spin(node)
heartbeat.cancel
workers.each(&:join)
puts "Ran #{done} jobs"
