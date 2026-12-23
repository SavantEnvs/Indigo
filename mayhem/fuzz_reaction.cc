// Reaction loaders (rxnfile V2000/V3000, reaction SMILES, CDXML...) as plain and query reactions, then export and automap.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    if (size < 1)
        return 0;
    indigo_fuzz_init();
    const char* buf = (const char*)data + 1;
    int len = (int)size - 1;
    int r = (data[0] & 1) ? indigoLoadQueryReactionFromBuffer(buf, len) : indigoLoadReactionFromBuffer(buf, len);
    if (r >= 0)
    {
        indigoRxnfile(r);
        indigoSmiles(r);
        indigoJson(r);
        indigoCml(r);
        if (!(data[0] & 1))
            indigoAutomap(r, "discard");
        indigoFree(r);
    }
    return 0;
}
