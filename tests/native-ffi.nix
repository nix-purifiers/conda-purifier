# SPDX-License-Identifier: MIT
{ pkgs, projection }:
pkgs.runCommandCC "conda-native-ffi-consumers"
  {
    nativeBuildInputs = [
      (pkgs.python3.withPackages (ps: [ ps.cffi ]))
      pkgs.jdk21
    ];
  }
  ''
    export HOME="$TMPDIR"
    export PYTHONPATH=${projection}
    filename=$(python -c 'import purifier_native; print(purifier_native.LIBRARIES["bzip2"])')
    include=$(python -c 'import json,sys; print(json.load(open(sys.argv[1]))["includeDirectories"][0])' ${projection.catalog})
    cat > consumer.c <<'C'
    #include <assert.h>
    #include <string.h>
    #include <bzlib.h>

    int main(void)
    {
        char input[] = "locked native Conda package";
        char compressed[200], output[100];
        unsigned compressed_size = sizeof(compressed), output_size = sizeof(output);
        assert(BZ2_bzBuffToBuffCompress(compressed, &compressed_size, input, sizeof(input), 9, 0, 30) == BZ_OK);
        assert(BZ2_bzBuffToBuffDecompress(output, &output_size, compressed, compressed_size, 0, 0) == BZ_OK);
        assert(output_size == sizeof(input) && memcmp(input, output, output_size) == 0);
    }
    C
    "$CC" -I"$include" consumer.c "$filename" -Wl,-rpath,"$(dirname "$filename")" -o consumer
    ./consumer
    python ${./native-ffi/consume.py} ${projection.catalog}
    cp ${./native-ffi/NativeBzip2.java} NativeBzip2.java
    java --enable-preview --source 21 --enable-native-access=ALL-UNNAMED NativeBzip2.java "$filename"
    touch "$out"
  ''
