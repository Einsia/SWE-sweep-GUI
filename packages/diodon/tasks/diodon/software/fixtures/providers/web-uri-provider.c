#include <gtk/gtk.h>
#include <string.h>

enum { TARGET_TEXT = 1, TARGET_URI = 2 };

static const char *web_link;

static void provide(GtkClipboard *clipboard, GtkSelectionData *selection,
                    guint target, gpointer data) {
    if (target == TARGET_TEXT) {
        gtk_selection_data_set_text(selection, web_link, -1);
    } else {
        gchar *uris[] = {(gchar *)web_link, NULL};
        gtk_selection_data_set_uris(selection, uris);
    }
}

static void released(GtkClipboard *clipboard, gpointer data) {
    gtk_main_quit();
}

static gboolean timed_out(gpointer data) {
    gtk_main_quit();
    return G_SOURCE_REMOVE;
}

int main(int argc, char **argv) {
    if (argc != 2 || (strcmp(argv[1], "mixed") != 0 &&
                      strcmp(argv[1], "text-only") != 0)) {
        g_printerr("usage: %s mixed|text-only\n", argv[0]);
        return 2;
    }

    gtk_init(&argc, &argv);
    gboolean mixed = strcmp(argv[1], "mixed") == 0;
    web_link = mixed ? "https://example.invalid/diodon-mixed" :
                   "https://example.invalid/diodon-control";
    GtkTargetEntry targets[] = {
        {"UTF8_STRING", 0, TARGET_TEXT},
        {"text/uri-list", 0, TARGET_URI},
    };
    GtkClipboard *clipboard = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
    if (!gtk_clipboard_set_with_data(clipboard, targets, mixed ? 2 : 1,
                                     provide, released, NULL)) {
        return 3;
    }

    g_print("mode=%s text=%s uri=%s\n", argv[1], web_link,
            mixed ? web_link : "none");
    fflush(stdout);
    g_timeout_add_seconds(90, timed_out, NULL);
    gtk_main();
    return 0;
}
