// ChemDraw CDX / CDXML loaders (format auto-detect on the 'VjCD0100' magic or XML) and CDX/CDXML export.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    indigo_fuzz_init();
    int m = indigoLoadStructureFromBuffer(data, (int)size, "");
    if (m >= 0)
    {
        indigoCdxml(m);
        int out = indigoWriteBuffer();
        if (out >= 0)
        {
            indigoSaveCdx(m, out);
            indigoFree(out);
        }
        indigoMolfile(m);
        indigoFree(m);
    }
    // multi-molecule CDX files go through the iterator
    int src = indigoLoadStructureFromBuffer(data, (int)size, "");
    fz_free(src);
    return 0;
}
