// Query molfile and SMARTS parsers, selected by the first input byte, then savers.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    if (size < 1)
        return 0;
    indigo_fuzz_init();
    const char* buf = (const char*)data + 1;
    int len = (int)size - 1;
    int q = (data[0] & 1) ? indigoLoadSmartsFromBuffer(buf, len) : indigoLoadQueryMoleculeFromBuffer(buf, len);
    if (q >= 0)
    {
        indigoSmarts(q);
        indigoMolfile(q);
        indigoCanonicalSmiles(q);
        indigoFree(q);
    }
    return 0;
}
