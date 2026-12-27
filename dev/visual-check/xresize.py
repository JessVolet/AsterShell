"""Resize the nested Niri X11 window inside the test's Gamescope display."""
import ctypes as c
import ctypes.util
import sys
import time

x11 = c.CDLL(ctypes.util.find_library("X11"))
Window = c.c_ulong
Display = c.c_void_p
x11.XOpenDisplay.argtypes = [c.c_char_p]
x11.XOpenDisplay.restype = Display
x11.XDefaultRootWindow.argtypes = [Display]
x11.XDefaultRootWindow.restype = Window
x11.XQueryTree.argtypes = [
    Display, Window, c.POINTER(Window), c.POINTER(Window),
    c.POINTER(c.POINTER(Window)), c.POINTER(c.c_uint),
]
x11.XFetchName.argtypes = [Display, Window, c.POINTER(c.c_char_p)]
x11.XFree.argtypes = [c.c_void_p]
x11.XResizeWindow.argtypes = [Display, Window, c.c_uint, c.c_uint]
x11.XFlush.argtypes = [Display]
x11.XCloseDisplay.argtypes = [Display]

display = x11.XOpenDisplay(None)
if not display:
    raise RuntimeError("No se pudo abrir el display X11 de prueba")
width, height = map(int, sys.argv[1:3])


def resize_niri(window, depth=0):
    name = c.c_char_p()
    if x11.XFetchName(display, window, c.byref(name)) and name:
        try:
            title = name.value or b""
            if b"niri" in title.lower():
                print("Niri:", title.decode(errors="replace"), flush=True)
                x11.XResizeWindow(display, window, width, height)
                x11.XFlush(display)
                return True
        finally:
            x11.XFree(c.cast(name, c.c_void_p))
    if depth >= 4:
        return False
    root, parent = Window(), Window()
    children, count = c.POINTER(Window)(), c.c_uint()
    if not x11.XQueryTree(display, window, c.byref(root), c.byref(parent),
                          c.byref(children), c.byref(count)):
        return False
    try:
        return any(resize_niri(children[i], depth + 1) for i in range(count.value))
    finally:
        if children:
            x11.XFree(c.cast(children, c.c_void_p))


try:
    for attempt in range(50):
        if resize_niri(x11.XDefaultRootWindow(display)):
            break
        time.sleep(.2)
    else:
        raise RuntimeError("No se encontró la ventana Niri de prueba")
finally:
    x11.XCloseDisplay(display)
