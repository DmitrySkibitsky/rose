#include "system_fonts.h"

#include <gtk/gtk.h>
#include <pango/pangocairo.h>

namespace {

constexpr char kChannel[] = "wingbase/system_fonts";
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

FlValue* string_or_null(gchar* value) {
  FlValue* result =
      value != nullptr ? fl_value_new_string(value) : fl_value_new_null();
  g_free(value);
  return result;
}

// {"interface": family?, "monospace": family?}
FlValue* defaults() {
  gchar* interface_font = desktop_font("font-name");
  if (interface_font == nullptr) interface_font = gtk_font();
  FlValue* result = fl_value_new_map();
  fl_value_set_string_take(result, "interface", string_or_null(interface_font));
  fl_value_set_string_take(result, "monospace",
                           string_or_null(desktop_font("monospace-font-name")));
  return result;
}

// [[name, is monospace], ...] of every installed family.
FlValue* families() {
  PangoFontFamily** list = nullptr;
  int count = 0;
  pango_font_map_list_families(pango_cairo_font_map_get_default(), &list,
                               &count);
  FlValue* result = fl_value_new_list();
  for (int i = 0; i < count; i++) {
    FlValue* family = fl_value_new_list();
    fl_value_append_take(family,
                         fl_value_new_string(pango_font_family_get_name(list[i])));
    fl_value_append_take(
        family, fl_value_new_bool(pango_font_family_is_monospace(list[i])));
    fl_value_append_take(result, family);
  }
  g_free(list);
  return result;
}

void handle(FlMethodChannel* channel, FlMethodCall* call, gpointer) {
  const gchar* method = fl_method_call_get_name(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "defaults") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(defaults()));
  } else if (g_strcmp0(method, "families") == 0) {
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(families()));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(call, response, &error)) {
    g_warning("Failed to answer %s: %s", method, error->message);
  }
}

}  // namespace

FlMethodChannel* system_fonts_channel_new(FlBinaryMessenger* messenger) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel =
      fl_method_channel_new(messenger, kChannel, FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, handle, nullptr, nullptr);
  return channel;
}
