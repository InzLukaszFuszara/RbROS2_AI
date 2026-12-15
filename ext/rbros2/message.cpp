// Runtime message type support: rclcpp::get_typesupport_library,
// rclcpp::get_message_typesupport_handle and rclcpp::SerializationBase used
// with rosidl_typesupport_introspection_cpp to convert messages to Ruby.
#include "rbros2.hpp"

#include <cstring>
#include <limits>
#include <map>
#include <mutex>

#include <rclcpp/typesupport_helpers.hpp>
#include <rosidl_typesupport_introspection_cpp/field_types.hpp>

namespace rbros2
{

namespace
{

namespace ti = rosidl_typesupport_introspection_cpp;
using Members = ti::MessageMembers;
using Member = ti::MessageMember;
using MT = Wrap<MessageType>;

// Message memory owned by a hidden Ruby object, so a Ruby exception raised
// during conversion cannot leak it.
struct Buffer
{
  const Members * members;
  void * data;
};

void buffer_free(void * p)
{
  auto * b = static_cast<Buffer *>(p);
  if (b->data) {
    b->members->fini_function(b->data);
    ::operator delete(b->data);
  }
  delete b;
}

const rb_data_type_t buffer_type = {
  "RbROS2::MessageBuffer", {nullptr, buffer_free, nullptr, nullptr, {nullptr}},
  nullptr, nullptr, RUBY_TYPED_FREE_IMMEDIATELY};

}  // namespace

VALUE new_message_buffer(const Members * members, void ** data)
{
  auto * b = new Buffer{members, nullptr};
  VALUE holder = TypedData_Wrap_Struct(0, &buffer_type, b);
  b->data = ::operator new(members->size_of_);
  members->init_function(b->data, rosidl_runtime_cpp::MessageInitialization::ALL);
  *data = b->data;
  return holder;
}

std::shared_ptr<rcpputils::SharedLibrary> typesupport_library(
  const std::string & type, const std::string & typesupport_identifier)
{
  // Never released (nor destroyed at exit): messages, futures and buffers
  // freed while Ruby finalizes its objects still call into these libraries.
  static std::mutex mutex;
  static auto * libraries = new std::map<std::string, std::shared_ptr<rcpputils::SharedLibrary>>();
  std::lock_guard<std::mutex> lock(mutex);
  auto & library = (*libraries)[type + '|' + typesupport_identifier];
  if (!library) {library = rclcpp::get_typesupport_library(type, typesupport_identifier);}
  return library;
}

std::shared_ptr<void> make_message(const Members * members)
{
  void * data = ::operator new(members->size_of_);
  members->init_function(data, rosidl_runtime_cpp::MessageInitialization::ALL);
  return std::shared_ptr<void>(data, [members](void * p) {
             members->fini_function(p);
             ::operator delete(p);
           });
}

namespace
{

const Members * nested(const Member & m)
{
  return static_cast<const Members *>(m.members_->data);
}

std::string type_name(const Members * members)
{
  std::string ns = members->message_namespace_;
  for (size_t pos; (pos = ns.find("::")) != std::string::npos; ) {ns.replace(pos, 2, "/");}
  return ns + "/" + members->message_name_;
}

const char * type_symbol(uint8_t type)
{
  switch (type) {
    case ti::ROS_TYPE_FLOAT: return "float";
    case ti::ROS_TYPE_DOUBLE: return "double";
    case ti::ROS_TYPE_LONG_DOUBLE: return "long_double";
    case ti::ROS_TYPE_CHAR: return "char";
    case ti::ROS_TYPE_WCHAR: return "wchar";
    case ti::ROS_TYPE_BOOLEAN: return "boolean";
    case ti::ROS_TYPE_OCTET: return "octet";
    case ti::ROS_TYPE_UINT8: return "uint8";
    case ti::ROS_TYPE_INT8: return "int8";
    case ti::ROS_TYPE_UINT16: return "uint16";
    case ti::ROS_TYPE_INT16: return "int16";
    case ti::ROS_TYPE_UINT32: return "uint32";
    case ti::ROS_TYPE_INT32: return "int32";
    case ti::ROS_TYPE_UINT64: return "uint64";
    case ti::ROS_TYPE_INT64: return "int64";
    case ti::ROS_TYPE_STRING: return "string";
    case ti::ROS_TYPE_WSTRING: return "wstring";
    case ti::ROS_TYPE_MESSAGE: return "message";
    default: return "unknown";
  }
}

template<class T>
T to_integer(VALUE v)
{
  if constexpr (std::is_signed_v<T>) {
    auto x = NUM2LL(v);
    if (x < std::numeric_limits<T>::min() || x > std::numeric_limits<T>::max()) {
      rb_raise(rb_eRangeError, "%lld out of range", x);
    }
    return static_cast<T>(x);
  } else {
    if (RTEST(rb_funcall(v, rb_intern("negative?"), 0))) {rb_raise(rb_eRangeError, "negative value");}
    auto x = NUM2ULL(v);
    if (x > std::numeric_limits<T>::max()) {rb_raise(rb_eRangeError, "%llu out of range", x);}
    return static_cast<T>(x);
  }
}

VALUE utf16_encoding() {return rb_enc_from_encoding(rb_enc_find("UTF-16LE"));}

VALUE read_scalar(uint8_t type, const void * p)
{
  switch (type) {
    case ti::ROS_TYPE_FLOAT: return DBL2NUM(*static_cast<const float *>(p));
    case ti::ROS_TYPE_DOUBLE: return DBL2NUM(*static_cast<const double *>(p));
    case ti::ROS_TYPE_LONG_DOUBLE:
      return DBL2NUM(static_cast<double>(*static_cast<const long double *>(p)));
    case ti::ROS_TYPE_CHAR: case ti::ROS_TYPE_OCTET: case ti::ROS_TYPE_UINT8:
      return UINT2NUM(*static_cast<const uint8_t *>(p));
    case ti::ROS_TYPE_WCHAR: return UINT2NUM(*static_cast<const char16_t *>(p));
    case ti::ROS_TYPE_BOOLEAN: return to_rb(*static_cast<const bool *>(p));
    case ti::ROS_TYPE_INT8: return INT2NUM(*static_cast<const int8_t *>(p));
    case ti::ROS_TYPE_UINT16: return UINT2NUM(*static_cast<const uint16_t *>(p));
    case ti::ROS_TYPE_INT16: return INT2NUM(*static_cast<const int16_t *>(p));
    case ti::ROS_TYPE_UINT32: return UINT2NUM(*static_cast<const uint32_t *>(p));
    case ti::ROS_TYPE_INT32: return INT2NUM(*static_cast<const int32_t *>(p));
    case ti::ROS_TYPE_UINT64: return ULL2NUM(*static_cast<const uint64_t *>(p));
    case ti::ROS_TYPE_INT64: return LL2NUM(*static_cast<const int64_t *>(p));
    case ti::ROS_TYPE_STRING: return to_rb(*static_cast<const std::string *>(p));
    case ti::ROS_TYPE_WSTRING: {
        const auto & w = *static_cast<const std::u16string *>(p);
        VALUE s = rb_str_new(reinterpret_cast<const char *>(w.data()),
                             static_cast<long>(w.size() * sizeof(char16_t)));
        rb_enc_associate(s, rb_enc_find("UTF-16LE"));
        return rb_str_encode(s, rb_enc_from_encoding(rb_utf8_encoding()), 0, Qnil);
      }
    default: rb_raise(eError, "unsupported field type %u", type);
  }
}

void write_scalar(uint8_t type, void * p, VALUE v)
{
  switch (type) {
    case ti::ROS_TYPE_FLOAT: *static_cast<float *>(p) = static_cast<float>(NUM2DBL(v)); break;
    case ti::ROS_TYPE_DOUBLE: *static_cast<double *>(p) = NUM2DBL(v); break;
    case ti::ROS_TYPE_LONG_DOUBLE: *static_cast<long double *>(p) = NUM2DBL(v); break;
    case ti::ROS_TYPE_CHAR: case ti::ROS_TYPE_OCTET: case ti::ROS_TYPE_UINT8:
      *static_cast<uint8_t *>(p) = to_integer<uint8_t>(v); break;
    case ti::ROS_TYPE_WCHAR: *static_cast<char16_t *>(p) = to_integer<uint16_t>(v); break;
    case ti::ROS_TYPE_BOOLEAN: *static_cast<bool *>(p) = RTEST(v); break;
    case ti::ROS_TYPE_INT8: *static_cast<int8_t *>(p) = to_integer<int8_t>(v); break;
    case ti::ROS_TYPE_UINT16: *static_cast<uint16_t *>(p) = to_integer<uint16_t>(v); break;
    case ti::ROS_TYPE_INT16: *static_cast<int16_t *>(p) = to_integer<int16_t>(v); break;
    case ti::ROS_TYPE_UINT32: *static_cast<uint32_t *>(p) = to_integer<uint32_t>(v); break;
    case ti::ROS_TYPE_INT32: *static_cast<int32_t *>(p) = to_integer<int32_t>(v); break;
    case ti::ROS_TYPE_UINT64: *static_cast<uint64_t *>(p) = to_integer<uint64_t>(v); break;
    case ti::ROS_TYPE_INT64: *static_cast<int64_t *>(p) = to_integer<int64_t>(v); break;
    case ti::ROS_TYPE_STRING: *static_cast<std::string *>(p) = to_str(rb_String(v)); break;
    case ti::ROS_TYPE_WSTRING: {
        VALUE s = rb_str_encode(rb_String(v), utf16_encoding(), 0, Qnil);
        static_cast<std::u16string *>(p)->assign(
          reinterpret_cast<const char16_t *>(RSTRING_PTR(s)),
          static_cast<size_t>(RSTRING_LEN(s)) / sizeof(char16_t));
        break;
      }
    default: rb_raise(eError, "unsupported field type %u", type);
  }
}

// Storage for one array element fetched/assigned through introspection.
struct Element
{
  alignas(alignof(long double)) unsigned char raw[sizeof(long double)]{};
  std::string string;
  std::u16string wstring;

