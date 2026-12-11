#include <gtk/gtk.h>
#include <string.h>

enum { TARGET_TEXT = 1, TARGET_IMAGE = 2 };

static void provide(GtkClipboard *clipboard, GtkSelectionData *selection,
                    guint target, gpointer data) {
    if (target == TARGET_TEXT) {
        gtk_selection_data_set_text(selection, "", 0);
    } else {
        gtk_selection_data_set_pixbuf(selection, GDK_PIXBUF(data));
    }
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
    if (argc != 2 || (strcmp(argv[1], "mixed") != 0 &&
                      strcmp(argv[1], "image-only") != 0)) {
        g_printerr("usage: %s mixed|image-only\n", argv[0]);
        return 2;
    }

    gtk_init(&argc, &argv);
    gboolean use_mixed = strcmp(argv[1], "mixed") == 0;
    GdkPixbuf *image = gdk_pixbuf_new(GDK_COLORSPACE_RGB, TRUE, 8, 16, 16);
    if (image == NULL) return 3;
    gdk_pixbuf_fill(image, use_mixed ? 0xff0000ff : 0x0000ffff);

    GtkTargetEntry mixed[] = {
        {"UTF8_STRING", 0, TARGET_TEXT},
        {"image/png", 0, TARGET_IMAGE},
    };
    GtkTargetEntry only_image[] = {{"image/png", 0, TARGET_IMAGE}};
    GtkClipboard *clipboard = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
    if (!gtk_clipboard_set_with_data(clipboard,
            use_mixed ? mixed : only_image, use_mixed ? 2 : 1,
            provide, released, image)) {
        g_object_unref(image);
        return 4;
    }

    g_print("mode=%s text_bytes=0 image=16x16 RGBA color=%s\n",
            argv[1], use_mixed ? "red" : "blue");
    fflush(stdout);
    g_timeout_add_seconds(30, timed_out, NULL);
    gtk_main();
    return 0;
}
