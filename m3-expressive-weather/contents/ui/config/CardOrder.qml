import QtQuick
import QtQuick.Controls as QQC2

// Detail cards: drag the handle to reorder, tick to show.
ListView {
    id: list
    property string cards      // shown cards, in order
    property string order      // every card, in order, so hidden ones keep their place
    property var names: ({})
    signal edited(string cards, string order)
    readonly property int rowHeight: 34

    implicitWidth: 260
    implicitHeight: count * rowHeight
    interactive: false
    model: ListModel { id: items }
    moveDisplaced: Transition { NumberAnimation { properties: "y"; duration: 150 } }

    function load() {
        const on = cards.split(",").filter(k => names[k])
        const all = order.split(",").filter(k => names[k])
        for (const k of on.concat(Object.keys(names)))
            if (all.indexOf(k) < 0) all.push(k)
        // shown cards follow their saved order, within the places shown cards hold
        let n = 0
        items.clear()
        for (const k of all) {
            const shown = on.indexOf(k) >= 0
            items.append({ key: shown ? on[n++] : k, shown: shown })
        }
    }
    function save() {
        const all = [], on = []
        for (let i = 0; i < items.count; i++) {
            const it = items.get(i)
            all.push(it.key)
            if (it.shown) on.push(it.key)
        }
        edited(on.join(","), all.join(","))
    }
    Component.onCompleted: load()
    // reload only for changes made elsewhere, such as "Defaults"
    onCardsChanged: {
        const on = []
        for (let i = 0; i < items.count; i++) if (items.get(i).shown) on.push(items.get(i).key)
        if (items.count && on.join(",") !== cards) Qt.callLater(load)
    }

    delegate: Item {
        id: row
        required property int index
        required property string key
        required property bool shown
        width: list.width
        height: list.rowHeight
        z: grip.pressed ? 1 : 0

        Rectangle { anchors.fill: parent; radius: 6; color: palette.highlight; opacity: grip.pressed ? 0.3 : 0 }
        Text {
            id: handle
            width: 30; height: parent.height
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: "≡"; font.pixelSize: 20; color: palette.windowText
            MouseArea {
                id: grip
                anchors.fill: parent
                preventStealing: true    // the settings page must not scroll instead
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPositionChanged: mouse => {
                    const y = mapToItem(list.contentItem, mouse.x, mouse.y).y
                    const to = Math.max(0, Math.min(items.count - 1, Math.floor(y / list.rowHeight)))
                    if (to !== row.index) items.move(row.index, to, 1)
                }
                onReleased: list.save()
            }
        }
        QQC2.CheckBox {
            anchors.left: handle.right; anchors.verticalCenter: parent.verticalCenter
            text: list.names[row.key]
            checked: row.shown
            onToggled: { items.setProperty(row.index, "shown", checked); list.save() }
        }
    }
}