  void * ptr(uint8_t type)
  {
    if (type == ti::ROS_TYPE_STRING) {return &string;}
    if (type == ti::ROS_TYPE_WSTRING) {return &wstring;}
    return raw;
  }
};

VALUE to_hash(const Members * members, const void * message);

VALUE read_member(const Member & m, const void * field)
{
  if (!m.is_array_) {
    return m.type_id_ == ti::ROS_TYPE_MESSAGE ? to_hash(nested(m), field) :
           read_scalar(m.type_id_, field);
  }
  size_t n = m.size_function(field);
  VALUE out = rb_ary_new_capa(static_cast<long>(n));
  Element e;
  for (size_t i = 0; i < n; ++i) {
    if (m.type_id_ == ti::ROS_TYPE_MESSAGE) {
      rb_ary_push(out, to_hash(nested(m), m.get_const_function(field, i)));
    } else {
      m.fetch_function(field, i, e.ptr(m.type_id_));
      rb_ary_push(out, read_scalar(m.type_id_, e.ptr(m.type_id_)));
    }
  }
  return out;
}

VALUE to_hash(const Members * members, const void * message)
{
  VALUE hash = rb_hash_new();
  for (uint32_t i = 0; i < members->member_count_; ++i) {
    const Member & m = members->members_[i];
    const auto * field = static_cast<const uint8_t *>(message) + m.offset_;
    rb_hash_aset(hash, ID2SYM(rb_intern(m.name_)), read_member(m, field));
  }
  return hash;
}

void from_hash(const Members * members, void * message, VALUE hash);

void write_member(const Member & m, void * field, VALUE value)
{
  if (!m.is_array_) {
    if (m.type_id_ == ti::ROS_TYPE_MESSAGE) {
      from_hash(nested(m), field, value);
    } else {
      write_scalar(m.type_id_, field, value);
    }
    return;
  }
  Check_Type(value, T_ARRAY);
  auto n = static_cast<size_t>(RARRAY_LEN(value));
  bool fixed = m.array_size_ > 0 && !m.is_upper_bound_;
  if (fixed && n != m.array_size_) {
    rb_raise(rb_eArgError, "%s: expected %zu elements, got %zu", m.name_, m.array_size_, n);
  }
  if (m.is_upper_bound_ && n > m.array_size_) {
    rb_raise(rb_eArgError, "%s: at most %zu elements, got %zu", m.name_, m.array_size_, n);
  }
  if (!fixed) {m.resize_function(field, n);}
  Element e;
  for (size_t i = 0; i < n; ++i) {
    VALUE item = rb_ary_entry(value, static_cast<long>(i));
    if (m.type_id_ == ti::ROS_TYPE_MESSAGE) {
      from_hash(nested(m), m.get_function(field, i), item);
    } else {
      write_scalar(m.type_id_, e.ptr(m.type_id_), item);
      m.assign_function(field, i, e.ptr(m.type_id_));
    }
  }
}

void from_hash(const Members * members, void * message, VALUE hash)
{
  hash = rb_convert_type(hash, T_HASH, "Hash", "to_h");
  for (uint32_t i = 0; i < members->member_count_; ++i) {
    const Member & m = members->members_[i];
    VALUE value = rb_hash_lookup2(hash, ID2SYM(rb_intern(m.name_)), Qundef);
    if (value != Qundef) {write_member(m, static_cast<uint8_t *>(message) + m.offset_, value);}
  }
}

VALUE mt_initialize(VALUE self, VALUE name)
{
  auto type = to_str(name);
  MT::ptr(self) = guard([&] {
      auto t = std::make_shared<MessageType>();
      t->name = type;
      t->cpp_library = typesupport_library(type, "rosidl_typesupport_cpp");
      t->type_support = rclcpp::get_message_typesupport_handle(
        type, "rosidl_typesupport_cpp", *t->cpp_library);
      t->introspection_library =
      typesupport_library(type, "rosidl_typesupport_introspection_cpp");
      t->members = static_cast<const Members *>(rclcpp::get_message_typesupport_handle(
        type, "rosidl_typesupport_introspection_cpp", *t->introspection_library)->data);
      t->serialization = std::make_unique<rclcpp::SerializationBase>(t->type_support);
      return t;
    });
  return self;
}

VALUE mt_name(VALUE self) {return to_rb(MT::ref(self).name);}

VALUE mt_fields(VALUE self)
{
  const Members * members = MT::ref(self).members;
  VALUE out = rb_ary_new();
  for (uint32_t i = 0; i < members->member_count_; ++i) {
    const Member & m = members->members_[i];
    VALUE nested_name = m.type_id_ == ti::ROS_TYPE_MESSAGE ? to_rb(type_name(nested(m))) : Qnil;
    VALUE field = rb_ary_new_from_args(
      6, ID2SYM(rb_intern(m.name_)), ID2SYM(rb_intern(type_symbol(m.type_id_))), nested_name,
      to_rb(m.is_array_), SIZET2NUM(m.array_size_), to_rb(m.is_upper_bound_));
    rb_ary_push(out, field);
  }
  return out;
}

VALUE mt_defaults(VALUE self)
{
  const Members * members = MT::ref(self).members;
  void * data;
  VALUE holder = new_message_buffer(members, &data);
  VALUE hash = to_hash(members, data);
  RB_GC_GUARD(holder);
  return hash;
}

VALUE mt_serialize(VALUE self, VALUE hash)
{
  auto & type = MT::ref(self);
  void * data;
  VALUE holder = new_message_buffer(type.members, &data);
  from_hash(type.members, data, hash);
  rclcpp::SerializedMessage serialized;
  guard([&] {type.serialization->serialize_message(data, &serialized);});
  const auto & raw = serialized.get_rcl_serialized_message();
  RB_GC_GUARD(holder);
  return rb_str_new(reinterpret_cast<const char *>(raw.buffer), static_cast<long>(raw.buffer_length));
}

VALUE mt_deserialize(VALUE self, VALUE bytes)
{
  auto & type = MT::ref(self);
  StringValue(bytes);
  void * data;
  VALUE holder = new_message_buffer(type.members, &data);
  auto length = static_cast<size_t>(RSTRING_LEN(bytes));
  guard([&] {
      rclcpp::SerializedMessage serialized(length);
      auto & raw = serialized.get_rcl_serialized_message();
      std::memcpy(raw.buffer, RSTRING_PTR(bytes), length);
      raw.buffer_length = length;
      type.serialization->deserialize_message(&serialized, data);
    });
  VALUE hash = to_hash(type.members, data);
  RB_GC_GUARD(holder);
  return hash;
}

}  // namespace

const Members * message_members(const std::string & type)
{
  static std::mutex mutex;
  static std::map<std::string, const Members *> cache;
  std::lock_guard<std::mutex> lock(mutex);
  auto it = cache.find(type);
  if (it != cache.end()) {return it->second;}
  auto library = typesupport_library(type, "rosidl_typesupport_introspection_cpp");
  auto members = static_cast<const Members *>(rclcpp::get_message_typesupport_handle(
      type, "rosidl_typesupport_introspection_cpp", *library)->data);
  return cache[type] = members;
}

VALUE message_to_hash(const Members * members, const void * message)
{
  return to_hash(members, message);
}

void message_from_hash(const Members * members, void * message, VALUE hash)
{
  from_hash(members, message, hash);
}

void init_message()
{
  VALUE mt = MT::define("MessageType");
  rb_define_method(mt, "initialize", RUBY_METHOD_FUNC(mt_initialize), 1);
  rb_define_method(mt, "name", RUBY_METHOD_FUNC(mt_name), 0);
  rb_define_method(mt, "fields", RUBY_METHOD_FUNC(mt_fields), 0);
  rb_define_method(mt, "defaults", RUBY_METHOD_FUNC(mt_defaults), 0);
  rb_define_method(mt, "serialize", RUBY_METHOD_FUNC(mt_serialize), 1);
  rb_define_method(mt, "deserialize", RUBY_METHOD_FUNC(mt_deserialize), 1);
}

}  // namespace rbros2
