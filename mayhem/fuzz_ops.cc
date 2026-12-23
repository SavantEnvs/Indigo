// Operations on a loaded molecule: hydrogens, layout, aromaticity, canonical SMILES, InChI.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    indigo_fuzz_init();
    int m = indigoLoadMoleculeFromBuffer((const char*)data, (int)size);
    if (m < 0)
        return 0;
    indigoUnfoldHydrogens(m);
    indigoFoldHydrogens(m);
    indigoAromatize(m);
    indigoDearomatize(m);
    indigoLayout(m);
    indigoCanonicalSmiles(m);
    indigoInchiGetInchi(m);
    indigoFree(m);
    return 0;
}
