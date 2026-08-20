#include <flutter_linux/flutter_linux.h>
#include <cstring>
#include <secret/secret.h>

struct _SecurityBridge {
  GObject parent_instance;
  FlMethodChannel* channel;
};

G_DEFINE_TYPE(SecurityBridge, security_bridge, g_object_get_type())

static void security_bridge_dispose(GObject* object) {
  G_OBJECT_CLASS(security_bridge_parent_class)->dispose(object);
}

static void security_bridge_class_init(SecurityBridgeClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = security_bridge_dispose;
}

static void security_bridge_init(SecurityBridge* self) {
  self->channel = nullptr;
}

// Check if a keyring is available
static void check_keyring_available(FlMethodCall* method_call,
                                     FlMethodResponse** response) {
  GError* error = nullptr;
  SecretSchema schema = {
      "com.applockx.test", SECRET_SCHEMA_NONE, {{NULL, 0}}};

  // Try to store and retrieve a test secret
  gboolean available = secret_password_store_sync(
      &schema, SECRET_COLLECTION_DEFAULT, "test", "test",
      nullptr, &error, "test_key", "test_value");

  if (available) {
    // Clean up the test secret
    secret_password_clear_sync(&schema, nullptr, nullptr, "test_key",
                               "test_value");
    *response = FL_METHOD_RESPONSE(fl_method_response_new());
    FlValue* result = fl_value_new_bool(TRUE);
    fl_method_response_set_result(*response, result);
  } else {
    if (error) g_error_free(error);
    *response = FL_METHOD_RESPONSE(fl_method_response_new());
    FlValue* result = fl_value_new_bool(FALSE);
    fl_method_response_set_result(*response, result);
  }
}

// Request keyring access (same as check - Linux keyring is user-session based)
static void request_keyring_access(FlMethodCall* method_call,
                                    FlMethodResponse** response) {
  check_keyring_available(method_call, response);
}

// Check notification support (Linux has libnotify)
static void check_notification_permission(FlMethodCall* method_call,
                                           FlMethodResponse** response) {
  // On Linux, notifications are typically always available
  // via dbus. The user can disable them in their DE settings,
  // but the app can always attempt to show them.
  *response = FL_METHOD_RESPONSE(fl_method_response_new());
  FlValue* result = fl_value_new_bool(TRUE);
  fl_method_response_set_result(*response, result);
}

// Request notification permission (same as check on Linux)
static void request_notification_permission(FlMethodCall* method_call,
                                             FlMethodResponse** response) {
  check_notification_permission(method_call, response);
}

static void method_call_cb(FlMethodChannel* channel,
                            FlMethodCall* method_call,
                            gpointer user_data) {
  const gchar* method = fl_method_call_get_name(method_call);
  FlMethodResponse* response = nullptr;

  if (g_strcmp0(method, "isKeyringAvailable") == 0) {
    check_keyring_available(method_call, &response);
  } else if (g_strcmp0(method, "requestKeyringAccess") == 0) {
    request_keyring_access(method_call, &response);
  } else if (g_strcmp0(method, "isLinuxNotificationGranted") == 0) {
    check_notification_permission(method_call, &response);
  } else if (g_strcmp0(method, "requestLinuxNotificationPermission") == 0) {
    request_notification_permission(method_call, &response);
  } else if (g_strcmp0(method, "isTamperDetected") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_response_new());
    FlValue* result = fl_value_new_bool(FALSE);
    fl_method_response_set_result(response, result);
  } else if (g_strcmp0(method, "getInstalledPackages") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_response_new());
    FlValue* result = fl_value_new_list();
    fl_method_response_set_result(response, result);
  } else if (g_strcmp0(method, "startForegroundEnforcementService") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_response_new());
    fl_method_response_set_result(response, fl_value_new_null());
  } else if (g_strcmp0(method, "setAppRestriction") == 0 ||
             g_strcmp0(method, "setUninstallProtection") == 0 ||
             g_strcmp0(method, "requestDeviceAdmin") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_response_new());
    fl_method_response_set_error(response, "UNSUPPORTED_PLATFORM",
                                 "This feature is not available on Linux.",
                                 nullptr);
  } else {
    response = FL_METHOD_RESPONSE(fl_method_response_not_implemented());
  }

  fl_method_channel_send_response(channel, method_call, response);
}

void security_bridge_register_with_registrar(FlPluginRegistrar* registrar) {
  FlMethodChannel* channel = fl_method_channel_new(
      registrar, "com.applockx.app/security_bridge",
      fl_standard_method_codec_get());

  SecurityBridge* bridge = g_object_new(security_bridge_get_type(), nullptr);
  bridge->channel = channel;

  fl_method_channel_set_method_call_handler(channel, method_call_cb,
                                             g_object_ref(bridge),
                                             g_object_unref);
}
