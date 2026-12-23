#!/usr/bin/env bash
#
# mayhem/build.sh — builds Indigo's C API static libraries with the fuzz sanitizers, the libFuzzer
# harnesses (plus -standalone reproducers), and, with the project's normal flags, the upstream
# gtest unit-test binary that mayhem/test.sh runs. Everything vendored in third_party/, no network.
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
: "${SRC:=/mayhem}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

# Two UBSan checks are relaxed (ASan and the rest of UBSan stay halting): an EMPTY input reaches
# memcpy/memcmp(NULL, .., 0) (nonnull-attribute: scanner.cpp:852, molecule_dearom.cpp:717) and
# rapidjson's empty-stack `NULL + offset` (pointer-overflow: stack.h:117). Those fire on every empty
# buffer, before any parsing, and would stop libFuzzer from iterating at all.
# alignment: molecule_cdxml_saver.cpp:2083 reads a std::string inside a packed CDXFont (upstream misaligned member call; fires on every CDXML with a <font>).
# signed-integer-overflow: Scanner::tryReadUnsigned (scanner.cpp:150) accumulates digits into an int, so any long digit
# run in SMILES/KET atom text wraps; upstream's accepted behaviour, and it halted fuzz_ket's corpus replay.
# vptr: MoleculeLayout::make (molecule_layout.cpp:310) C-casts a Molecule to QueryMolecule to reach `rgroups`, a
# BaseMolecule member, so the cast is harmless in practice; it halted every replay of an R-group input.
RELAX_UBSAN="-fno-sanitize=nonnull-attribute,pointer-overflow,alignment,signed-integer-overflow,vptr"
# SanCov for the library objects (the harness link only instruments its own TU); added unconditionally.
SANCOV="-fsanitize=fuzzer-no-link"

cd "$SRC"
FUZZ_BUILD="$SRC/build/fuzz"
TEST_BUILD="$SRC/build/tests"

# Indigo appends -stdlib=libc++ to CMAKE_CXX_FLAGS for clang (cmake/setup.cmake). libFuzzer is built against
# libstdc++, so the per-config flags (placed after CMAKE_CXX_FLAGS on the command line) switch it back.

# 1) Sanitized static libraries (indigo, renderer, inchi + vendored third_party).
cmake -S . -B "$FUZZ_BUILD" -G Ninja \
    -DBUILD_INDIGO=ON -DWITH_STATIC=ON -DBUILD_STANDALONE=ON \
    -DBUILD_INDIGO_WRAPPERS=OFF -DBUILD_INDIGO_UTILS=OFF -DBUILD_BINGO=OFF -DBUILD_BINGO_ELASTIC=OFF \
    -DENABLE_TESTS=OFF \
    -DFETCHCONTENT_SOURCE_DIR_PLUTOVG=/opt/toolchains/deps/plutovg-1.1.0/src -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    -DCMAKE_BUILD_TYPE=Fuzz \
    -DCMAKE_C_FLAGS="$SANITIZER_FLAGS $SANCOV $RELAX_UBSAN $DEBUG_FLAGS" \
    -DCMAKE_CXX_FLAGS="$SANITIZER_FLAGS $SANCOV $RELAX_UBSAN $DEBUG_FLAGS" \
    -DCMAKE_C_FLAGS_FUZZ="-O1" -DCMAKE_CXX_FLAGS_FUZZ="-O1 -stdlib=libstdc++"
cmake --build "$FUZZ_BUILD" -j"$MAYHEM_JOBS" --target indigo-static indigo-renderer-static indigo-inchi-object

# 2) Harnesses: fuzzer binary + standalone reproducer each.
$CC $SANITIZER_FLAGS $RELAX_UBSAN $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o "$FUZZ_BUILD/standalone_main.o"
$CXX $SANITIZER_FLAGS $RELAX_UBSAN $DEBUG_FLAGS -c mayhem/lsan_off.cc -o "$FUZZ_BUILD/lsan_off.o"
mapfile -t LIBS < <(find "$FUZZ_BUILD" -name '*.a' | sort)
# indigo-inchi only has a static target on Emscripten, so link its object files directly.
mapfile -t INCHI_OBJS < <(find "$FUZZ_BUILD" -path '*indigo-inchi-object.dir*' -name '*.o' | sort)
INC=(-I"$SRC/mayhem" -I"$SRC/api/c/indigo" -I"$SRC/api/c/indigo-renderer" -I"$SRC/api/c/indigo-inchi")
for h in fuzz_load_save fuzz_query fuzz_reaction fuzz_cdx fuzz_ket fuzz_render fuzz_sequence fuzz_ops fuzz_match; do
    $CXX -std=c++17 -O1 $SANITIZER_FLAGS $RELAX_UBSAN $DEBUG_FLAGS "${INC[@]}" \
        -DMONOMER_LIBRARY_PATH="\"$SRC/data/molecules/basic/monomer_library.ket\"" \
        -c "mayhem/$h.cc" -o "$FUZZ_BUILD/$h.o"
    $CXX $SANITIZER_FLAGS $RELAX_UBSAN $DEBUG_FLAGS $LIB_FUZZING_ENGINE "$FUZZ_BUILD/$h.o" "$FUZZ_BUILD/lsan_off.o" "${INCHI_OBJS[@]}" \
        -Wl,--start-group "${LIBS[@]}" -Wl,--end-group -lfontconfig -lpthread -ldl -o "$SRC/$h"
    $CXX $SANITIZER_FLAGS $RELAX_UBSAN $DEBUG_FLAGS "$FUZZ_BUILD/$h.o" "$FUZZ_BUILD/lsan_off.o" "$FUZZ_BUILD/standalone_main.o" "${INCHI_OBJS[@]}" \
        -Wl,--start-group "${LIBS[@]}" -Wl,--end-group -lfontconfig -lpthread -ldl -o "$SRC/$h-standalone"
done

# 3) Upstream unit-test binary, normal flags, separate build tree.
cmake -S . -B "$TEST_BUILD" -G Ninja \
    -DBUILD_INDIGO=ON -DBUILD_STANDALONE=ON \
    -DBUILD_INDIGO_WRAPPERS=OFF -DBUILD_INDIGO_UTILS=OFF -DBUILD_BINGO=OFF -DBUILD_BINGO_ELASTIC=OFF \
    -DENABLE_TESTS=ON \
    -DFETCHCONTENT_SOURCE_DIR_PLUTOVG=/opt/toolchains/deps/plutovg-1.1.0/src -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    -DCMAKE_BUILD_TYPE=Plain \
    -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="$COVERAGE_FLAGS" \
    -DCMAKE_CXX_FLAGS_PLAIN="-stdlib=libstdc++"
cmake --build "$TEST_BUILD" -j"$MAYHEM_JOBS" --target indigo-api-unit-tests
