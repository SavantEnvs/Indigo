// Renderer: load a structure (S-group labels, data fields...) and render it to SVG or PNG in memory.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    if (size < 1)
        return 0;
    indigo_fuzz_init(true);
    indigoSetOption("render-output-format", (data[0] & 1) ? "png" : "svg");
    int m = (data[0] & 2) ? indigoLoadReactionFromBuffer((const char*)data + 1, (int)size - 1)
                          : indigoLoadMoleculeFromBuffer((const char*)data + 1, (int)size - 1);
    if (m >= 0)
    {
        int out = indigoWriteBuffer();
        if (out >= 0)
        {
            indigoRender(m, out);
            indigoFree(out);
        }
        indigoFree(m);
    }
    return 0;
}
