import QtQuick
import "../../Config"
import "../../Services"
import "../../Widgets"
import "Format.js" as Format

// Weather tab: current conditions, astronomy grid and the 3-day forecast.
Column {
    id: root

    spacing: 10

    // Current conditions
    Card {
        width: parent.width
        height: 90

        Row {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 14

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.icon
                color: Theme.accent
                font.family: Theme.iconFamily; renderType: Text.QtRendering
                font.pixelSize: 42
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Row {
                    spacing: 8

                    Text {
                        id: currentTemp
                        text: Weather.ok ? Weather.tempC + "°C" : "Unavailable"
                        color: Theme.fg
                        font.family: Theme.fontFamily; renderType: Text.QtRendering
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.baseline: currentTemp.baseline
                        text: Weather.description
                        color: Theme.fgDim
                        font.family: Theme.fontFamily; renderType: Text.QtRendering
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Text {
                    text: Weather.ok ? `${Weather.displayLocation}  ·  feels ${Weather.feelsC}°` : "Checking weather..."
                    color: Theme.fgFaint
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 1
                }

                Text {
                    visible: Weather.ok
                    text: Weather.ok ? `H: ${Weather.maxC}°  L: ${Weather.minC}°  ·  󰖗 ${Weather.chanceOfRain}% rain` : ""
                    color: Theme.fgDim
                    font.family: Theme.fontFamily; renderType: Text.QtRendering
                    font.pixelSize: Theme.fontSizeSmall - 2
                }
            }
        }
    }

    // Astronomy & conditions grid
    Row {
        id: conditions

        width: parent.width
        spacing: 6

        Repeater {
            model: [
                { icon: "󰖜", label: "Sunrise", val: Weather.sunrise || "--:--" },
                { icon: "󰖛", label: "Sunset", val: Weather.sunset || "--:--" },
                { icon: "󰖎", label: "Humidity", val: `${Weather.humidity}%` },
                { icon: "󰖝", label: "Wind", val: `${Weather.windKmph} km/h` }
            ]

            delegate: Card {
                required property var modelData

                width: (conditions.width - conditions.spacing * 3) / 4
                height: 52
                radius: Theme.chipRadius

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 4

                        Text {
                            text: modelData.icon
                            color: Theme.accent
                            font.family: Theme.iconFamily; renderType: Text.QtRendering
                            font.pixelSize: 11
                        }
                        Text {
                            text: modelData.label
                            color: Theme.fgFaint
                            font.family: Theme.fontFamily; renderType: Text.QtRendering
                            font.pixelSize: 9
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.val
                        color: Theme.fg
                        font.family: Theme.fontFamily; renderType: Text.QtRendering
                        font.pixelSize: Theme.fontSizeSmall - 1
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // 3-day forecast strip
    Column {
        width: parent.width
        spacing: 4
        visible: Weather.forecast && Weather.forecast.length > 0

        SectionLabel {
            text: "3-day forecast"
        }

        Row {
            id: forecast

            width: parent.width
            spacing: 6

            Repeater {
                model: Weather.forecast

                delegate: Card {
                    required property var modelData

                    width: (forecast.width - forecast.spacing * 2) / 3
                    height: 64
                    radius: Theme.chipRadius

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Format.dayNameFromDate(modelData.date)
                            color: Theme.fgDim
                            font.family: Theme.fontFamily; renderType: Text.QtRendering
                            font.pixelSize: Theme.fontSizeSmall - 1
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Weather.iconForCode(modelData.code)
                            color: Theme.accent
                            font.family: Theme.iconFamily; renderType: Text.QtRendering
                            font.pixelSize: 16
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: `${modelData.maxC}° / ${modelData.minC}°`
                            color: Theme.fg
                            font.family: Theme.fontFamily; renderType: Text.QtRendering
                            font.pixelSize: Theme.fontSizeSmall - 2
                        }
                    }
                }
            }
        }
    }
}
