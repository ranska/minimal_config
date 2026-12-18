#!/usr/bin/env python3
"""Gestes à trois ou quatre doigts sur le pavé tactile, pour GNOME sous X11.

  vers le haut      ouvre l'aperçu des fenêtres
  vers le bas       le ferme
  gauche, droite    bureau voisin, dans le sens du défilement :
                    classique (molette) : gauche ramène au bureau précédent
                    naturel (téléphone) : gauche mène au bureau suivant

Se lance avec « mon_touchpad gestes ». Sous X11, GNOME ignore ces gestes ; le
serveur X (21.1 ou plus récent) les transmet pourtant à qui les demande. Aucun
droit particulier n'est nécessaire, et rien d'autre que Python.

  gestes.py            agit
  gestes.py essai      affiche les gestes reconnus, sans agir
  gestes.py verifier   dit seulement si c'est possible ici
"""
import ctypes as c
import fcntl
import os
import signal
import subprocess
import sys

SEUIL = 60  # distance à parcourir ; plus petit, le geste part plus vite
DEBUT, SUITE, FIN = 30, 31, 32  # XI_GestureSwipeBegin, Update, End


class Cookie(c.Structure):  # XGenericEventCookie
    _fields_ = [("type", c.c_int), ("serial", c.c_ulong), ("send_event", c.c_int), ("display", c.c_void_p),
                ("extension", c.c_int), ("evtype", c.c_int), ("cookie", c.c_uint), ("data", c.c_void_p)]


class Message(c.Structure):  # XClientMessageEvent
    _fields_ = [("type", c.c_int), ("serial", c.c_ulong), ("send_event", c.c_int), ("display", c.c_void_p),
                ("window", c.c_ulong), ("message_type", c.c_ulong), ("format", c.c_int), ("data", c.c_long * 5)]


class Evenement(c.Union):  # XEvent
    _fields_ = [("type", c.c_int), ("cookie", Cookie), ("message", Message), ("place", c.c_long * 24)]


class Geste(c.Structure):  # XIGestureSwipeEvent, jusqu'aux déplacements
    _fields_ = [("type", c.c_int), ("serial", c.c_ulong), ("send_event", c.c_int), ("display", c.c_void_p),
                ("extension", c.c_int), ("evtype", c.c_int), ("time", c.c_ulong), ("deviceid", c.c_int),
                ("sourceid", c.c_int), ("doigts", c.c_int), ("root", c.c_ulong), ("event", c.c_ulong),
                ("child", c.c_ulong), ("root_x", c.c_double), ("root_y", c.c_double), ("event_x", c.c_double),
                ("event_y", c.c_double), ("dx", c.c_double), ("dy", c.c_double)]


class Masque(c.Structure):  # XIEventMask
    _fields_ = [("deviceid", c.c_int), ("mask_len", c.c_int), ("mask", c.POINTER(c.c_ubyte))]


class Modificateurs(c.Structure):  # XIGrabModifiers
    _fields_ = [("modifiers", c.c_int), ("status", c.c_int)]


def arret(message):
    sys.exit("gestes : " + message)


try:
    X, XI = c.CDLL("libX11.so.6"), c.CDLL("libXi.so.6")
    X.XOpenDisplay.restype = c.c_void_p
    X.XDefaultRootWindow.restype = X.XInternAtom.restype = c.c_ulong
    demander = XI.XIGrabSwipeGestureBegin
except (OSError, AttributeError):
    arret("la bibliothèque libXi 1.8 ou plus récente est nécessaire.")

ecran = c.c_void_p(X.XOpenDisplay(None))
if not ecran:
    arret("aucun écran X11 (variable DISPLAY).")
racine = c.c_ulong(X.XDefaultRootWindow(ecran))


def preparer():
    """Demande au serveur tous les gestes, où que soit le pointeur."""
    extension, a, b = c.c_int(), c.c_int(), c.c_int()
    if not X.XQueryExtension(ecran, b"XInputExtension", c.byref(extension), c.byref(a), c.byref(b)):
        arret("le serveur X ne gère pas XInput.")
    majeur, mineur = c.c_int(2), c.c_int(4)
    XI.XIQueryVersion(ecran, c.byref(majeur), c.byref(mineur))
    if (majeur.value, mineur.value) < (2, 4):
        arret("le serveur X est trop ancien : il faut la version 21.1 (ou XWayland).")
    bits = (c.c_ubyte * 5)()
    for evenement in (DEBUT, SUITE, FIN):
        bits[evenement >> 3] |= 1 << (evenement & 7)
    # 0 : tous les périphériques, donc aussi le pavé lui-même. C'est ce qui permet
    # de recevoir le geste de fermeture pendant que l'aperçu accapare le pointeur.
    masque = Masque(0, len(bits), bits)
    touches = Modificateurs(c.c_int(1 << 31).value, 0)
    if demander(ecran, 0, racine, 1, 1, 0, c.byref(masque), 1, c.byref(touches)):
        arret("un autre programme utilise déjà les gestes du pavé tactile.")
    X.XSync(ecran, 0)
    return extension.value


