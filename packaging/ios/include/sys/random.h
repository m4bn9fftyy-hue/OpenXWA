/* The iOS SDK has no <sys/random.h>, but libSystem has getentropy (iOS 10
 * and later), which Aeron's random.c uses on Apple platforms. */
#ifndef OPENXWA_IOS_SYS_RANDOM_H
#define OPENXWA_IOS_SYS_RANDOM_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
int getentropy(void* buffer, size_t size);
#ifdef __cplusplus
}
#endif
#endif
