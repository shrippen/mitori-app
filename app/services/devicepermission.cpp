#include "devicepermission.h"

#include "permission.h"

DevicePermission::DevicePermission(QObject *parent)
    : QObject(parent)
{
}

void DevicePermission::ask()
{
    if (m_asking) {
        return;
    }
    m_asking = true;

    const auto done = [this](bool isGranted) { answer(isGranted); };
    if (m_device == Camera) {
        PhoneCamera::ask(this, QCameraPermission{}, done);
    } else {
        PhoneCamera::ask(this, QMicrophonePermission{}, done);
    }
}

void DevicePermission::answer(bool isGranted)
{
    m_asking = false;

    if (isGranted) {
        emit granted();
    } else {
        emit refused();
    }
}
