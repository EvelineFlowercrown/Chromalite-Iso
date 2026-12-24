// ChromaLite-Sidebar im Chromashell-Look: dunkle warme Matugen-Flächen,
// abgerundete Schritte, aktiver Schritt in Primary (#ffb4aa).
import io.calamares.ui 1.0
import io.calamares.core 1.0

import QtQuick 2.15
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.15

Rectangle {
    id: sideBar
    color: Branding.styleString(Branding.SidebarBackground)
    width: 228

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6

        RowLayout {
            Layout.topMargin: 6
            Layout.bottomMargin: 14
            Layout.fillWidth: true
            spacing: 10

            Image {
                id: logo
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                source: "file:/" + Branding.imagePath(Branding.ProductLogo)
                sourceSize.width: 34
                sourceSize.height: 34
                fillMode: Image.PreserveAspectFit
            }
            Text {
                Layout.fillWidth: true
                text: "ChromaLite"
                color: Branding.styleString(Branding.SidebarText)
                font.family: "Adwaita Sans"
                font.pixelSize: 16
                font.bold: true
                elide: Text.ElideRight
            }
        }

        Repeater {
            model: ViewManager
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: 12
                color: index === ViewManager.currentStepIndex
                    ? Branding.styleString(Branding.SidebarBackgroundCurrent)
                    : "transparent"

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: display
                    color: index === ViewManager.currentStepIndex
                        ? Branding.styleString(Branding.SidebarTextCurrent)
                        : Branding.styleString(Branding.SidebarText)
                    font.family: "Adwaita Sans"
                    font.pixelSize: index === ViewManager.currentStepIndex ? 12 : 11
                    font.bold: index === ViewManager.currentStepIndex
                }
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.fillWidth: true
            text: "Offline-Installation"
            color: Branding.styleString(Branding.SidebarText)
            opacity: 0.55
            font.family: "Adwaita Sans"
            font.pixelSize: 10
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
