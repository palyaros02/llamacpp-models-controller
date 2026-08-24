import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property string apiBase: String(Plasmoid.configuration.apiUrl || "").replace(/\/+$/, "")
    readonly property string apiKey: Plasmoid.configuration.apiKey || ""
    readonly property int pollIntervalMs: 1000 * Math.max(1, Number(Plasmoid.configuration.pollInterval) || 5)

    property var models: []
    property string fingerprint: ""
    property string errorText: ""
    property string pendingModel: ""
    property string pendingTarget: ""
    property string failedModel: ""
    property bool refreshing: false

    Plasmoid.title: "llama.cpp models Plasma controller"
    Plasmoid.icon: "network-server"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    function modelStatus(model) {
        return model && model.status && model.status.value || "unknown"
    }

    function shortName(id) {
        const base = id.split(":")[0]
        const parts = base.split("-")
        const family = parts[0].toLowerCase()
        if (parts.length > 1 && (family === "qwen" || family === "ornith")) {
            return family[0].toUpperCase() + family.slice(1) + " " + parts[1]
        }
        return base.length > 16 ? base.slice(0, 15) + "..." : base
    }

    function statusColor(status) {
        const colors = {
            "loaded": "#48c774",
            "sleeping": "#e6a93d",
            "loading": "#4aa3df",
            "downloading": "#4aa3df",
            "unloaded": "#7f8792"
        }
        return colors[status] || "#e05252"
    }

    function actionFor(status) {
        if (status === "loaded") {
            return {"path": "/models/unload", "target": "unloaded"}
        }
        if (status === "sleeping") {
            return {"path": "/tokenize", "target": "loaded"}
        }
        if (status === "unloaded") {
            return {"path": "/models/load", "target": "loaded"}
        }
        return null
    }

    function fail(message) {
        errorText = message
        refreshing = false
    }

    function clearPending() {
        pendingModel = ""
        pendingTarget = ""
    }

    function apiRequest(method, path, payload, callback) {
        const xhr = new XMLHttpRequest()
        let finished = false

        function finish() {
            if (finished) {
                return
            }
            finished = true

            let response = null
            try {
                response = xhr.responseText ? JSON.parse(xhr.responseText) : null
            } catch (error) {
            }
            callback(xhr.status, response)
        }

        xhr.open(method, apiBase + path)
        xhr.setRequestHeader("Authorization", "Bearer " + apiKey)
        if (payload !== null) {
            xhr.setRequestHeader("Content-Type", "application/json")
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                finish()
            }
        }
        xhr.onerror = finish
        xhr.send(payload === null ? null : JSON.stringify(payload))
    }

    function updateModels(data) {
        const nextFingerprint = data.map(function(model) {
            return model.id + ":" + modelStatus(model)
        }).join("|")

        if (nextFingerprint !== fingerprint) {
            models = data
            fingerprint = nextFingerprint
        }
        errorText = ""

        for (let i = 0; pendingModel && i < data.length; ++i) {
            if (data[i].id === pendingModel && modelStatus(data[i]) === pendingTarget) {
                clearPending()
                failedModel = ""
            }
        }
    }

    function refreshModels() {
        if (refreshing) {
            return
        }
        if (!apiBase || !apiKey) {
            fail(!apiBase ? "URL is not configured" : "API key is not configured")
            return
        }

        refreshing = true
        apiRequest("GET", "/v1/models", null, function(status, response) {
            refreshing = false
            if (status === 0) {
                fail("Cannot connect to llama-server")
                return
            }
            if (status === 401 || status === 403) {
                fail("Authentication failed")
                return
            }
            if (status < 200 || status >= 300) {
                fail("Server unavailable: HTTP " + status)
                return
            }
            if (!response || !Array.isArray(response.data)) {
                fail("Invalid server response")
                return
            }
            if (response.data.length === 0) {
                fail("The server returned no models")
                return
            }
            updateModels(response.data)
        })
    }

    function actionFailed(modelId, message) {
        clearPending()
        failedModel = modelId
        console.warn("Llama Models: " + message)
    }

    function toggleModel(model) {
        const status = modelStatus(model)
        const action = actionFor(status)
        if (!action || pendingModel) {
            return
        }

        const payload = {"model": model.id}
        if (status === "sleeping") {
            payload.content = ""
        }

        pendingModel = model.id
        pendingTarget = action.target
        failedModel = ""
        errorText = ""

        apiRequest("POST", action.path, payload, function(statusCode, response) {
            if (statusCode >= 200 && statusCode < 300) {
                refreshModels()
                return
            }
            const serverMessage = response && response.error && response.error.message
            actionFailed(model.id, serverMessage || (statusCode === 0
                ? "Cannot connect to llama-server"
                : "Failed to toggle the model"))
        })
    }

    function resetConnection() {
        models = []
        fingerprint = ""
        errorText = ""
        clearPending()
        failedModel = ""
        refreshModels()
    }

    onApiBaseChanged: resetConnection()
    onApiKeyChanged: resetConnection()
    onPollIntervalMsChanged: refreshModels()

    Timer {
        interval: root.pendingModel ? 1000 : root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshModels()
    }

    fullRepresentation: Item {
        id: surface

        readonly property real spacing: Kirigami.Units.smallSpacing
        readonly property real minimumCellWidth: Kirigami.Units.gridUnit * 5
        readonly property real minimumCellHeight: Kirigami.Units.gridUnit * 2
        readonly property int itemCount: root.errorText ? 1 : Math.max(1, root.models.length)
        readonly property bool horizontalPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        readonly property bool verticalFlow: Plasmoid.formFactor === PlasmaCore.Types.Vertical
            || (Plasmoid.formFactor === PlasmaCore.Types.Planar && width <= height * 1.35)
        readonly property int columnCount: verticalFlow ? 1 : Math.min(itemCount, Math.max(1,
            Math.floor((width - spacing) / (minimumCellWidth + spacing))))

        implicitWidth: horizontalPanel
            ? itemCount * minimumCellWidth + (itemCount + 1) * spacing
            : minimumCellWidth + 2 * spacing
        implicitHeight: horizontalPanel
            ? minimumCellHeight + 2 * spacing
            : itemCount * minimumCellHeight + (itemCount + 1) * spacing

        Layout.minimumWidth: minimumCellWidth + 2 * spacing
        Layout.minimumHeight: minimumCellHeight + 2 * spacing
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight

        GridLayout {
            anchors.fill: parent
            anchors.margins: surface.spacing
            columns: surface.columnCount
            columnSpacing: surface.spacing
            rowSpacing: surface.spacing
            uniformCellWidths: true
            uniformCellHeights: true

            PlasmaComponents3.Button {
                visible: root.errorText !== ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: "Error"
                icon.name: "data-error"
                onClicked: root.refreshModels()
            }

            PlasmaComponents3.Button {
                visible: !root.errorText && root.models.length === 0
                enabled: false
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: "Connecting..."
                icon.name: "network-server"
            }

            Repeater {
                model: root.errorText ? [] : root.models

                delegate: PlasmaCore.ToolTipArea {
                    id: modelToolTip

                    required property var modelData
                    readonly property string currentStatus: root.modelStatus(modelData)
                    readonly property bool pending: root.pendingModel === modelData.id

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: true
                    interactive: false
                    location: Plasmoid.location
                    mainText: modelData.id
                    subText: "Status: " + currentStatus

                    PlasmaComponents3.Button {
                        id: modelButton

                        anchors.fill: parent
                        enabled: root.actionFor(modelToolTip.currentStatus)
                            && (!root.pendingModel || modelToolTip.pending)
                        text: root.shortName(modelToolTip.modelData.id)
                        leftPadding: Kirigami.Units.smallSpacing
                        rightPadding: Kirigami.Units.smallSpacing
                        onClicked: root.toggleModel(modelToolTip.modelData)

                        contentItem: RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: Kirigami.Units.smallSpacing * 1.5
                                implicitHeight: implicitWidth
                                radius: width / 2
                                color: root.statusColor(root.failedModel === modelToolTip.modelData.id
                                    ? "error"
                                    : (modelToolTip.pending ? "loading" : modelToolTip.currentStatus))

                                SequentialAnimation on opacity {
                                    running: modelToolTip.pending || modelToolTip.currentStatus === "loading"
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.35; duration: 550 }
                                    NumberAnimation { to: 1; duration: 550 }
                                }
                            }

                            PlasmaComponents3.Label {
                                Layout.alignment: Qt.AlignVCenter
                                text: modelButton.text
                                elide: Text.ElideRight
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }
                }
            }
        }
    }
}
