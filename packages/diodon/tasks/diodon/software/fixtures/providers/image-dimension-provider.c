#include <gtk/gtk.h>
#include <string.h>

static void provide(GtkClipboard *clipboard, GtkSelectionData *selection,
                    guint target, gpointer data) {
    gtk_selection_data_set_pixbuf(selection, GDK_PIXBUF(data));
}

static void released(GtkClipboard *clipboard, gpointer data) {
    g_object_unref(data);
    gtk_main_quit();
}

static gboolean timed_out(gpointer data) {
    gtk_main_quit();
    return G_SOURCE_REMOVE;
}

int main(int argc, char **argv) {
    if (argc != 2 || (strcmp(argv[1], "narrow") != 0 &&
                      strcmp(argv[1], "square") != 0 &&
                      strcmp(argv[1], "control") != 0)) {
        g_printerr("usage: %s narrow|square|control\n", argv[0]);
        return 2;
    }

    gtk_init(&argc, &argv);
    gboolean narrow = strcmp(argv[1], "narrow") == 0;
    gboolean control = strcmp(argv[1], "control") == 0;
    gint width = narrow ? 1 : 2;
    gint height = narrow ? 4 : 2;
    GdkPixbuf *image = gdk_pixbuf_new(GDK_COLORSPACE_RGB, TRUE, 8,
                                      width, height);
    if (image == NULL) return 3;
    gdk_pixbuf_fill(image, control ? 0x0000ffff : 0xff0000ff);
    gsize byte_count = (gsize) height * (gsize) gdk_pixbuf_get_rowstride(image);
    gchar *digest = g_compute_checksum_for_data(G_CHECKSUM_SHA1,
                                                gdk_pixbuf_get_pixels(image),
                                                byte_count);
    g_print("mode=%s width=%d height=%d rowstride=%d pixel_sha1=%s\n",
            argv[1], width, height, gdk_pixbuf_get_rowstride(image), digest);
    g_free(digest);
    fflush(stdout);

    GtkTargetEntry target = {"image/png", 0, 1};
    GtkClipboard *clipboard = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
    if (!gtk_clipboard_set_with_data(clipboard, &target, 1,
                                     provide, released, image)) {
        g_object_unref(image);
        return 4;
    }
    g_timeout_add_seconds(30, timed_out, NULL);
    gtk_main();
    return 0;
}
