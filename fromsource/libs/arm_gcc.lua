-- Build a Linux- or macOS-hosted compiler and its target libraries. The MinGW
-- recipe also calls this to get libgcc and limits.h for its exact GCC version.
import("xim.libxpkg.system")

-- Run as `bash <this> <source dir> <prefix> <build dir> <sysroot (Linux; - on macOS)> <binutils prefix>`.
local build_sh = [==[
set -euo pipefail
src="$1"; prefix="$2"; w="$3"; S="$4"; binutils="$5"
target=arm-none-eabi
j="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN)"
darwin=false; [[ "$(uname -s)" == Darwin ]] && darwin=true
version="$(cat "$src/gcc/BASE-VER")"

# gnu17/gnu++17: GCC 14 and its gmp predate C23, which GCC 15+ defaults to.
export CFLAGS="-O2" CXXFLAGS="-O2"
if $darwin; then
    # Xcode's clang and SDK (libc++ is the system's). ZERO_AR_DATE: ar and ld64
    # record no times, which the ar wrappers below do on Linux.
    export CC="clang -std=gnu17" CXX="clang++ -std=gnu++17" LDFLAGS=""
    export MACOSX_DEPLOYMENT_TARGET=11.0 ZERO_AR_DATE=1
    static_std=""
    # The bundled zlib's zutil.h defines fdopen, which the macOS SDK declares.
    zlib="--with-system-zlib"
else
    # The host compiler: xim:gcc against the SubOS sysroot (glibc + linux-headers).
    L="$(ls "$S"/lib/ld-linux-*.so.* | head -1)"
    export CC="gcc --sysroot=$S -std=gnu17" CXX="g++ --sysroot=$S -std=gnu++17"
    export LDFLAGS="-Wl,--dynamic-linker=$L -Wl,-rpath,$S/lib"
    static_std="--with-static-standard-libraries"
    zlib=""
fi

# Target libraries: each function in its own section (what --gc-sections in a
# firmware link needs to drop what is unused). libgcc adds -g of its own; the
# paths its debug info records are mapped to a fixed one, so the payload names
# no build directory and is the same wherever it was built.
export CFLAGS_FOR_TARGET="-O2 -ffunction-sections -fdata-sections -ffile-prefix-map=$(dirname "$src")=/xlings-build"
export CXXFLAGS_FOR_TARGET="$CFLAGS_FOR_TARGET"

rm -rf "$w"; mkdir -p "$w" && cd "$w"
fail() { echo "[arm-none-eabi-gcc] $1 failed; first errors and tail of $w/$1.log:" >&2
    grep -n -m12 -E "\*\*\*|[Ee]rror[: ]" "$w/$1.log" >&2 || true; echo ... >&2; tail -40 "$w/$1.log" >&2; exit 1; }

# Host archives without timestamps or uids. cc1 embeds a checksum of the objects
# and static libraries it is linked from (libbackend.a, libiberty.a, ...), so an
# archive that records when it was made is a different cc1 on every build.
# xim:binutils' ar is not deterministic by default; these put D on every write.
# (Xcode's ar has no D: ZERO_AR_DATE above does it there.)
if ! $darwin; then
    real_ar="$(command -v ar)"; real_ranlib="$(command -v ranlib)"
    mkdir -p "$w/hostbin"
    cat > "$w/hostbin/ar" <<EOF
#!/bin/sh
case "\$1" in
    --*|*[!A-Za-z-]*) ;;
    *[rqs]*) op="\$1"; shift; exec "$real_ar" "\${op}D" "\$@" ;;   # rc, cru, -cr (libcody)
esac
exec "$real_ar" "\$@"
EOF
    printf '#!/bin/sh\nexec "%s" -D "$@"\n' "$real_ranlib" > "$w/hostbin/ranlib"
    chmod +x "$w/hostbin/ar" "$w/hostbin/ranlib"
    export PATH="$w/hostbin:$PATH"
fi

# binutils first, in this prefix: GCC is configured to find as/ld there.
mkdir -p "$prefix"
cp -a "$binutils"/. "$prefix"/
export PATH="$prefix/bin:$PATH"

# gmp, mpfr, mpc in the tree (linked static), checked against the sha512 GCC
# itself ships (contrib/prerequisites.sha512). No isl: no Graphite.
(cd "$src" && sed -E -i.orig 's#(ftp|http)://gcc\.gnu\.org#https://gcc.gnu.org#' contrib/download_prerequisites \
    && ./contrib/download_prerequisites --no-graphite) >prereq.log 2>&1 || fail prereq

mkdir -p b-gcc && cd b-gcc
"$src/configure" --target=$target --prefix="$prefix" --with-sysroot="$prefix/$target" \
    --with-pkgversion=xlings-fromsource --disable-nls --disable-werror --without-zstd $zlib \
    --with-native-system-header-dir=/include --with-multilib-list=rmprofile \
    --with-gxx-include-dir="$prefix/$target/include/c++/$version" \
    --enable-languages=c,c++ --without-headers --with-newlib \
    --disable-shared --disable-threads --disable-tls --disable-libssp \
    --disable-libgomp --disable-libquadmath --disable-libffi --disable-libstdcxx \
    --disable-decimal-float --enable-checking=release --without-isl \
    $static_std --with-gnu-as --with-gnu-ld \
    MAKEINFO=true >"$w/configure.log" 2>&1 || fail configure
make -j"$j" MAKEINFO=true all-gcc all-target-libgcc >"$w/make.log" 2>&1 || fail make
make MAKEINFO=true install-strip-gcc install-target-libgcc >"$w/install.log" 2>&1 || fail install

# limits.h as a build with a C library's headers makes it: limitx.h + glimits.h +
# limity.h. Its first pass includes syslimits.h, whose include_next comes back to
# this limits.h (syslimits.h was found by "...", not on the search path); the
# second pass's include_next, in limity.h, is the one that reaches the C
# library's. That one is guarded: with no C library there is none to reach.
# libgcc was built before this, with the tree's own headers: its bytes do not change.
inc="$prefix/lib/gcc/$target/$version/include"
[[ -f "$inc/limits.h" && -f "$inc/syslimits.h" ]] || { echo "[arm-none-eabi-gcc] no limits.h in $inc" >&2; exit 1; }
{ cat "$src/gcc/limitx.h" "$src/gcc/glimits.h"
  awk '/^#include_next <limits\.h>/ { n++; print "#if __has_include_next(<limits.h>)"; print; print "#endif"; next }
       { print } END { if (n != 1) exit 1 }' "$src/gcc/limity.h"
} > "$inc/limits.h" || { echo "[arm-none-eabi-gcc] limity.h is not the one this recipe guards" >&2; exit 1; }

# Not built (MAKEINFO=true) or naming the build prefix.
rm -rf "$prefix/share/info" "$prefix/share/man"
find "$prefix" -name '*.la' -delete
# install-tools re-run fixincludes against a system header dir there is none of,
# and plugin/ is for building GCC plugins; both record the build paths.
rm -rf "$prefix/libexec/gcc/$target"/*/install-tools "$prefix/lib/gcc/$target"/*/install-tools \
       "$prefix/lib/gcc/$target"/*/plugin
]==]

local function build(srcdir, prefix, workdir, sysroot, binutils_prefix)
    local script = workdir .. ".sh"
    io.writefile(script, build_sh)
    system.exec(string.format("bash %s %s %s %s %s %s",
        script, srcdir, prefix, workdir, sysroot, binutils_prefix))
    os.tryrm(script)
end

return { build = build }
