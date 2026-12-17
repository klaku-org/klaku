#include "background_blur.h"

#include <gdk/gdkwayland.h>
#include <wayland-client.h>

#include <cstring>

#include "ext-background-effect-v1-client-protocol.h"

namespace {

// Bound on a queue of our own, so that reading the compositor's answers
// dispatches none of GTK's events.
wl_event_queue* queue = nullptr;
wl_compositor* compositor = nullptr;
ext_background_effect_manager_v1* manager = nullptr;
uint32_t capabilities = 0;

// Kept for the window's life: the blur lasts as long as the object.
ext_background_effect_surface_v1* effect = nullptr;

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

void on_realize(GtkWidget* widget, gpointer) {
  wl_surface* surface =
      gdk_wayland_window_get_wl_surface(gtk_widget_get_window(widget));
  if (surface == nullptr || effect != nullptr) return;
  effect = ext_background_effect_manager_v1_get_background_effect(manager,
                                                                  surface);
  // All of the window, however it is resized: the compositor clips the
  // region to the surface, and blurs only what shows through.
  wl_region* region = wl_compositor_create_region(compositor);
  wl_region_add(region, 0, 0, INT32_MAX, INT32_MAX);
  ext_background_effect_surface_v1_set_blur_region(effect, region);
  wl_region_destroy(region);
  // Applied with the surface's next commit, GTK's next frame.
  wl_display_flush(gdk_wayland_display_get_wl_display(
      gdk_window_get_display(gtk_widget_get_window(widget))));
}

}  // namespace

gboolean background_blur_available() {
  GdkDisplay* display = gdk_display_get_default();
  if (!GDK_IS_WAYLAND_DISPLAY(display)) return FALSE;
  if (queue != nullptr) {
    return manager != nullptr &&
           (capabilities & EXT_BACKGROUND_EFFECT_MANAGER_V1_CAPABILITY_BLUR);
  }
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
  return compositor != nullptr && manager != nullptr &&
         (capabilities & EXT_BACKGROUND_EFFECT_MANAGER_V1_CAPABILITY_BLUR);
}

void background_blur_request(GtkWindow* window) {
  if (!background_blur_available()) return;
  if (gtk_widget_get_realized(GTK_WIDGET(window))) {
    on_realize(GTK_WIDGET(window), nullptr);
  } else {
    g_signal_connect(window, "realize", G_CALLBACK(on_realize), nullptr);
  }
}
