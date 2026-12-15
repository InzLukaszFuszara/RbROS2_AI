# frozen_string_literal: true

require 'rbros2'

# Typy wiadomości są ładowane w czasie działania - bez generowania kodu.
Twist = RbROS2::Message.load('geometry_msgs/msg/Twist')
Point = RbROS2::Message.load('geometry_msgs/msg/Point')
Polygon = RbROS2::Message.load('geometry_msgs/msg/Polygon')

twist = Twist.new
puts "Domyślnie: #{twist.linear.x}"

twist.linear.x = 0.5
twist.angular.z = 1.2
puts "Prędkość: #{twist.linear.x} m/s, obrót: #{twist.angular.z} rad/s"

# Konstruktor przyjmuje argumenty słownikowe, także zagnieżdżone.
other = Twist.new(linear: { x: 0.5 }, angular: { z: 1.2 })
puts "Równe: #{twist == other}"
puts "Hash: #{other.to_h.keys.join(', ')} -> x=#{other.to_h[:linear][:x]}"

triangle = Polygon.new(points: [{ x: 0.0, y: 0.0 }, { x: 1.0 }, Point.new(y: 1.0)])
puts "Wierzchołków: #{triangle.points.size}"
puts "Pola Point: #{Point.fields.map(&:name).join(', ')}"

bytes = twist.serialize
puts "CDR: #{bytes.bytesize} bajtów"
puts "Po deserializacji równe: #{Twist.deserialize(bytes) == twist}"
