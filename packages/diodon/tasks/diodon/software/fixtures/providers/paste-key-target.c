#include <gtk/gtk.h>

static GtkTextBuffer *buffer;

static gboolean on_key(GtkWidget *widget, GdkEventKey *event, gpointer data) {
    gboolean control = (event->state & GDK_CONTROL_MASK) != 0;
    gboolean shift = (event->state & GDK_SHIFT_MASK) != 0;
    if (control && shift && (event->keyval == GDK_KEY_V || event->keyval == GDK_KEY_v)) {
        gchar *text = gtk_clipboard_wait_for_text(gtk_clipboard_get(GDK_SELECTION_CLIPBOARD));
        if (text != NULL) {
            GtkTextIter end;
            gtk_text_buffer_get_end_iter(buffer, &end);
            gtk_text_buffer_insert(buffer, &end, text, -1);
        }
        g_print("key=Ctrl+Shift+V text=%s\n", text != NULL ? text : "(null)");
        g_free(text);
        return TRUE;
    }
    if (shift && event->keyval == GDK_KEY_Insert) {
        g_print("key=Shift+Insert ignored\n");
        return TRUE;
    }
    return FALSE;
}

int main(int argc, char **argv) {
    gtk_init(&argc, &argv);
    GtkWidget *window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(window), "Clipboard Input Sample");
    gtk_window_set_default_size(GTK_WINDOW(window), 460, 220);
    GtkWidget *view = gtk_text_view_new();
    buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(view));
    gtk_container_add(GTK_CONTAINER(window), view);
    g_signal_connect(window, "destroy", G_CALLBACK(gtk_main_quit), NULL);
    g_signal_connect(view, "key-press-event", G_CALLBACK(on_key), NULL);
    gtk_widget_show_all(window);
    gtk_widget_grab_focus(view);
    g_print("ready executable=%s\n", argv[0]);
    gtk_main();
    return 0;
}
