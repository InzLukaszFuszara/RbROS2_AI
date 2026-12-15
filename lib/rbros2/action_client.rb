# frozen_string_literal: true

module RbROS2
  module Action
    # Handle of a goal accepted by an action server, on the client side
    # (<tt>rclcpp_action::ClientGoalHandle</tt>). Feedback and result
    # callbacks stay registered while the handle is referenced.
    #
    # Native methods: +goal_id+, +goal_stamp+, +status+, +feedback_aware?+,
    # +result_aware?+.
    class ClientGoalHandle
      ##
      # :method: goal_id
      # Goal id, Array of 16 Integers (<tt>get_goal_id()</tt>).

      ##
      # :method: goal_stamp
      # Time the goal was accepted, RbROS2::Time (<tt>get_goal_stamp()</tt>).

      ##
      # :method: status
      # Goal status, Integer (GoalStatus::STATUS_*; <tt>get_status()</tt>).

      ##
      # :method: feedback_aware?
      # Whether a feedback callback is set (<tt>is_feedback_aware()</tt>).

      ##
      # :method: result_aware?
      # Whether the result was requested (<tt>is_result_aware()</tt>).

      # Result of a goal (<tt>ClientGoalHandle::WrappedResult</tt>): +goal_id+,
      # +code+ (+:unknown+, +:succeeded+, +:canceled+, +:aborted+;
      # <tt>ResultCode</tt>) and +result+ (+action_type::Result+).
      WrappedResult = Struct.new(:goal_id, :code, :result)
    end

    # Callbacks of Client#async_send_goal (<tt>Client::SendGoalOptions</tt>):
    # - +goal_response_callback+ <tt>(goal_handle)</tt>, ClientGoalHandle or
    #   +nil+ when the goal was rejected;
    # - +feedback_callback+ <tt>(goal_handle, feedback)</tt>;
    # - +result_callback+ <tt>(wrapped_result)</tt>, ClientGoalHandle::WrappedResult.
    class SendGoalOptions
      # Called with the goal handle (or +nil+) when the server answers.
      attr_accessor :goal_response_callback
      # Called with the goal handle and +action_type::Feedback+.
      attr_accessor :feedback_callback
      # Called with the ClientGoalHandle::WrappedResult.
      attr_accessor :result_callback

      # Options with the given callbacks (+Proc+ or lambda, or +nil+).
      def initialize(goal_response_callback: nil, feedback_callback: nil, result_callback: nil)
        @goal_response_callback = goal_response_callback
        @feedback_callback = feedback_callback
        @result_callback = result_callback
      end
    end

    # Methods shared by Client and GenericClient (<tt>ClientBase</tt> and
    # the asynchronous goal API). Futures (RbROS2::Future) complete while the
    # node is spun; callbacks run in the spinning thread.
    #
    # Native methods: +action_server_is_ready?+,
    # <tt>stop_callbacks(goal_handle_or_goal_id)</tt>.
    module ClientMethods
      ##
      # :method: action_server_is_ready?
      # Whether the action server is available (<tt>action_server_is_ready()</tt>).

      ##
      # :method: stop_callbacks(goal_handle_or_goal_id)
      # Stops the feedback and result callbacks of a goal (<tt>stop_callbacks</tt>).

      include WaitableMethods

      # Waits until the action server is available; +timeout+ RbROS2::Duration
      # or +nil+ (forever). Returns +false+ on timeout or shutdown
      # (<tt>wait_for_action_server</tt>, interruptible).
      def wait_for_action_server(timeout = nil)
        native_wait_for_action_server(timeout)
      end

      # Requests the result of +goal_handle+ (<tt>async_get_result</tt>);
      # returns an RbROS2::Future of ClientGoalHandle::WrappedResult. The
      # optional block replaces the result callback.
      def async_get_result(goal_handle, &result_callback)
        convert = result_converter
        callback = result_callback && ->(result) { result_callback.call(convert.call(result)) }
        native_async_get_result(goal_handle, callback).attach(&convert)
      end

      # Requests the cancellation of +goal_handle+ (<tt>async_cancel_goal</tt>);
      # returns an RbROS2::Future of the <tt>action_msgs/srv/CancelGoal</tt>
      # response, also passed to the optional block.
      def async_cancel_goal(goal_handle, &cancel_callback)
        cancel(cancel_callback) { |callback| native_async_cancel_goal(goal_handle, callback) }
      end

      # Requests the cancellation of all goals (<tt>async_cancel_all_goals</tt>).
      def async_cancel_all_goals(&cancel_callback)
        cancel(cancel_callback) { |callback| native_async_cancel_all_goals(callback) }
      end

      # Requests the cancellation of goals accepted before +stamp+
      # (RbROS2::Time) (<tt>async_cancel_goals_before</tt>).
      def async_cancel_goals_before(stamp, &cancel_callback)
        cancel(cancel_callback) { |callback| native_async_cancel_goals_before(stamp, callback) }
      end

      private

      def send_goal(values, request, options)
        native_async_send_goal(values, request, send_goal_callbacks(options))
      end

      def send_goal_callbacks(options)
        return [nil, nil, nil] unless options

        feedback_type = action_type::Feedback
        feedback = options.feedback_callback
        result = options.result_callback
        convert = result_converter
        [options.goal_response_callback,
         feedback && ->((goal_handle, values)) { feedback.call(goal_handle, feedback_type.new(**values)) },
         result && ->(wrapped) { result.call(convert.call(wrapped)) }]
      end

      def result_converter
        result_type = action_type::Result
        lambda do |(goal_id, code, values)|
          ClientGoalHandle::WrappedResult.new(goal_id, code, values && result_type.new(**values))
        end
      end

      def cancel(cancel_callback)
        response_type = Message.load('action_msgs/srv/CancelGoal_Response')
        convert = ->(values) { values && response_type.new(**values) }
        callback = cancel_callback && ->(values) { cancel_callback.call(convert.call(values)) }
        yield(callback).attach(&convert)
      end
    end

    # Action client created by Action.create_client (<tt>rclcpp_action::Client</tt>).
    #
    # Entity types (<tt>ClientBase::EntityType</tt>): +:goal_client+,
    # +:result_client+, +:cancel_client+, +:feedback_subscription+,
    # +:status_subscription+.
    class Client
      include ClientMethods

      # Options of #async_send_goal (<tt>Client::SendGoalOptions</tt>).
      SendGoalOptions = Action::SendGoalOptions

      # Sends +goal+ (+action_type::Goal+ or Hash) with optional
      # SendGoalOptions (<tt>async_send_goal</tt>). Returns an RbROS2::Future
      # of the ClientGoalHandle, or of +nil+ when the goal was rejected.
      def async_send_goal(goal, options = nil)
        send_goal(action_type::Goal.coerce(goal).to_h, false, options)
      end
    end

    # Action client for a type given by name, created by
    # Action.create_generic_client (<tt>rclcpp_action::GenericClient</tt>).
    # Entity types as Client.
    class GenericClient
      include ClientMethods

      # Options of #async_send_goal (<tt>GenericClient::SendGoalOptions</tt>).
      SendGoalOptions = Action::SendGoalOptions

      # Sends a goal (<tt>async_send_goal</tt>): +goal+ is an
      # +action_type::Goal+ or Hash (<tt>async_send_goal(goal, goal_size)</tt>,
      # a new goal id is generated), or a <tt>pkg/action/Name_SendGoal_Request</tt>
      # message carrying its own goal id (<tt>async_send_goal(goal_request)</tt>).
      # Returns an RbROS2::Future of the ClientGoalHandle or +nil+.
      def async_send_goal(goal, options = nil)
        request_type = Message.load("#{action_type.type_name}_SendGoal_Request")
        if goal.is_a?(request_type)
          send_goal(goal.to_h, true, options)
        else
          send_goal(action_type::Goal.coerce(goal).to_h, false, options)
        end
      end
    end
  end
end
