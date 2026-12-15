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
end
