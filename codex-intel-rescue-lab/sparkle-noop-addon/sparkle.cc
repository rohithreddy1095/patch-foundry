#include <napi.h>

namespace {
Napi::FunctionReference g_log_sink;
Napi::FunctionReference g_update_ready_sink;

Napi::Value SetLogSink(const Napi::CallbackInfo& info) {
  Napi::Env env = info.Env();
  if (info.Length() > 0 && info[0].IsFunction()) {
    g_log_sink = Napi::Persistent(info[0].As<Napi::Function>());
    g_log_sink.SuppressDestruct();
  }
  return env.Undefined();
}

Napi::Value SetUpdateReadySink(const Napi::CallbackInfo& info) {
  Napi::Env env = info.Env();
  if (info.Length() > 0 && info[0].IsFunction()) {
    g_update_ready_sink = Napi::Persistent(info[0].As<Napi::Function>());
    g_update_ready_sink.SuppressDestruct();
  }
  return env.Undefined();
}

Napi::Value Init(const Napi::CallbackInfo& info) {
  return info.Env().Undefined();
}

Napi::Value CheckForUpdates(const Napi::CallbackInfo& info) {
  return info.Env().Undefined();
}

Napi::Value CheckForUpdatesInBackground(const Napi::CallbackInfo& info) {
  return info.Env().Undefined();
}

Napi::Value InstallUpdatesIfAvailable(const Napi::CallbackInfo& info) {
  return info.Env().Undefined();
}

Napi::Object InitAddon(Napi::Env env, Napi::Object exports) {
  exports.Set("setLogSink", Napi::Function::New(env, SetLogSink));
  exports.Set("setUpdateReadySink", Napi::Function::New(env, SetUpdateReadySink));
  exports.Set("init", Napi::Function::New(env, Init));
  exports.Set("checkForUpdates", Napi::Function::New(env, CheckForUpdates));
  exports.Set(
      "checkForUpdatesInBackground",
      Napi::Function::New(env, CheckForUpdatesInBackground));
  exports.Set(
      "installUpdatesIfAvailable",
      Napi::Function::New(env, InstallUpdatesIfAvailable));
  return exports;
}
}  // namespace

NODE_API_MODULE(sparkle, InitAddon)
