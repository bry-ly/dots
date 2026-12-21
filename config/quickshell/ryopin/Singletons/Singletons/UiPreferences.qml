pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    function brandMark(s) {
        if (s && String(s).trim().length > 0) return String(s).trim();
        return "\u529b";
    }
}
