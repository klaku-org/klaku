#ifndef RUNNER_BACKGROUND_BLUR_H_
#define RUNNER_BACKGROUND_BLUR_H_

#include <gtk/gtk.h>

// A window's background blurred by the compositor, behind where the app
// draws nothing: Wayland's ext-background-effect-v1, where the compositor
// offers it with blur. GNOME does not; KDE does.
//
// Whether the compositor blurs a window that asks. Ask before the window
// is realized, and only then give it an alpha channel: a window seen
// through unblurred is the desktop's clutter under the app's words.
gboolean background_blur_available();

// Asks the compositor to blur behind all of [window], once it is realized.
// Only where background_blur_available().
void background_blur_request(GtkWindow* window);

#endif  // RUNNER_BACKGROUND_BLUR_H_
