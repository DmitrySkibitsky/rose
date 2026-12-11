#include "system_fonts.h"

#include <windows.h>

#include <dwrite_1.h>
#include <wrl/client.h>

#include <string>

namespace rose_shell {

namespace {

using Microsoft::WRL::ComPtr;

// Windows has no setting for a monospaced font; this one comes with every
// version the app runs on.
constexpr char kMonospaceFont[] = "Consolas";

std::string Utf8(const std::wstring& text) {
  if (text.empty()) return {};
  const int length = static_cast<int>(text.size());
  const int size = WideCharToMultiByte(CP_UTF8, 0, text.data(), length,
                                       nullptr, 0, nullptr, nullptr);
  std::string result(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, text.data(), length, result.data(), size,
                      nullptr, nullptr);
  return result;
}

// The English name, by which a family is found whatever the system's
// language; the first one for a family without it.
std::wstring NameOf(IDWriteFontFamily* family) {
  ComPtr<IDWriteLocalizedStrings> names;
  if (FAILED(family->GetFamilyNames(&names))) return {};
  UINT32 index = 0;
  BOOL exists = FALSE;
  if (FAILED(names->FindLocaleName(L"en-us", &index, &exists)) || !exists) {
    index = 0;
  }
  UINT32 length = 0;
  if (FAILED(names->GetStringLength(index, &length))) return {};
  std::wstring name(length + 1, L'\0');
  if (FAILED(names->GetString(index, name.data(), length + 1))) return {};
  name.resize(length);
  return name;
}

bool IsMonospaced(IDWriteFontFamily* family) {
  ComPtr<IDWriteFont> font;
  ComPtr<IDWriteFont1> font1;
  return SUCCEEDED(family->GetFirstMatchingFont(
             DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STRETCH_NORMAL,
             DWRITE_FONT_STYLE_NORMAL, &font)) &&
         SUCCEEDED(font.As(&font1)) && font1->IsMonospacedFont();
}

}  // namespace

ErrorOr<DesktopFonts> SystemFonts::Defaults() {
  DesktopFonts fonts;
  NONCLIENTMETRICSW metrics = {};
  metrics.cbSize = sizeof(metrics);
  if (SystemParametersInfoW(SPI_GETNONCLIENTMETRICS, sizeof(metrics), &metrics,
                            0)) {
    const std::string name = Utf8(metrics.lfMessageFont.lfFaceName);
    if (!name.empty()) fonts.set_interface_font(name);
  }
  fonts.set_monospace_font(kMonospaceFont);
  return fonts;
}

// From DirectWrite, where Flutter looks a family up by name.
ErrorOr<flutter::EncodableList> SystemFonts::Families() {
  flutter::EncodableList families;
  ComPtr<IDWriteFactory> factory;
  ComPtr<IDWriteFontCollection> collection;
  if (FAILED(DWriteCreateFactory(
          DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory),
          reinterpret_cast<IUnknown**>(factory.GetAddressOf()))) ||
      FAILED(factory->GetSystemFontCollection(&collection))) {
    return families;
  }
  const UINT32 count = collection->GetFontFamilyCount();
  for (UINT32 i = 0; i < count; i++) {
    ComPtr<IDWriteFontFamily> family;
    if (FAILED(collection->GetFontFamily(i, &family))) continue;
    const std::string name = Utf8(NameOf(family.Get()));
    if (name.empty()) continue;
    families.push_back(flutter::CustomEncodableValue(
        FontFamilyInfo(name, IsMonospaced(family.Get()))));
  }
  return families;
}

}  // namespace rose_shell
