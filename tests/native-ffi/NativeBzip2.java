/* SPDX-License-Identifier: MIT */
import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;

class NativeBzip2 {
    public static void main(String[] args) throws Throwable {
        var lookup = SymbolLookup.libraryLookup(args[0], Arena.global());
        var version = Linker.nativeLinker().downcallHandle(
            lookup.find("BZ2_bzlibVersion").orElseThrow(), FunctionDescriptor.of(ValueLayout.ADDRESS));
        var text = ((MemorySegment) version.invokeExact()).reinterpret(64).getUtf8String(0);
        if (!text.startsWith("1.0.8,")) throw new AssertionError(text);
    }
}
