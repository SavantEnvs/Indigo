// Molecule loaders (auto-detect: molfile V2000/V3000, SMILES, CML, SDF, CDX, KET...) then every saver.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    indigo_fuzz_init();
    int m = indigoLoadMoleculeFromBuffer((const char*)data, (int)size);
    if (m >= 0)
    {
        indigoMolfile(m);
        indigoSmiles(m);
        indigoCanonicalSmiles(m);
        indigoJson(m);
        indigoCml(m);
        indigoFree(m);
    }
    return 0;
}
