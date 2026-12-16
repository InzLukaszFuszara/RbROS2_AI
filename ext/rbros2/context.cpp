// rclcpp::Context and rclcpp::InitOptions bindings.
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

using Ctx = Wrap<rclcpp::Context>;
using IO = Wrap<rclcpp::InitOptions>;
using H = Wrap<rclcpp::ShutdownCallbackHandle>;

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
  return to_rb(guard([&] {return release_gvl([&] {return ctx.shutdown(why);});}));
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

// Shutdown callbacks

VALUE ctx_on_shutdown(VALUE self, VALUE callback)
{
  auto & ctx = Ctx::ref(self);
  RubyFunction f{make_callback(callback)};
  guard([&] {ctx.on_shutdown(f);});
  return callback;
}

template<bool Pre>
VALUE ctx_add_shutdown_callback(VALUE self, VALUE callback)
{
  auto & ctx = Ctx::ref(self);
  RubyFunction f{make_callback(callback)};
  return H::wrap(guard([&] {
      return Pre ? ctx.add_pre_shutdown_callback(f) : ctx.add_on_shutdown_callback(f);
    }));
}

template<bool Pre>
VALUE ctx_remove_shutdown_callback(VALUE self, VALUE handle)
{
  auto & ctx = Ctx::ref(self);
  const auto & h = H::ref(handle);
  return to_rb(guard([&] {
      return Pre ? ctx.remove_pre_shutdown_callback(h) : ctx.remove_on_shutdown_callback(h);
    }));
}

// Procs of registered Ruby callbacks (callbacks added by rclcpp are skipped).
template<bool Pre>
VALUE ctx_shutdown_callbacks(VALUE self)
{
  auto & ctx = Ctx::ref(self);
  auto callbacks = guard([&] {
      return Pre ? ctx.get_pre_shutdown_callbacks() : ctx.get_on_shutdown_callbacks();
    });
  VALUE result = rb_ary_new();
  for (const auto & f : callbacks) {
    if (const auto * r = f.template target<RubyFunction>()) {rb_ary_push(result, r->callback->proc());}
  }
  return result;
}

VALUE m_on_shutdown(VALUE, VALUE context, VALUE callback)
{
  auto ctx = NIL_P(context) ? nullptr : Ctx::ptr(context);
  RubyFunction f{make_callback(callback)};
  guard([&] {rclcpp::on_shutdown(f, ctx);});
  return callback;
}

// At exit, waits for context shutdowns started by other threads: on Ctrl-C
// the rclcpp signal handler thread shuts the contexts down and waits for a
// Ruby worker to run the on_shutdown callbacks, which would be dropped once
// Ruby kills its threads. Context::shutdown on an invalidated context takes
// its init mutex (released when the other shutdown ends) and returns. When
// the program ends because of an unhandled signal exception (Interrupt) and
// the rclcpp signal handlers are installed, contexts with shutdown_on_signal
// are shut down here if the signal handler thread has not done it yet.
// Valid contexts are left alone otherwise: at_exit handlers (e.g. Minitest)
// may still use them.
void wait_for_shutdowns_at_exit(VALUE)
{
  VALUE error = rb_gv_get("$!");
  bool signaled = rb_obj_is_kind_of(error, rb_eSignal) && rclcpp::signal_handlers_installed();
  auto contexts = guard([] {return rclcpp::get_contexts();});
  for (const auto & ctx : contexts) {
    if (ctx->is_valid() && !(signaled && ctx->get_init_options().shutdown_on_signal)) {continue;}
    guard([&] {release_gvl([&] {return ctx->shutdown("signal handler");});});
  }
}

}  // namespace

void init_context()
{
  rb_set_end_proc(wait_for_shutdowns_at_exit, Qnil);

  VALUE io = IO::define("InitOptions");
  rb_define_method(io, "initialize", RUBY_METHOD_FUNC(io_initialize), 0);
  rb_define_method(io, "auto_initialize_logging?", RUBY_METHOD_FUNC(io_auto_initialize_logging_p), 0);
  rb_define_method(io, "auto_initialize_logging=", RUBY_METHOD_FUNC(io_set_auto_initialize_logging), 1);
  rb_define_method(io, "shutdown_on_signal?", RUBY_METHOD_FUNC(io_shutdown_on_signal), 0);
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
  rb_define_private_method(ctx, "native_on_shutdown", RUBY_METHOD_FUNC(ctx_on_shutdown), 1);
  rb_define_private_method(ctx, "native_add_on_shutdown_callback",
                           RUBY_METHOD_FUNC(ctx_add_shutdown_callback<false>), 1);
  rb_define_private_method(ctx, "native_add_pre_shutdown_callback",
                           RUBY_METHOD_FUNC(ctx_add_shutdown_callback<true>), 1);
  rb_define_method(ctx, "remove_on_shutdown_callback",
                   RUBY_METHOD_FUNC(ctx_remove_shutdown_callback<false>), 1);
  rb_define_method(ctx, "remove_pre_shutdown_callback",
                   RUBY_METHOD_FUNC(ctx_remove_shutdown_callback<true>), 1);
  rb_define_method(ctx, "on_shutdown_callbacks", RUBY_METHOD_FUNC(ctx_shutdown_callbacks<false>), 0);
  rb_define_method(ctx, "pre_shutdown_callbacks", RUBY_METHOD_FUNC(ctx_shutdown_callbacks<true>), 0);
  rb_define_module_function(mRbROS2, "native_on_shutdown", RUBY_METHOD_FUNC(m_on_shutdown), 2);

  VALUE h = H::define("ShutdownCallbackHandle");
  rb_undef_alloc_func(h);
  rb_define_const(mRbROS2, "OnShutdownCallbackHandle", h);
  rb_define_const(mRbROS2, "PreShutdownCallbackHandle", h);
}

}  // namespace rbros2
