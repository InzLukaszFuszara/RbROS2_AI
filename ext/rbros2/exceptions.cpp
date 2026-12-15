// rclcpp exceptions (rclcpp/exceptions/exceptions.hpp and others) mapped to
// a hierarchy of RbROS2::Error subclasses with the same names.
#include "rbros2.hpp"

#include <rclcpp/event_handler.hpp>
#include <rclcpp/graph_listener.hpp>
#include <rclcpp_action/exceptions.hpp>
#include <rclcpp_components/component_manager.hpp>

namespace rbros2
{
namespace
{

namespace ex = rclcpp::exceptions;

VALUE mExceptions = Qnil;
VALUE mRCLErrorBase = Qnil;

// C++ type, Ruby class variable, Ruby name, parent class variable.
#define RBROS2_NAME_ERRORS(X) \
  X(ex::InvalidNodeNameError, cInvalidNodeNameError, "InvalidNodeNameError") \
  X(ex::InvalidNamespaceError, cInvalidNamespaceError, "InvalidNamespaceError") \
  X(ex::InvalidTopicNameError, cInvalidTopicNameError, "InvalidTopicNameError") \
  X(ex::InvalidServiceNameError, cInvalidServiceNameError, "InvalidServiceNameError")

#define RBROS2_RCL_ERRORS(X) \
  X(ex::RCLError, cRCLError, "RCLError") \
  X(ex::RCLBadAlloc, cRCLBadAlloc, "RCLBadAlloc") \
  X(ex::RCLInvalidArgument, cRCLInvalidArgument, "RCLInvalidArgument") \
  X(ex::RCLInvalidROSArgsError, cRCLInvalidROSArgsError, "RCLInvalidROSArgsError")

#define RBROS2_PLAIN_ERRORS(X) \
  X(ex::InvalidNodeError, cInvalidNodeError, "InvalidNodeError") \
  X(ex::UnimplementedError, cUnimplementedError, "UnimplementedError") \
  X(ex::UnknownTypeError, cUnknownTypeError, "UnknownTypeError") \
  X(ex::InvalidEventError, cInvalidEventError, "InvalidEventError") \
  X(ex::EventNotRegisteredError, cEventNotRegisteredError, "EventNotRegisteredError") \
  X(ex::MissingGroupNodeException, cMissingGroupNodeException, "MissingGroupNodeException") \
  X(ex::InvalidParametersException, cInvalidParametersException, "InvalidParametersException") \
  X(ex::InvalidParameterValueException, cInvalidParameterValueException, \
    "InvalidParameterValueException") \
  X(ex::InvalidParameterTypeException, cInvalidParameterTypeException, \
    "InvalidParameterTypeException") \
  X(ex::UninitializedStaticallyTypedParameterException, \
    cUninitializedStaticallyTypedParameterException, \
    "UninitializedStaticallyTypedParameterException") \
  X(ex::ParameterAlreadyDeclaredException, cParameterAlreadyDeclaredException, \
    "ParameterAlreadyDeclaredException") \
  X(ex::ParameterNotDeclaredException, cParameterNotDeclaredException, \
    "ParameterNotDeclaredException") \
  X(ex::ParameterImmutableException, cParameterImmutableException, "ParameterImmutableException") \
  X(ex::ParameterModifiedInCallbackException, cParameterModifiedInCallbackException, \
    "ParameterModifiedInCallbackException") \
  X(ex::ParameterUninitializedException, cParameterUninitializedException, \
    "ParameterUninitializedException") \
  X(ex::InvalidQosOverridesException, cInvalidQosOverridesException, \
    "InvalidQosOverridesException") \
  X(ex::QoSCheckCompatibleException, cQoSCheckCompatibleException, "QoSCheckCompatibleException")

#define RBROS2_GRAPH_LISTENER_ERRORS(X) \
  X(rclcpp::graph_listener::GraphListenerShutdownError, cGraphListenerShutdownError, \
    "GraphListenerShutdownError") \
  X(rclcpp::graph_listener::NodeAlreadyAddedError, cNodeAlreadyAddedError, "NodeAlreadyAddedError") \
  X(rclcpp::graph_listener::NodeNotFoundError, cNodeNotFoundError, "NodeNotFoundError")

#define RBROS2_DECLARE(type, var, name) VALUE var = Qnil;
RBROS2_NAME_ERRORS(RBROS2_DECLARE)
RBROS2_RCL_ERRORS(RBROS2_DECLARE)
RBROS2_PLAIN_ERRORS(RBROS2_DECLARE)
RBROS2_GRAPH_LISTENER_ERRORS(RBROS2_DECLARE)
VALUE cNameValidationError = Qnil;
VALUE cUnknownROSArgsError = Qnil;
VALUE cUnsupportedEventTypeException = Qnil;
VALUE cParameterTypeException = Qnil;
VALUE cUnknownGoalHandleError = Qnil;
VALUE cUnawareGoalHandleError = Qnil;
VALUE cComponentManagerException = Qnil;

void set_rcl(ErrorInfo & info, const ex::RCLErrorBase & e)
{
  info.rcl = true;
  info.ret = e.ret;
  info.rcl_message = e.message;
  info.file = e.file;
  info.line = e.line;
  info.formatted_message = e.formatted_message;
}

void set_name(ErrorInfo & info, const ex::NameValidationError & e)
{
  info.name_validation = true;
  info.name_type = e.name_type;
  info.name = e.name;
  info.error_msg = e.error_msg;
  info.invalid_index = e.invalid_index;
}

VALUE define_error(VALUE under, const char * name, VALUE parent)
{
  return rb_define_class_under(under, name, parent);
}

}  // namespace

ErrorInfo describe_current_exception()
{
  ErrorInfo info;
  info.klass = eError;
  try {
    throw;
  }
#define RBROS2_CATCH_NAME(type, var, name) \
  catch (const type & e) {info.klass = var; info.what = e.what(); set_name(info, e);}
  RBROS2_NAME_ERRORS(RBROS2_CATCH_NAME)
  catch (const ex::NameValidationError & e) {
    info.klass = cNameValidationError;
    info.what = e.what();
    set_name(info, e);
  }
#define RBROS2_CATCH_RCL(type, var, name) \
  catch (const type & e) {info.klass = var; info.what = e.what(); set_rcl(info, e);}
  RBROS2_RCL_ERRORS(RBROS2_CATCH_RCL)
  catch (const rclcpp::UnsupportedEventTypeException & e) {
    info.klass = cUnsupportedEventTypeException;
    info.what = e.what();
    set_rcl(info, e);
  } catch (const ex::UnknownROSArgsError & e) {
    info.klass = cUnknownROSArgsError;
    info.what = e.what();
    info.unknown_ros_args = e.unknown_ros_args;
  }
#define RBROS2_CATCH_PLAIN(type, var, name) \
  catch (const type & e) {info.klass = var; info.what = e.what();}
  RBROS2_PLAIN_ERRORS(RBROS2_CATCH_PLAIN)
  RBROS2_GRAPH_LISTENER_ERRORS(RBROS2_CATCH_PLAIN)
  catch (const rclcpp::ParameterTypeException & e) {
    info.klass = cParameterTypeException;
    info.what = e.what();
  } catch (const rclcpp_action::exceptions::UnknownGoalHandleError & e) {
    info.klass = cUnknownGoalHandleError;
    info.what = e.what();
  } catch (const rclcpp_action::exceptions::UnawareGoalHandleError & e) {
    info.klass = cUnawareGoalHandleError;
    info.what = e.what();
  } catch (const rclcpp_components::ComponentManagerException & e) {
    info.klass = cComponentManagerException;
    info.what = e.what();
  } catch (const std::exception & e) {
    info.what = e.what();
  } catch (const std::exception_ptr & e) {
    // Thrown as is by rclcpp_action::GenericClient::async_get_result.
    try {
      std::rethrow_exception(e);
    } catch (...) {
      info = describe_current_exception();
    }
  } catch (...) {
    info.what = "unknown C++ exception";
  }
  return info;
}

VALUE make_error(const ErrorInfo & info)
{
  VALUE exc = rb_exc_new_str(info.klass, to_rb(info.what));
  if (info.rcl) {
    rb_ivar_set(exc, rb_intern("@ret"), LL2NUM(info.ret));
    rb_ivar_set(exc, rb_intern("@rcl_message"), to_rb(info.rcl_message));
    rb_ivar_set(exc, rb_intern("@file"), to_rb(info.file));
    rb_ivar_set(exc, rb_intern("@line"), SIZET2NUM(info.line));
    rb_ivar_set(exc, rb_intern("@formatted_message"), to_rb(info.formatted_message));
  }
  if (info.name_validation) {
    rb_ivar_set(exc, rb_intern("@name_type"), to_rb(info.name_type));
    rb_ivar_set(exc, rb_intern("@name"), to_rb(info.name));
    rb_ivar_set(exc, rb_intern("@error_msg"), to_rb(info.error_msg));
    rb_ivar_set(exc, rb_intern("@invalid_index"), SIZET2NUM(info.invalid_index));
  }
  if (info.klass == cUnknownROSArgsError) {
    rb_ivar_set(exc, rb_intern("@unknown_ros_args"), to_rb(info.unknown_ros_args));
  }
  return exc;
}

void init_exceptions()
{
  mExceptions = rb_define_module_under(mRbROS2, "Exceptions");
  mRCLErrorBase = rb_define_module_under(mExceptions, "RCLErrorBase");

  cNameValidationError = define_error(mExceptions, "NameValidationError", eError);
#define RBROS2_DEFINE_NAME(type, var, name) var = define_error(mExceptions, name, cNameValidationError);
  RBROS2_NAME_ERRORS(RBROS2_DEFINE_NAME)
#define RBROS2_DEFINE_RCL(type, var, name) \
  var = define_error(mExceptions, name, eError); \
  rb_include_module(var, mRCLErrorBase);
  RBROS2_RCL_ERRORS(RBROS2_DEFINE_RCL)
#define RBROS2_DEFINE_PLAIN(type, var, name) var = define_error(mExceptions, name, eError);
  RBROS2_PLAIN_ERRORS(RBROS2_DEFINE_PLAIN)
  cUnknownROSArgsError = define_error(mExceptions, "UnknownROSArgsError", eError);

  cUnsupportedEventTypeException = define_error(mRbROS2, "UnsupportedEventTypeException", eError);
  rb_include_module(cUnsupportedEventTypeException, mRCLErrorBase);
  cParameterTypeException = define_error(mRbROS2, "ParameterTypeException", eError);

  VALUE graph_listener = rb_define_module_under(mRbROS2, "GraphListener");
#define RBROS2_DEFINE_GL(type, var, name) var = define_error(graph_listener, name, eError);
  RBROS2_GRAPH_LISTENER_ERRORS(RBROS2_DEFINE_GL)

  VALUE action = rb_define_module_under(rb_define_module_under(mRbROS2, "Action"), "Exceptions");
  cUnknownGoalHandleError = define_error(action, "UnknownGoalHandleError", eError);
  cUnawareGoalHandleError = define_error(action, "UnawareGoalHandleError", eError);

  VALUE components = rb_define_module_under(mRbROS2, "Components");
  cComponentManagerException = define_error(components, "ComponentManagerException", eError);
}

}  // namespace rbros2
