#include <GL/gl.h>
#include <GL/glx.h>
#include <X11/Xlib.h>
#include <stdio.h>
#include <time.h>
#include <unistd.h>

int main(void) {
    Display *display = XOpenDisplay(NULL);
    if (!display) return 1;
    int attrs[] = {GLX_RGBA, GLX_DOUBLEBUFFER, None};
    XVisualInfo *visual = glXChooseVisual(display, DefaultScreen(display), attrs);
    if (!visual) return 2;
    Colormap map = XCreateColormap(display, RootWindow(display, visual->screen), visual->visual, AllocNone);
    XSetWindowAttributes wa = {.colormap = map, .event_mask = ExposureMask};
    Window window = XCreateWindow(display, RootWindow(display, visual->screen), 20, 20, 400, 300, 0, visual->depth, InputOutput, visual->visual, CWColormap | CWEventMask, &wa);
    XStoreName(display, window, "MED-045 GLX fixture");
    XMapWindow(display, window);
    GLXContext context = glXCreateContext(display, visual, NULL, True);
    if (!context || !glXMakeCurrent(display, window, context)) return 3;
    for (int frame = 0; frame < 400; frame++) {
        glViewport(0, 0, 400, 300);
        glClearColor((frame % 20) / 20.0f, 0.2f, 0.8f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);
        glXSwapBuffers(display, window);
        usleep(50000);
    }
    glXMakeCurrent(display, None, NULL);
    glXDestroyContext(display, context);
    XDestroyWindow(display, window);
    XCloseDisplay(display);
    return 0;
}
