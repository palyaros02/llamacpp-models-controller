import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_apiUrl: apiUrl.text
    property alias cfg_apiKey: apiKey.text
    property alias cfg_pollInterval: pollInterval.value

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.TextField {
            id: apiUrl

            Layout.fillWidth: true
            Kirigami.FormData.label: "URL:"
            placeholderText: "http://127.0.0.1:8080"
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
        }

        QQC2.TextField {
            id: apiKey

            Layout.fillWidth: true
            Kirigami.FormData.label: "API-key:"
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhNoPredictiveText
        }

        QQC2.SpinBox {
            id: pollInterval

            Kirigami.FormData.label: "Polling Interval, s:"
            from: 1
            to: 3600
            editable: true
        }
    }
}
