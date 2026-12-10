"""Check console navigation through the same QML signal handlers as SDL input."""
import os
from pathlib import Path
import tempfile
import time

from PySide6.QtCore import QCoreApplication, QEvent, QObject, Qt, QUrl
from PySide6.QtGui import QKeyEvent, QWindow
from PySide6.QtQuick import QQuickWindow

from clauxos.launcher import Launcher, QQmlApplicationEngine, QGuiApplication


def wait_for(app, check, description):
    deadline = time.monotonic() + 2
    while time.monotonic() < deadline:
        app.processEvents()
        if check():
            return
        time.sleep(0.01)
    raise RuntimeError(description)


def main():
    app = QGuiApplication([])
    with tempfile.TemporaryDirectory() as root:
        os.environ["XDG_CONFIG_HOME"] = root
        launcher = Launcher()
        engine = QQmlApplicationEngine()
        engine.rootContext().setContextProperty("claux", launcher)
        engine.load(QUrl.fromLocalFile(str(Path(__file__).parents[1] / "clauxos/Main.qml")))
        window = engine.rootObjects()[0]
        if not isinstance(window, QQuickWindow):
            raise RuntimeError("Qt Quick window did not instantiate")
        window.setVisibility(QWindow.Visibility.Windowed)
        window.resize(800, 480)
        wait_for(app, lambda: window.isVisible(), "Console did not become visible")

        def pad(action):
            launcher.input_action.emit(action)
            app.processEvents()

        def opened(name, expected):
            dialog = window.findChild(QObject, name)
            if dialog is None:
                raise RuntimeError(f"No {name} popup in the console")
            wait_for(app, lambda: dialog.property("opened") == expected, name)

        up = QKeyEvent(QEvent.Type.KeyPress, Qt.Key.Key_Up, Qt.KeyboardModifier.NoModifier)
        QCoreApplication.sendEvent(window, up)
        wait_for(app, lambda: window.property("focusIndex") == 1, "Keyboard did not focus Library")
        pad("select")
        opened("libraryDialog", True)
        pad("add")
        opened("addGameDialog", True)
        pad("back")
        opened("addGameDialog", False)
        pad("back")
        opened("libraryDialog", False)

        pad("back")
        pad("up")
        pad("right")
        pad("select")
        opened("storeDialog", True)
        pad("back")
        opened("storeDialog", False)

        pad("back")
        pad("up")
        pad("right")
        pad("right")
        pad("right")
        pad("select")
        opened("settingsDialog", True)
        pad("back")
        opened("settingsDialog", False)

        pad("back")
        pad("left")
        pad("select")
        wait_for(app, lambda: window.visibility() == QWindow.Visibility.Minimized,
                 "Desktop button did not minimize the console")
        window.showFullScreen()
        wait_for(app, lambda: window.visibility() == QWindow.Visibility.FullScreen,
                 "Console did not restore")
        del window
        del engine
    print("CLAUX_CONSOLE_SMOKE_OK")
    app.quit()


if __name__ == "__main__":
    main()
