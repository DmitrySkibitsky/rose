#include "system_fonts.h"

#include "messages.g.h"

#include <gtk/gtk.h>
#include <pango/pangocairo.h>

namespace {

constexpr char kInterfaceSchema[] = "org.gnome.desktop.interface";

// The family of a Pango font description such as "ZedMono Nerd Font 15".
gchar* family_of(const gchar* description) {
  if (description == nullptr || *description == '\0') return nullptr;
  PangoFontDescription* font = pango_font_description_from_string(description);
  const char* family = pango_font_description_get_family(font);
  gchar* result = family != nullptr ? g_strdup(family) : nullptr;
  pango_font_description_free(font);
  return result;
}

// A font key of the GNOME interface settings, which desktops other than
// GNOME fill in as well; null when the schema is not installed (looking it
// up with g_settings_new would abort).
gchar* desktop_font(const char* key) {
  GSettingsSchemaSource* source = g_settings_schema_source_get_default();
  if (source == nullptr) return nullptr;
  g_autoptr(GSettingsSchema) schema =
      g_settings_schema_source_lookup(source, kInterfaceSchema, TRUE);
  if (schema == nullptr || !g_settings_schema_has_key(schema, key)) {
    return nullptr;
  }
  g_autoptr(GSettings) settings = g_settings_new(kInterfaceSchema);
  g_autofree gchar* description = g_settings_get_string(settings, key);
  return family_of(description);
}

// GTK's own interface font, from XSETTINGS or settings.ini.
gchar* gtk_font() {
  GtkSettings* settings = gtk_settings_get_default();
  if (settings == nullptr) return nullptr;
  g_autofree gchar* description = nullptr;
  g_object_get(settings, "gtk-font-name", &description, nullptr);
  return family_of(description);
}

RoseShellFontsApiDefaultsResponse* handle_defaults(gpointer) {
  g_autofree gchar* interface_font = desktop_font("font-name");
  if (interface_font == nullptr) interface_font = gtk_font();
  g_autofree gchar* monospace_font = desktop_font("monospace-font-name");
  g_autoptr(RoseShellDesktopFonts) fonts =
      rose_shell_desktop_fonts_new(interface_font, monospace_font);
  return rose_shell_fonts_api_defaults_response_new(fonts);
}

// Every installed family, with whether it is monospaced.
RoseShellFontsApiFamiliesResponse* handle_families(gpointer) {
  PangoFontFamily** list = nullptr;
  int count = 0;
  pango_font_map_list_families(pango_cairo_font_map_get_default(), &list,
                               &count);
  g_autoptr(FlValue) families = fl_value_new_list();
  for (int i = 0; i < count; i++) {
    g_autoptr(RoseShellFontFamilyInfo) family = rose_shell_font_family_info_new(
        pango_font_family_get_name(list[i]),
        pango_font_family_is_monospace(list[i]));
    fl_value_append_take(
        families, fl_value_new_custom_object(rose_shell_font_family_info_type_id,
                                             G_OBJECT(family)));
  }
  g_free(list);
  return rose_shell_fonts_api_families_response_new(families);
}

constexpr RoseShellFontsApiVTable kFontsApi = {
    .defaults = handle_defaults,
    .families = handle_families,
};

}  // namespace

void system_fonts_register(FlBinaryMessenger* messenger) {
  rose_shell_fonts_api_set_method_handlers(messenger, nullptr, &kFontsApi,
                                           nullptr, nullptr);
}
