#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// The permission for the camera or the microphone, for a page that takes a photo or records.
// Asks past Qt (phone-camera's `ask`): beside an accessibility service (KDE Connect) Qt shows no
// question on Android and answers "denied".
//
//   DevicePermission { device: DevicePermission.Microphone; onGranted: record(); onRefused: tell(…) }
class DevicePermission : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(Device device MEMBER m_device NOTIFY deviceChanged)

public:
    enum Device { Camera, Microphone };
    Q_ENUM(Device)

    explicit DevicePermission(QObject *parent = nullptr);

    // One answer for each question: `granted`, at once if it was before, or `refused`.
    Q_INVOKABLE void ask();

signals:
    void granted();
    void refused();
    void deviceChanged();

private:
    void answer(bool isGranted);

    Device m_device = Camera;
    // The question is on the screen: a second tap asks nothing new.
    bool m_asking = false;
};
