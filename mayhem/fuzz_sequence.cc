// Macromolecule text loaders (sequence, FASTA, IDT, HELM, BILN, AxoLabs) with the monomer library
// shipped in data/molecules/basic/monomer_library.ket, embedded at build time (no file reads at run time).
#include "common.h"

#ifndef MONOMER_LIBRARY_PATH
#error "build.sh must define MONOMER_LIBRARY_PATH"
#endif
asm(".section .rodata\n.global monlib_start\nmonlib_start:\n.incbin \"" MONOMER_LIBRARY_PATH "\"\n.global monlib_end\nmonlib_end:\n.byte 0\n.previous\n");
extern "C" const char monlib_start[];
extern "C" const char monlib_end[];

static int g_lib = -1;

extern "C" int LLVMFuzzerInitialize(int*, char***)
{
    indigo_fuzz_init();
    g_lib = indigoLoadMonomerLibraryFromBuffer(monlib_start, (int)(monlib_end - monlib_start));
    return 0;
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    if (size < 1 || g_lib < 0)
        return 0;
    std::string s((const char*)data + 1, size - 1);
    int m;
    switch (data[0] % 8)
    {
    case 0: m = indigoLoadSequenceFromString(s.c_str(), "DNA", g_lib); break;
    case 1: m = indigoLoadSequenceFromString(s.c_str(), "RNA", g_lib); break;
    case 2: m = indigoLoadSequenceFromString(s.c_str(), "PEPTIDE", g_lib); break;
    case 3: m = indigoLoadFastaFromString(s.c_str(), "PEPTIDE", g_lib); break;
    case 4: m = indigoLoadIdtFromString(s.c_str(), g_lib); break;
    case 5: m = indigoLoadHelmFromString(s.c_str(), g_lib); break;
    case 6: m = indigoLoadBilnFromString(s.c_str(), g_lib); break;
    default: m = indigoLoadAxoLabsFromString(s.c_str(), g_lib); break;
    }
    if (m >= 0)
    {
        indigoJson(m);
        indigoFree(m);
    }
    return 0;
}
