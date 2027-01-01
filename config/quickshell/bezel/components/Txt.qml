// Text with the theme font and color.
import QtQuick
import qs.bezel.config

Text {
    textFormat: Text.PlainText     // titles of windows and copied text can look like HTML
    color: Theme.c.fg
    font.family: Theme.font.family
    font.pixelSize: Theme.font.normal
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
