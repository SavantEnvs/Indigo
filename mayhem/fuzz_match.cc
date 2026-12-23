// Substructure / exact matching and fingerprints: the first byte splits the input into target and query.
#include "common.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    if (size < 2)
        return 0;
    indigo_fuzz_init();
    size_t split = 1 + (size_t)data[0] % (size - 1);
    const char* a = (const char*)data + 1;
    int alen = (int)(split - 1);
    const char* b = (const char*)data + split;
    int blen = (int)(size - split);
    int t = indigoLoadMoleculeFromBuffer(a, alen);
    int q = indigoLoadQueryMoleculeFromBuffer(b, blen);
    if (t >= 0 && q >= 0)
    {
        int matcher = indigoSubstructureMatcher(t, "");
        int match = indigoMatch(matcher, q);
        fz_free(match);
        fz_free(matcher);
        int ex = indigoLoadMoleculeFromBuffer(b, blen);
        if (ex >= 0)
        {
            indigoExactMatch(t, ex, "");
            int f1 = indigoFingerprint(t, "sim");
            int f2 = indigoFingerprint(ex, "sim");
            if (f1 >= 0 && f2 >= 0)
                indigoSimilarity(f1, f2, "tanimoto");
            fz_free(f1);
            fz_free(f2);
            indigoFree(ex);
        }
    }
    fz_free(t);
    fz_free(q);
    return 0;
}
