#include "windows.h"
#define FAILED(hr) ((hr) < 0)
LONG DwmIsCompositionEnabled(BOOL *composed);
