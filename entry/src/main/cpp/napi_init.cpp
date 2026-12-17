#include "libkn_api.h"
#include "napi/native_api.h"

static napi_value CreateWave(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value value;
    bool animated;
    napi_get_cb_info(env, info, &argc, &value, nullptr, nullptr);
    if (argc != 1 || napi_get_value_bool(env, value, &animated) != napi_ok) {
        napi_throw_type_error(env, nullptr, "createWave expects a boolean");
        return nullptr;
    }
    return static_cast<napi_value>(FeedWaveController(env, animated));
}

static napi_value Init(napi_env env, napi_value exports)
{
    androidx_compose_ui_arkui_init(env, exports);
    napi_property_descriptor wave = {"createWave", nullptr, CreateWave, nullptr, nullptr, nullptr, napi_default, nullptr};
    napi_define_properties(env, exports, 1, &wave);
    return exports;
}

static napi_module module = {
    .nm_version = 1,
    .nm_register_func = Init,
    .nm_modname = "entry",
};

extern "C" __attribute__((constructor)) void RegisterFeedWave()
{
    napi_module_register(&module);
}
