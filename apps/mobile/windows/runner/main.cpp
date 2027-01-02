#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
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

  // Both desktop generations own the same device rules. Never run two writers.
  const bool smoke = command_line_arguments.size() == 1 &&
      (command_line_arguments[0] == "--smoke" ||
       command_line_arguments[0] == "--smoke-account" ||
       command_line_arguments[0] == "--smoke-blocking");
  HANDLE instance_lock = ::CreateMutexW(nullptr, FALSE,
      smoke ? L"Local\\MyLifeGraph.NativeTest" : L"Local\\MyLifeGraph.Windows");
  if (!instance_lock || ::GetLastError() == ERROR_ALREADY_EXISTS) {
    if (!smoke) {
      HWND existing = ::FindWindowW(L"MYLIFEGRAPH_DESKTOP_WINDOW", L"MyLifeGraph");
      if (existing) {
        if (::IsIconic(existing)) ::ShowWindow(existing, SW_RESTORE);
        ::SetForegroundWindow(existing);
      } else {
        ::MessageBoxW(nullptr, L"Close the previous version of MyLifeGraph first.",
                      L"MyLifeGraph", MB_OK | MB_ICONINFORMATION);
      }
    }
    if (instance_lock) ::CloseHandle(instance_lock);
    ::CoUninitialize();
    return EXIT_FAILURE;
  }

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  RECT area{};
  ::SystemParametersInfoW(SPI_GETWORKAREA, 0, &area, 0);
  const int dpi = static_cast<int>(::GetDpiForSystem());
  const int width = ::MulDiv(area.right - area.left, 96, dpi);
  const int height = ::MulDiv(area.bottom - area.top, 96, dpi);
  Win32Window::Size size(std::min(1210, width * 94 / 100),
                         std::min(850, height * 94 / 100));
  Win32Window::Point origin((width - size.width) / 2, (height - size.height) / 2);
  if (!window.Create(L"MyLifeGraph", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CloseHandle(instance_lock);
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
