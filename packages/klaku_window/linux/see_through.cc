// A window made see-through, only where the compositor blurs what is
// behind it: Wayland's ext-background-effect-v1, where the compositor
// offers it with blur. GNOME does not; KDE does. A window seen through
// unblurred is the desktop's clutter under the app's words, so elsewhere,
// X11 among them, the window is left opaque.
//
// Called from Dart over FFI (AppWindow.seeThrough), once the window and
// its FlView are realized: on Wayland every window has an alpha channel
// already, so no visual has to be chosen before.

#include <flutter_linux/flutter_linux.h>
#include <gdk/gdkwayland.h>
#include <gtk/gtk.h>
#include <wayland-client.h>

#include <cstring>

#include "ext-background-effect-v1-client-protocol.h"

namespace {

// What klaku_window's Gtk.isClear reads.
constexpr char kMark[] = "klaku-see-through";

// Bound on a queue of our own, so that reading the compositor's answers
// dispatches none of GTK's events.
wl_event_queue* queue = nullptr;
wl_compositor* compositor = nullptr;
ext_background_effect_manager_v1* manager = nullptr;
uint32_t capabilities = 0;

void on_capabilities(void*, ext_background_effect_manager_v1*, uint32_t flags) {
  capabilities = flags;
}

const ext_background_effect_manager_v1_listener manager_listener = {
    on_capabilities,
};

void on_global(void*, wl_registry* registry, uint32_t name,
               const char* interface, uint32_t) {
  if (strcmp(interface, wl_compositor_interface.name) == 0) {
    compositor = static_cast<wl_compositor*>(
        wl_registry_bind(registry, name, &wl_compositor_interface, 1));
  } else if (strcmp(interface,
                    ext_background_effect_manager_v1_interface.name) == 0) {
    manager = static_cast<ext_background_effect_manager_v1*>(wl_registry_bind(
        registry, name, &ext_background_effect_manager_v1_interface, 1));
    ext_background_effect_manager_v1_add_listener(manager, &manager_listener,
                                                  nullptr);
  }
}

void on_global_remove(void*, wl_registry*, uint32_t) {}

const wl_registry_listener registry_listener = {on_global, on_global_remove};

// Whether the compositor blurs behind a surface that asks; asked once.
bool blur_available(GdkDisplay* display) {
  if (queue == nullptr) {
    wl_display* wayland = gdk_wayland_display_get_wl_display(display);
    queue = wl_display_create_queue(wayland);
    auto* wrapped = static_cast<wl_display*>(wl_proxy_create_wrapper(wayland));
    wl_proxy_set_queue(reinterpret_cast<wl_proxy*>(wrapped), queue);
    wl_registry* registry = wl_display_get_registry(wrapped);
    wl_proxy_wrapper_destroy(wrapped);
    wl_registry_add_listener(registry, &registry_listener, nullptr);
    // The globals, then what the manager bound among them says it can do.
    wl_display_roundtrip_queue(wayland, queue);
    if (manager != nullptr) wl_display_roundtrip_queue(wayland, queue);
  }
  return compositor != nullptr && manager != nullptr &&
         (capabilities & EXT_BACKGROUND_EFFECT_MANAGER_V1_CAPABILITY_BLUR);
}

}  // namespace

// Makes [window] see-through where the app draws nothing, the compositor
// blurring what is behind, if it can; says whether it is. Asked again, the
// same answer.
extern "C" __attribute__((visibility("default"))) gboolean
klaku_window_see_through(GtkWindow* window) {
  if (g_object_get_data(G_OBJECT(window), kMark) != nullptr) return TRUE;
  GdkWindow* gdk_window = gtk_widget_get_window(GTK_WIDGET(window));
  if (gdk_window == nullptr) return FALSE;
  GdkDisplay* display = gdk_window_get_display(gdk_window);
  if (!GDK_IS_WAYLAND_DISPLAY(display) || !blur_available(display)) {
    return FALSE;
  }
  wl_surface* surface = gdk_wayland_window_get_wl_surface(gdk_window);
  GtkWidget* view = gtk_bin_get_child(GTK_BIN(window));
  if (surface == nullptr || view == nullptr || !FL_IS_VIEW(view)) return FALSE;

  // All of the window, however it is resized: the compositor clips the
  // region to the surface, and blurs only what shows through. Kept for the
  // window's life: the blur lasts as long as the object.
  ext_background_effect_surface_v1* effect =
      ext_background_effect_manager_v1_get_background_effect(manager, surface);
  wl_region* region = wl_compositor_create_region(compositor);
  wl_region_add(region, 0, 0, INT32_MAX, INT32_MAX);
  ext_background_effect_surface_v1_set_blur_region(effect, region);
  wl_region_destroy(region);

  // Clear under what the app draws; the app fills what is to be solid.
  gtk_widget_set_app_paintable(GTK_WIDGET(window), TRUE);
  GdkRGBA clear = {0, 0, 0, 0};
  fl_view_set_background_color(FL_VIEW(view), &clear);
  g_object_set_data(G_OBJECT(window), kMark, effect);

  // Applied with the surface's next commit, GTK's next frame.
  wl_display_flush(gdk_wayland_display_get_wl_display(display));
  gtk_widget_queue_draw(view);
  return TRUE;
}
