#include <IOKit/IOService.h>
#include <IOKit/IOLib.h>
#include <IOKit/acpi/IOACPIPlatformDevice.h>
#include <IOKit/acpi/IOACPITypes.h>

class WMIKeys : public IOService {
    typedef IOService super;
    OSDeclareDefaultStructors(WMIKeys)

    IOACPIPlatformDevice *acpiDev {nullptr};

    UInt8 readEVFN() {
        if (!acpiDev) return 0xFF;
        OSObject *res = nullptr;
        UInt8 v = 0xFF;
        if (acpiDev->evaluateObject("REVF", &res) == kIOReturnSuccess && res) {
            OSNumber *n = OSDynamicCast(OSNumber, res);
            if (n) v = (UInt8)n->unsigned32BitValue();
            res->release();
        }
        return v;
    }

public:
    bool start(IOService *provider) override {
        if (!super::start(provider)) return false;
        IOACPIPlatformDevice *dev = OSDynamicCast(IOACPIPlatformDevice, provider);
        if (!dev) { super::stop(provider); return false; }
        OSObject *uid = nullptr;
        if (dev->evaluateObject("_UID", &uid) == kIOReturnSuccess) {
            OSString *s = OSDynamicCast(OSString, uid);
            if (s && s->isEqualTo("MIFS")) {
                acpiDev = dev;
                dev->setProperty("WMIKeysAttached", kOSBooleanTrue);
                registerService();
                OSSafeReleaseNULL(uid);
                return true;
            }
            OSSafeReleaseNULL(uid);
        }
        super::stop(provider);
        return false;
    }

    IOReturn message(UInt32 type, IOService *provider, void *argument) override {
        if (type == kIOACPIMessageDeviceNotification) {
            UInt8 ev = readEVFN();
            if (provider && ev != 0xFF) {
                provider->setProperty("WMIKeysLastEVFN", ev, 8);
                UInt32 n = 0;
                OSNumber *old = OSDynamicCast(OSNumber, provider->getProperty("WMIKeysCount"));
                if (old) n = old->unsigned32BitValue();
                provider->setProperty("WMIKeysCount", n + 1, 32);
            }
        }
        return kIOReturnSuccess;
    }
};

OSDefineMetaClassAndStructors(WMIKeys, IOService)
