#include <flutter/method_channel.h>
#include <flutter/event_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Security.Credentials.UI.h>

#include <memory>
#include <string>

namespace applockx {

class SecurityBridge : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  SecurityBridge();

  virtual ~SecurityBridge();

  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

 private:
  void CheckWindowsHelloAvailable(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  void RequestWindowsHello(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  void CheckNotificationPermission(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

void SecurityBridge::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "com.applockx.app/security_bridge",
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<SecurityBridge>();

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](
          const flutter::MethodCall<flutter::EncodableValue>& method_call,
          std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
              result) {
        plugin_pointer->HandleMethodCall(method_call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

SecurityBridge::SecurityBridge() = default;
SecurityBridge::~SecurityBridge() = default;

void SecurityBridge::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto& method_name = method_call.method_name();

  if (method_name == "isWindowsHelloAvailable") {
    CheckWindowsHelloAvailable(std::move(result));
  } else if (method_name == "requestWindowsHello" ||
             method_name == "requestBiometric") {
    RequestWindowsHello(std::move(result));
  } else if (method_name == "isWindowsNotificationGranted" ||
             method_name == "isNotificationAccessGranted") {
    CheckNotificationPermission(std::move(result));
  } else if (method_name == "requestWindowsNotificationPermission" ||
             method_name == "requestIosNotificationPermission") {
    // Windows notification permission is typically granted at install
    // via the manifest. Just check status.
    CheckNotificationPermission(std::move(result));
  } else if (method_name == "openWindowsNotificationSettings") {
    // Open Windows notification settings
    ShellExecuteA(NULL, "open",
                  "ms-settings:notifications", NULL, NULL, SW_SHOWNORMAL);
    result->Success();
  } else if (method_name == "isTamperDetected") {
    result->Success(flutter::EncodableValue(false));
  } else if (method_name == "getInstalledPackages") {
    result->Success(flutter::EncodableValue(flutter::EncodableList()));
  } else if (method_name == "startForegroundEnforcementService") {
    result->Success();
  } else if (method_name == "setAppRestriction" ||
             method_name == "setUninstallProtection" ||
             method_name == "requestDeviceAdmin") {
    result->Error("UNSUPPORTED_PLATFORM",
                  "This feature is not available on Windows.");
  } else {
    result->NotImplemented();
  }
}

void SecurityBridge::CheckWindowsHelloAvailable(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  try {
    using namespace winrt::Windows::Security::Credentials::UI;
    auto consent = UserConsentVerifier::RequestVerificationAsync(L"")
                       .get();
    // If we can even ask, Windows Hello is available
    result->Success(flutter::EncodableValue(true));
  } catch (...) {
    result->Success(flutter::EncodableValue(false));
  }
}

void SecurityBridge::RequestWindowsHello(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  try {
    using namespace winrt::Windows::Security::Credentials::UI;
    auto operation = UserConsentVerifier::RequestVerificationAsync(
        L"Authenticate to AppLockX");
    auto consent = operation.get();
    result->Success(
        flutter::EncodableValue(consent == UserConsentVerificationResult::Verified));
  } catch (...) {
    result->Success(flutter::EncodableValue(false));
  }
}

void SecurityBridge::CheckNotificationPermission(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  // On Windows 10+, notifications are enabled by default
  // The app can always send notifications unless the user explicitly
  // disabled them in Settings
  result->Success(flutter::EncodableValue(true));
}

}  // namespace applockx
