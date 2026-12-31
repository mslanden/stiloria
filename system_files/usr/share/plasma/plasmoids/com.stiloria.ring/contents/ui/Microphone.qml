/*
    Whether Achilles is listening. Achilles records with pw-record, so this
    looks for a recording by that name among the ones the sound server lists.
    In its own file because the module is Plasma's private one: if an update
    drops or changes it, main.qml's Loader fails and the ring stays quiet.
*/
import QtQuick
import org.kde.plasma.private.volume as Volume

Item {
    readonly property bool recording: recorders.count > 0

    Instantiator {
        id: streams
        model: Volume.SourceOutputModel {}
        delegate: QtObject {
            required property var model
            readonly property bool achilles: model.Properties?.["application.name"] === "pw-record"
            onAchillesChanged: recorders.recount()
        }
        onObjectAdded: recorders.recount()
        onObjectRemoved: recorders.recount()
    }

    QtObject {
        id: recorders
        property int count: 0
        function recount() {
            let found = 0;
            for (let i = 0; i < streams.count; i++) {
                if (streams.objectAt(i)?.achilles) {
                    found++;
                }
            }
            count = found;
        }
    }
}
