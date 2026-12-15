# frozen_string_literal: true

module RbROS2
  module Action
    # Action server created by Action.create_server (<tt>rclcpp_action::Server</tt>).
    #
    # Entity types (<tt>ServerBase::EntityType</tt>): +:goal_service+,
    # +:result_service+, +:cancel_service+, +:expired+.
    class Server
      include WaitableMethods

      class << self
        private

        # Native callbacks converting goals and goal handles of +type+.
        def callbacks(type, handle_goal, handle_cancel, handle_accepted)
          attach = ->(goal_handle) { goal_handle.send(:attach, type) }
          [
            ->((goal_id, goal)) { handle_goal.call(goal_id, type::Goal.new(**goal)) },
            ->(goal_handle) { handle_cancel.call(attach.call(goal_handle)) },
            ->(goal_handle) { handle_accepted.call(attach.call(goal_handle)) }
          ]
        end
      end
    end

    # Handle of an accepted goal on the server side
    # (<tt>rclcpp_action::ServerGoalHandle</tt>), passed to the
    # +handle_accepted+ and +handle_cancel+ callbacks. When the last
    # reference is garbage collected before the goal reached a terminal
    # state, the goal is canceled (as <tt>~ServerGoalHandle</tt>).
    #
    # Native methods: +canceling?+, +active?+, +executing?+, +execute+,
    # +goal_id+.
    class ServerGoalHandle
      ##
      # :method: canceling?
      # <tt>is_canceling()</tt>.

      ##
      # :method: active?
      # <tt>is_active()</tt>.

      ##
      # :method: executing?
      # <tt>is_executing()</tt>.

      ##
      # :method: execute
      # Starts a goal accepted with +:accept_and_defer+ (<tt>execute()</tt>).

      ##
      # :method: goal_id
      # Goal id, Array of 16 Integers (<tt>get_goal_id()</tt>).

      # Action type class (RbROS2::ActionDefinition subclass).
      attr_reader :action_type

      # The goal (<tt>get_goal()</tt>), an +action_type::Goal+.
      def goal
        action_type::Goal.new(**native_goal)
      end

      # Publishes +feedback+ (+action_type::Feedback+ or Hash) for this goal
      # (<tt>publish_feedback(feedback)</tt>).
      def publish_feedback(feedback)
        native_publish_feedback(action_type::Feedback.coerce(feedback).to_h)
      end

      # Ends the goal as succeeded with +result+ (+action_type::Result+ or
      # Hash) (<tt>succeed(result)</tt>).
      def succeed(result)
        native_succeed(action_type::Result.coerce(result).to_h)
      end

      # Ends the goal as aborted with +result+ (<tt>abort(result)</tt>).
      def abort(result)
        native_abort(action_type::Result.coerce(result).to_h)
      end

      # Ends a canceling goal as canceled with +result+ (<tt>canceled(result)</tt>).
      def canceled(result)
        native_canceled(action_type::Result.coerce(result).to_h)
      end

      private

      def attach(type)
        @action_type = type
        self
      end
    end
  end
end
