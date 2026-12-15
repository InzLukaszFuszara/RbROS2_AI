# frozen_string_literal: true

# Bindings for <tt>rclcpp/qos.hpp</tt>.
module RbROS2
  # History setting keeping the last +depth+ samples (<tt>rclcpp::KeepLast</tt>).
  KeepLast = Struct.new(:depth)

  # History setting keeping all samples (<tt>rclcpp::KeepAll</tt>).
  class KeepAll
    # No settings: all samples are kept.
  end

  # Quality of service settings (<tt>rclcpp::QoS</tt>).
  #
  # Chainable setters: <tt>keep_last(depth)</tt>, +keep_all+, +reliable+,
  # +best_effort+, +reliability_best_available+, +durability_volatile+,
  # +transient_local+, +durability_best_available+.
  #
  # Getter/setter pairs as in rclcpp (no argument reads, one argument sets and
  # returns +self+): +history+, +reliability+, +durability+, +liveliness+
  # (symbols), +deadline+, +lifespan+, +liveliness_lease_duration+
  # (RbROS2::Duration), +avoid_ros_namespace_conventions+. Also +depth+, <tt>==</tt>.
  #
  #   qos = RbROS2::QoS.new(10).reliable.transient_local
  class QoS
    ##
    # :method: keep_last(depth)
    # <tt>QoS::keep_last(depth)</tt>; returns +self+.

    ##
    # :method: keep_all
    # <tt>QoS::keep_all()</tt>; returns +self+.

    ##
    # :method: reliable
    # <tt>QoS::reliable()</tt>; returns +self+.

    ##
    # :method: best_effort
    # <tt>QoS::best_effort()</tt>; returns +self+.

    ##
    # :method: reliability_best_available
    # <tt>QoS::reliability_best_available()</tt>; returns +self+.

    ##
    # :method: durability_volatile
    # <tt>QoS::durability_volatile()</tt>; returns +self+.

    ##
    # :method: transient_local
    # <tt>QoS::transient_local()</tt>; returns +self+.

    ##
    # :method: durability_best_available
    # <tt>QoS::durability_best_available()</tt>; returns +self+.

    ##
    # :method: history(policy = nil)
    # <tt>QoS::history()</tt> (Symbol) or, with an argument, <tt>QoS::history(policy)</tt> returning +self+.

    ##
    # :method: reliability(policy = nil)
    # <tt>QoS::reliability()</tt> / <tt>QoS::reliability(policy)</tt>.

    ##
    # :method: durability(policy = nil)
    # <tt>QoS::durability()</tt> / <tt>QoS::durability(policy)</tt>.

    ##
    # :method: liveliness(policy = nil)
    # <tt>QoS::liveliness()</tt> / <tt>QoS::liveliness(policy)</tt>.

    ##
    # :method: deadline(duration = nil)
    # <tt>QoS::deadline()</tt> (RbROS2::Duration) / <tt>QoS::deadline(duration)</tt>.

    ##
    # :method: lifespan(duration = nil)
    # <tt>QoS::lifespan()</tt> / <tt>QoS::lifespan(duration)</tt>.

    ##
    # :method: liveliness_lease_duration(duration = nil)
    # <tt>QoS::liveliness_lease_duration()</tt> / <tt>QoS::liveliness_lease_duration(duration)</tt>.

    ##
    # :method: avoid_ros_namespace_conventions(value = nil)
    # <tt>QoS::avoid_ros_namespace_conventions()</tt> / <tt>QoS::avoid_ros_namespace_conventions(bool)</tt>.

    ##
    # :method: depth
    # <tt>QoS::depth()</tt>.

    # +history+ - Integer depth, RbROS2::KeepLast or RbROS2::KeepAll.
    def initialize(history)
      super()
      native_initialize(*QoS.initialization(history))
    end

    # Converts an Integer depth to a QoS (as the implicit C++ constructor).
    def self.coerce(qos)
      qos.is_a?(QoS) ? qos : new(qos)
    end

    # [history_symbol, depth] for a QoS initialization value.
    def self.initialization(history)
      case history
      when Integer then [:keep_last, history]
      when KeepLast then [:keep_last, history.depth]
      when KeepAll then [:keep_all, 0]
      else raise ArgumentError, "invalid QoS history: #{history.inspect}"
      end
    end
  end

  # Defines predefined profiles (<tt>rclcpp::SensorDataQoS</tt> etc.).
  {
    SensorDataQoS: :sensor_data, ParametersQoS: :parameters, ServicesQoS: :services,
    ParameterEventsQoS: :parameter_events, RosoutQoS: :rosout,
    SystemDefaultsQoS: :system_defaults, ClockQoS: :clock
  }.each do |name, profile|
    const_set(name, Class.new(QoS) do
      define_method(:initialize) do |history = nil|
        initialization = history ? QoS.initialization(history) : [nil, nil]
        native_initialize_profile(profile, *initialization)
      end
    end)
  end

  # Best available QoS profile (<tt>rclcpp::BestAvailableQoS</tt>).
  class BestAvailableQoS < QoS
    # Creates the profile (no history argument, as in rclcpp).
    def initialize # rubocop:disable Lint/MissingSuper
      native_initialize_profile(:best_available, nil, nil)
    end
  end

  # Result of RbROS2.qos_check_compatible (<tt>rclcpp::QoSCheckCompatibleResult</tt>);
  # +compatibility+ is +:ok+, +:warning+ or +:error+.
  QoSCheckCompatibleResult = Struct.new(:compatibility, :reason)

  # QoS policies of a publisher or subscription that may be overridden by
  # parameters (<tt>rclcpp::QosOverridingOptions</tt>). Set it in
  # PublisherOptions#qos_overriding_options= or
  # SubscriptionOptions#qos_overriding_options=; Node#create_publisher and
  # Node#create_subscription then declare the read-only parameters
  # <tt>qos_overrides.<topic>.<publisher|subscription>[_<id>].<policy></tt>
  # and use their values.
  #
  # Policy kinds (<tt>rclcpp::QosPolicyKind</tt>): +:avoid_ros_namespace_conventions+,
  # +:deadline+, +:depth+, +:durability+, +:history+, +:lifespan+,
  # +:liveliness+, +:liveliness_lease_duration+, +:reliability+, +:invalid+.
  #
  #   options = RbROS2::PublisherOptions.new
  #   options.qos_overriding_options = RbROS2::QosOverridingOptions.new(%i[depth reliability]) do |qos|
  #     { successful: qos.depth <= 100, reason: 'depth too large' }
  #   end
  class QosOverridingOptions
    ##
    # :method: id
    # <tt>get_id()</tt>.

    ##
    # :method: policy_kinds
    # <tt>get_policy_kinds()</tt> -> Array<Symbol>.

    ##
    # :method: validation_callback
    # <tt>get_validation_callback()</tt> -> Proc or +nil+.

    # <tt>QosOverridingOptions(policy_kinds, validation_callback, id)</tt>.
    # The optional block validates the resulting RbROS2::QoS and returns a
    # +SetParametersResult+ (message or Hash); a failure raises
    # RbROS2::Exceptions::InvalidQosOverridesException.
    def initialize(policy_kinds = [], id: '', &validation_callback)
      super()
      native_initialize(policy_kinds, validation_callback, id)
    end

    # <tt>QosOverridingOptions::with_default_policies(validation_callback, id)</tt>:
    # history, depth and reliability.
    def self.with_default_policies(id: '', &validation_callback)
      native_with_default_policies(validation_callback, id)
    end

    private_class_method :native_with_default_policies
  end

  ##
  # :singleton-method: qos_policy_kind_to_cstr
  # :call-seq: qos_policy_kind_to_cstr(kind) -> String
  #
  # Name of a QoS policy kind used in parameter names
  # (<tt>rclcpp::qos_policy_kind_to_cstr</tt>).
end
