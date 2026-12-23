// Shared setup for the Indigo C API harnesses. One session per process, created once;
// per-input state is only handles, which every harness frees before returning.
#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <string>
#include "indigo.h"
#include "indigo-renderer.h"
#include "indigo-inchi.h"

static inline void indigo_fuzz_init(bool renderer = false)
{
    static bool done = false;
    if (done)
        return;
    done = true;
    qword sid = indigoAllocSessionId();
    indigoSetSessionId(sid);
    indigoInchiInit(sid);
    if (renderer)
        indigoRendererInit(sid);
}

// Free a handle if it is valid (a negative handle is an Indigo error, already recorded).
static inline void fz_free(int h)
{
    if (h >= 0)
        indigoFree(h);
}
