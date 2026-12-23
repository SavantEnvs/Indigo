// KET JSON: document loader and molecule loader, then the KET writer and molfile.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    indigo_fuzz_init();
    int d = indigoLoadKetDocumentFromBuffer((const char*)data, (int)size);
    if (d >= 0)
    {
        indigoJson(d);
        indigoFree(d);
    }
    int m = indigoLoadMoleculeFromBuffer((const char*)data, (int)size);
    if (m >= 0)
    {
        indigoJson(m);
        indigoMolfile(m);
        indigoFree(m);
    }
    return 0;
}
