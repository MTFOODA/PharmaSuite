#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"
#include "app_links/app_links_plugin_c_api.h"

namespace {
// Register only our custom scheme for this Windows user; no elevation or HTTPS takeover.
bool RegisterPharmaSuiteProtocol() {
  wchar_t executable[32768];
  const DWORD length = ::GetModuleFileNameW(nullptr, executable, 32768);
  if (length == 0 || length >= 32768) return false;
  HKEY protocol;
  if (::RegCreateKeyExW(HKEY_CURRENT_USER,
      L"Software\\Classes\\io.pharmasuite.app", 0, nullptr, 0,
      KEY_SET_VALUE | KEY_CREATE_SUB_KEY, nullptr, &protocol, nullptr) != ERROR_SUCCESS) return false;
  const wchar_t label[] = L"URL:PharmaSuite";
  const wchar_t empty[] = L"";
  bool ok = ::RegSetValueExW(protocol, nullptr, 0, REG_SZ,
      reinterpret_cast<const BYTE*>(label), sizeof(label)) == ERROR_SUCCESS;
  ok = (::RegSetValueExW(protocol, L"URL Protocol", 0, REG_SZ,
      reinterpret_cast<const BYTE*>(empty), sizeof(empty)) == ERROR_SUCCESS) && ok;
  HKEY command;
  if (::RegCreateKeyExW(protocol, L"shell\\open\\command", 0, nullptr, 0,
      KEY_SET_VALUE, nullptr, &command, nullptr) == ERROR_SUCCESS) {
    const std::wstring value = L"\"" + std::wstring(executable, length) + L"\" \"%1\"";
    ok = (::RegSetValueExW(command, nullptr, 0, REG_SZ,
        reinterpret_cast<const BYTE*>(value.c_str()),
        static_cast<DWORD>((value.size() + 1) * sizeof(wchar_t))) == ERROR_SUCCESS) && ok;
    ::RegCloseKey(command);
  } else {
    ok = false;
  }
  ::RegCloseKey(protocol);
  return ok;
}
}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Return OAuth to the existing engine that owns the PKCE verifier.
  if (SendAppLinkToInstance()) return EXIT_SUCCESS;
  if (!RegisterPharmaSuiteProtocol()) {
    ::OutputDebugStringW(L"PharmaSuite: custom OAuth protocol registration failed.\n");
  }
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"PharmaSuite", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
