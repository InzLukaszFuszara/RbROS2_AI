// rclcpp::Context and rclcpp::InitOptions bindings.
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

using Ctx = Wrap<rclcpp::Context>;
using IO = Wrap<rclcpp::InitOptions>;

// InitOptions

VALUE io_initialize(VALUE self)
{
  IO::ptr(self) = guard([] {return std::make_shared<rclcpp::InitOptions>();});
  return self;
}

VALUE io_auto_initialize_logging_p(VALUE self) {return to_rb(IO::ref(self).auto_initialize_logging());}

VALUE io_set_auto_initialize_logging(VALUE self, VALUE value)
{
  IO::ref(self).auto_initialize_logging(RTEST(value));
  return value;
}

VALUE io_shutdown_on_signal(VALUE self) {return to_rb(IO::ref(self).shutdown_on_signal);}

VALUE io_set_shutdown_on_signal(VALUE self, VALUE value)
{
  IO::ref(self).shutdown_on_signal = RTEST(value);
  return value;
}

VALUE io_domain_id(VALUE self)
{
  auto & o = IO::ref(self);
  return SIZET2NUM(guard([&] {return o.get_domain_id();}));
}

VALUE io_set_domain_id(VALUE self, VALUE value)
{
  auto & o = IO::ref(self);
  auto id = NUM2SIZET(value);
  guard([&] {o.set_domain_id(id);});
  return value;
}

VALUE io_use_default_domain_id(VALUE self)
{
  auto & o = IO::ref(self);
  guard([&] {o.use_default_domain_id();});
  return Qnil;
}

// Context

VALUE ctx_initialize(VALUE self)
{
  Ctx::ptr(self) = guard([] {return std::make_shared<rclcpp::Context>();});
  return self;
}

VALUE ctx_global_default(VALUE) {return Ctx::wrap(rclcpp::contexts::get_global_default_context());}

VALUE ctx_init(VALUE self, VALUE argv, VALUE init_options)
{
  auto & ctx = Ctx::ref(self);
  auto args = to_strings(argv);
  auto opts = NIL_P(init_options) ? rclcpp::InitOptions() : IO::ref(init_options);
  guard([&] {
      auto cargv = to_argv(args);
      ctx.init(static_cast<int>(cargv.size()), cargv.data(), opts);
    });
  return Qnil;
}

VALUE ctx_valid_p(VALUE self) {return to_rb(Ctx::ref(self).is_valid());}

VALUE ctx_init_options(VALUE self)
{
  auto & ctx = Ctx::ref(self);
  return IO::wrap(guard([&] {return ctx.get_init_options();}));
}

VALUE ctx_domain_id(VALUE self)
{
  auto & ctx = Ctx::ref(self);
  return SIZET2NUM(guard([&] {return ctx.get_domain_id();}));
}

VALUE ctx_shutdown_reason(VALUE self) {return to_rb(Ctx::ref(self).shutdown_reason());}

VALUE ctx_shutdown(VALUE self, VALUE reason)
{
  auto & ctx = Ctx::ref(self);
  auto why = to_str(reason);
  return to_rb(guard([&] {return ctx.shutdown(why);}));
}

VALUE ctx_sleep_for(VALUE self, VALUE duration)
{
  auto ctx = Ctx::ptr(self);
  auto ns = Wrap<rclcpp::Duration>::ref(duration).to_chrono<std::chrono::nanoseconds>();
  return to_rb(guard([&] {
      return without_gvl([&] {return ctx->sleep_for(ns);},
      [](void * c) {static_cast<rclcpp::Context *>(c)->interrupt_all_sleep_for();},
      ctx.get());
    }));
}

VALUE ctx_interrupt_all_sleep_for(VALUE self)
{
  Ctx::ref(self).interrupt_all_sleep_for();
  return Qnil;
}

}  // namespace

void init_context()
{
  VALUE io = IO::define("InitOptions");
  rb_define_method(io, "initialize", RUBY_METHOD_FUNC(io_initialize), 0);
  rb_define_method(io, "auto_initialize_logging?", RUBY_METHOD_FUNC(io_auto_initialize_logging_p), 0);
  rb_define_method(io, "auto_initialize_logging=", RUBY_METHOD_FUNC(io_set_auto_initialize_logging), 1);
  rb_define_method(io, "shutdown_on_signal", RUBY_METHOD_FUNC(io_shutdown_on_signal), 0);
  rb_define_method(io, "shutdown_on_signal=", RUBY_METHOD_FUNC(io_set_shutdown_on_signal), 1);
  rb_define_method(io, "domain_id", RUBY_METHOD_FUNC(io_domain_id), 0);
  rb_define_method(io, "domain_id=", RUBY_METHOD_FUNC(io_set_domain_id), 1);
  rb_define_method(io, "use_default_domain_id", RUBY_METHOD_FUNC(io_use_default_domain_id), 0);

  VALUE ctx = Ctx::define("Context");
  rb_define_method(ctx, "initialize", RUBY_METHOD_FUNC(ctx_initialize), 0);
  rb_define_singleton_method(ctx, "global_default", RUBY_METHOD_FUNC(ctx_global_default), 0);
  rb_define_private_method(ctx, "native_init", RUBY_METHOD_FUNC(ctx_init), 2);
  rb_define_method(ctx, "valid?", RUBY_METHOD_FUNC(ctx_valid_p), 0);
  rb_define_method(ctx, "init_options", RUBY_METHOD_FUNC(ctx_init_options), 0);
  rb_define_method(ctx, "domain_id", RUBY_METHOD_FUNC(ctx_domain_id), 0);
  rb_define_method(ctx, "shutdown_reason", RUBY_METHOD_FUNC(ctx_shutdown_reason), 0);
  rb_define_method(ctx, "shutdown", RUBY_METHOD_FUNC(ctx_shutdown), 1);
  rb_define_method(ctx, "sleep_for", RUBY_METHOD_FUNC(ctx_sleep_for), 1);
  rb_define_method(ctx, "interrupt_all_sleep_for", RUBY_METHOD_FUNC(ctx_interrupt_all_sleep_for), 0);
}

}  // namespace rbros2
