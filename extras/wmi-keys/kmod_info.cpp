#include <mach/kmod.h>

extern "C" {
extern kern_return_t _start(kmod_info_t *ki, void *data);
extern kern_return_t _stop(kmod_info_t *ki, void *data);

kern_return_t WMIKeysEntry(kmod_info_t *ki, void *data) { return KERN_SUCCESS; }
void WMIKeysExit(void) {}

kmod_start_func_t *_realmain = (kmod_start_func_t *)&WMIKeysEntry;
kmod_stop_func_t  *_antimain = (kmod_stop_func_t *)&WMIKeysExit;

KMOD_EXPLICIT_DECL(local.zyx.WMIKeys, "1.0.0", _start, _stop)
}