def apercu(ouvert):
    subprocess.run(["gdbus", "call", "--session", "--dest", "org.gnome.Shell", "--object-path", "/org/gnome/Shell",
                    "--method", "org.freedesktop.DBus.Properties.Set", "org.gnome.Shell", "OverviewActive",
                    "<true>" if ouvert else "<false>"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def atome(nom):
    return c.c_ulong(X.XInternAtom(ecran, nom, 0))


def nombre(nom):
    genre, taille, lus, reste, valeur = c.c_ulong(), c.c_int(), c.c_ulong(), c.c_ulong(), c.POINTER(c.c_ulong)()
    X.XGetWindowProperty(ecran, racine, atome(nom), c.c_long(0), c.c_long(1), 0, c.c_ulong(0), c.byref(genre),
                         c.byref(taille), c.byref(lus), c.byref(reste), c.byref(valeur))
    resultat = valeur[0] if lus.value else 0
    if valeur:
        X.XFree(valeur)
    return resultat


def bureau(pas):
    """Change de bureau, sans dépasser le premier ni le dernier."""
    cible = nombre(b"_NET_CURRENT_DESKTOP") + pas
    if not 0 <= cible < nombre(b"_NET_NUMBER_OF_DESKTOPS"):
        return
    e = Evenement()
    e.message.type, e.message.window, e.message.format = 33, racine.value, 32  # ClientMessage
    e.message.message_type, e.message.data[0] = atome(b"_NET_CURRENT_DESKTOP").value, cible
    X.XSendEvent(ecran, racine, 0, c.c_long(1 << 19 | 1 << 20), c.byref(e))  # SubstructureNotify et Redirect
    X.XFlush(ecran)


def defilement_naturel():
    """Sens choisi par « mon_touchpad classique » ou « naturel », relu à chaque geste."""
    try:
        r = subprocess.run(["gsettings", "get", "org.gnome.desktop.peripherals.touchpad", "natural-scroll"],
                           capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.SubprocessError):
        return True
    return r.stdout.strip() != "false"


def pas(sens):
    """Les bureaux suivent le défilement : en naturel, ils suivent les doigts comme
    une page ; en classique, ils vont dans l'autre sens, comme avec une molette."""
    n = 1 if sens == "gauche" else -1
    return n if defilement_naturel() else -n


ACTIONS = {"haut": lambda: apercu(True), "bas": lambda: apercu(False),
           "gauche": lambda: bureau(pas("gauche")), "droite": lambda: bureau(pas("droite"))}


def effet(sens):
    if sens in ("haut", "bas"):
        return "ouvre l'aperçu" if sens == "haut" else "ferme l'aperçu"
    return "bureau suivant" if pas(sens) == 1 else "bureau précédent"


def ecouter(extension, agir):
    e, x, y, fait, source, dernier = Evenement(), 0.0, 0.0, False, None, 0
    while True:
        X.XNextEvent(ecran, c.byref(e))
        if e.type != 35 or e.cookie.extension != extension or not X.XGetEventData(ecran, c.byref(e.cookie)):
            continue
        g = c.cast(e.cookie.data, c.POINTER(Geste)).contents
        etape, dx, dy, doigts, appareil, instant = e.cookie.evtype, g.dx, g.dy, g.doigts, g.deviceid, g.time
        X.XFreeEventData(ecran, c.byref(e.cookie))
        # Le même geste peut arriver deux fois, du pavé et du pointeur principal :
        # on suit celui qui a commencé.
        if source not in (None, appareil) and instant - dernier < 1000:
            continue
        dernier = instant
        if etape == DEBUT:
            x, y, fait, source = 0.0, 0.0, False, appareil
        elif etape == FIN:
            source = None
        elif source == appareil and not fait:
            x, y = x + dx, y + dy
            if max(abs(x), abs(y)) >= SEUIL:
                fait = True
                sens = ("gauche" if x < 0 else "droite") if abs(x) > abs(y) else ("haut" if y < 0 else "bas")
                agir(sens, doigts)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "verifier":
        preparer()
    elif mode == "essai":
        extension = preparer()
        print("Glissez trois ou quatre doigts sur le pavé. Ctrl+C pour finir.", flush=True)
        ecouter(extension, lambda sens, doigts: print(f"{doigts} doigts vers : {sens} ({effet(sens)})", flush=True))
    elif mode:
        arret("usage : gestes.py [essai | verifier]")
    else:
        # Un seul exemplaire à la fois ; le fichier contient son numéro.
        verrou = open(os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "gestes-touchpad.pid"), "a+")
        try:
            fcntl.flock(verrou, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            arret("déjà lancé.")
        verrou.truncate(0)
        print(os.getpid(), file=verrou, flush=True)
        ecouter(preparer(), lambda sens, doigts: ACTIONS[sens]())


if __name__ == "__main__":
    # Sans cela, Ctrl+C attendrait le geste suivant pour agir.
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    main()
