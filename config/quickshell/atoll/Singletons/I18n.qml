pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    Component.onCompleted: {
        if (!String.prototype.arg) {
            String.prototype.arg = function() {
                var res = String(this);
                for (var i = 0; i < arguments.length; i++) {
                    res = res.replace("%" + (i + 1), String(arguments[i]));
                }
                return res;
            };
        }
    }

    function tr(s) {
        return String(s);
    }
}
