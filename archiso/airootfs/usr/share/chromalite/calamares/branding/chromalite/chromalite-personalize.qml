// Design und Linux-Erfahrungsstufe fuer die erste Einrichtung.
// Die Auswahl landet in Global Storage und wird vom shellprocess-Modul
// (apply-personalization.sh) in die Zielinstallation geschrieben.
import io.calamares.core 1.0
import io.calamares.ui 1.0

import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.3

Rectangle {
    id: root

    width: parent ? parent.width : 892
    height: parent ? parent.height : 640

    property string design: "chromalite"
    property string knowledge: "beginner"

    readonly property color surface: Branding.styleString(Branding.SidebarBackground)
    readonly property color ink: Branding.styleString(Branding.SidebarText)
    readonly property color primary: Branding.styleString(Branding.SidebarBackgroundCurrent)
    readonly property color card: Qt.lighter(surface, 1.35)
    readonly property color borderIdle: Qt.rgba(ink.r, ink.g, ink.b, 0.22)

    color: surface

    function selectDesign(value) {
        design = value
        Global.insert("chromalite_design", value)
    }

    function selectKnowledge(value) {
        knowledge = value
        Global.insert("chromalite_knowledge", value)
    }

    function onLeave() {
        Global.insert("chromalite_design", design)
        Global.insert("chromalite_knowledge", knowledge)
    }

    Component.onCompleted: {
        var savedDesign = Global.value("chromalite_design")
        if (savedDesign !== undefined && savedDesign !== null && String(savedDesign) !== "") {
            design = String(savedDesign)
        } else {
            Global.insert("chromalite_design", design)
        }

        var savedKnowledge = Global.value("chromalite_knowledge")
        if (savedKnowledge !== undefined && savedKnowledge !== null && String(savedKnowledge) !== "") {
            knowledge = String(savedKnowledge)
        } else {
            Global.insert("chromalite_knowledge", knowledge)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: qsTr("Make ChromaLite yours")
            color: root.ink
            font.family: "Adwaita Sans"
            font.pixelSize: 23
            font.bold: true
        }

        Text {
            Layout.fillWidth: true
            text: qsTr("Choose the desktop layout you want to start with and how much Linux background you already have. You can change both later in Chromashell Settings.")
            color: root.ink
            opacity: 0.72
            font.family: "Adwaita Sans"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            lineHeight: 1.15
        }

        Item { Layout.preferredHeight: 8 }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 22

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Text {
                    text: qsTr("Desktop design")
                    color: root.ink
                    font.family: "Adwaita Sans"
                    font.pixelSize: 15
                    font.bold: true
                }

                Repeater {
                    model: [
                        {
                            value: "chromalite",
                            title: qsTr("ChromaLite"),
                            description: qsTr("Our default: top bar, tiling windows and the complete Chromashell look.")
                        },
                        {
                            value: "windows",
                            title: qsTr("Windows-like"),
                            description: qsTr("Taskbar at the bottom, floating windows and window title bars with controls.")
                        },
                        {
                            value: "custom",
                            title: qsTr("Custom"),
                            description: qsTr("Start with ChromaLite defaults and open Chromashell Settings on first login to configure everything yourself.")
                        }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 98
                        radius: 14
                        color: root.card
                        border.width: root.design === modelData.value ? 2 : 1
                        border.color: root.design === modelData.value ? root.primary : root.borderIdle

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectDesign(modelData.value)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                Layout.alignment: Qt.AlignTop
                                radius: 10
                                color: "transparent"
                                border.width: 2
                                border.color: root.design === modelData.value ? root.primary : root.borderIdle

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: root.primary
                                    visible: root.design === modelData.value
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title
                                    color: root.ink
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.description
                                    color: root.ink
                                    opacity: 0.72
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.15
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Text {
                    text: qsTr("Linux knowledge")
                    color: root.ink
                    font.family: "Adwaita Sans"
                    font.pixelSize: 15
                    font.bold: true
                }

                Repeater {
                    model: [
                        {
                            value: "beginner",
                            title: qsTr("Beginner"),
                            description: qsTr("Plain-language explanations and guided steps whenever ChromaLite introduces a tool.")
                        },
                        {
                            value: "intermediate",
                            title: qsTr("Intermediate"),
                            description: qsTr("Short explanations with commands when they help, without hiding the important details.")
                        },
                        {
                            value: "advanced",
                            title: qsTr("Advanced"),
                            description: qsTr("Technical details and direct commands, without hand-holding.")
                        }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 98
                        radius: 14
                        color: root.card
                        border.width: root.knowledge === modelData.value ? 2 : 1
                        border.color: root.knowledge === modelData.value ? root.primary : root.borderIdle

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectKnowledge(modelData.value)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                Layout.alignment: Qt.AlignTop
                                radius: 10
                                color: "transparent"
                                border.width: 2
                                border.color: root.knowledge === modelData.value ? root.primary : root.borderIdle

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: root.primary
                                    visible: root.knowledge === modelData.value
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title
                                    color: root.ink
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.description
                                    color: root.ink
                                    opacity: 0.72
                                    font.family: "Adwaita Sans"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.15
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.design === "custom"
                ? qsTr("Custom: Chromashell Settings opens once after your first login.")
                : qsTr("You can adjust all design options later in Chromashell Settings.")
            color: root.ink
            opacity: 0.58
            font.family: "Adwaita Sans"
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }
}
