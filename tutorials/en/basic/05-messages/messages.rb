# frozen_string_literal: true

require 'rbros2'

# Message types are loaded at run time - no code generation.
Twist = RbROS2::Message.load('geometry_msgs/msg/Twist')
Point = RbROS2::Message.load('geometry_msgs/msg/Point')
Polygon = RbROS2::Message.load('geometry_msgs/msg/Polygon')

twist = Twist.new
puts "Default: #{twist.linear.x}"

twist.linear.x = 0.5
twist.angular.z = 1.2
puts "Speed: #{twist.linear.x} m/s, turn: #{twist.angular.z} rad/s"

# The constructor takes keyword arguments, nested ones too.
other = Twist.new(linear: { x: 0.5 }, angular: { z: 1.2 })
puts "Equal: #{twist == other}"
puts "Hash: #{other.to_h.keys.join(', ')} -> x=#{other.to_h[:linear][:x]}"

triangle = Polygon.new(points: [{ x: 0.0, y: 0.0 }, { x: 1.0 }, Point.new(y: 1.0)])
puts "Vertices: #{triangle.points.size}"
puts "Point fields: #{Point.fields.map(&:name).join(', ')}"

bytes = twist.serialize
puts "CDR: #{bytes.bytesize} bytes"
puts "Equal after deserialization: #{Twist.deserialize(bytes) == twist}"
