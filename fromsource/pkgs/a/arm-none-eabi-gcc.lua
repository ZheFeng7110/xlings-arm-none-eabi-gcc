-- arm-none-eabi-gcc: GCC (C, C++) for bare-metal Arm (Cortex-M/R), WITHOUT a C
-- library -- libgcc is its only target library, as Homebrew's arm-none-eabi-gcc.
-- The payload also carries fromsource:arm-none-eabi-binutils, copied into the
-- same prefix, so it is one self-contained, relocatable toolchain.
--
-- The C library is a package of its own (newlib-arm-none-eabi,
-- picolibc-arm-none-eabi), and so is libstdc++ (libstdcxx-<libc>-arm-none-eabi@<this
-- version>), because libstdc++ is built against a C library's headers. A C library
-- is selected with `--sysroot=<its package>/arm-none-eabi`.
--
-- What the configure decides, and why:
--
--   --with-multilib-list=rmprofile   the Cortex-M/R multilibs Arm's own toolchain
--       carries (thumb/v6-m/nofp ... thumb/v8.1-m.main+pacbti+mve/bp/hard). The C
--       library packages are built by THIS compiler from its `-print-multi-lib`, so
--       the multilib set is part of their ABI: another list is a new version here.
--
--   --with-sysroot=<prefix>/arm-none-eabi --with-native-system-header-dir=/include
--       laid out as newlib installs itself (include/, lib/<multilib>/) and under the
--       prefix, so GCC and ld treat it as RELOCATABLE.
--
--   --without-headers --with-newlib   no C library at build time; libgcc is built
--       with inhibit_libc. Consequence: no libgcov (`--coverage` does not link).
--
--   --with-gxx-include-dir=<prefix>/arm-none-eabi/include/c++/<version>   under the
--       sysroot, so GCC records it RELATIVE to the sysroot: `--sysroot=<a C/C++
--       library package>/arm-none-eabi` finds that package's C++ headers. (By
--       default they are looked for under the compiler's own prefix, whatever the
--       sysroot -- where no other package can put them.)
--
--   limits.h, regenerated after the install: built without a C library's headers,
--       GCC installs a limits.h that never includes the C library's (no PATH_MAX,
--       MB_LEN_MAX 1, with newlib selected). It is rebuilt as a build with headers
--       makes it, the include_next that reaches the C library's (limity.h's)
--       guarded by __has_include_next, so it also works with no C library at all.
--
--   --with-static-standard-libraries, --without-zstd, in-tree gmp/mpfr/mpc: the
--       host programs need glibc and nothing else (on macOS: the system's libraries).
--
-- Host programs are compiled as fromsource:arm-none-eabi-binutils' are: on Linux by
-- xim:gcc against the SubOS's xim:glibc, on macOS (Apple Silicon) by Xcode's clang.
-- The Windows toolchain is fromsource:arm-none-eabi-gcc-mingw-cross, cross-built on
-- Linux. Host tools expected on PATH (not in the index): m4 (in-tree gmp), perl,
-- tar, bzip2, xz, wget or curl (download_prerequisites).
package = {
    spec = "1",

    homepage = "https://gcc.gnu.org/",
    name = "arm-none-eabi-gcc",
    description = "GCC and binutils for bare-metal Arm (arm-none-eabi), without a C library",

    authors = "GNU",
    licenses = "GPL-3.0-or-later",
    repo = "https://gcc.gnu.org/git/gcc.git",
    docs = "https://gcc.gnu.org/onlinedocs/gcc/ARM-Options.html",

    type = "package",
    namespace = "fromsource",
    archs = {"x86_64", "aarch64"},
    status = "dev",
    categories = {"compiler", "gnu", "cross", "embedded", "arm", "cortex-m"},
    keywords = {"arm-none-eabi", "gcc", "binutils", "cortex-m", "stm32", "baremetal", "cross"},

    programs = {
        "arm-none-eabi-gcc", "arm-none-eabi-g++", "arm-none-eabi-c++", "arm-none-eabi-cpp",
        "arm-none-eabi-gcc-ar", "arm-none-eabi-gcc-nm", "arm-none-eabi-gcc-ranlib",
        "arm-none-eabi-gcov", "arm-none-eabi-gcov-dump", "arm-none-eabi-gcov-tool",
        "arm-none-eabi-lto-dump",
        "arm-none-eabi-addr2line", "arm-none-eabi-ar", "arm-none-eabi-as",
        "arm-none-eabi-c++filt", "arm-none-eabi-elfedit", "arm-none-eabi-gprof",
        "arm-none-eabi-ld", "arm-none-eabi-ld.bfd", "arm-none-eabi-nm",
        "arm-none-eabi-objcopy", "arm-none-eabi-objdump", "arm-none-eabi-ranlib",
        "arm-none-eabi-readelf", "arm-none-eabi-size", "arm-none-eabi-strings",
        "arm-none-eabi-strip",
    },

    xvm_enable = true,

    xpm = {
        linux = {
            deps = {
                -- runtime: what makes the SubOS a sysroot for the host compiler
                runtime = { "xim:glibc@2.44.3", "xim:linux-headers@5.11.1" },
                build = {
                    "arm-none-eabi-binutils@2.43.1",
                    "xim:gcc@16.2.0", "xim:binutils@2.47", "xim:make@4.3",
                },
            },
            ["latest"] = { ref = "14.2.0" },
            ["14.2.0"] = {
                url = {
                    GLOBAL = "https://ftpmirror.gnu.org/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz",
                },
                sha256 = "a7b39bc69cbf9e25826c5a60ab26477001f7c08d85cec04bc0e29cabed6f3cc9",
            },
            ["15.3.0"] = {
                url = {
                    GLOBAL = "https://gcc.gnu.org/pub/gcc/releases/gcc-15.3.0/gcc-15.3.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-15.3.0/gcc-15.3.0.tar.xz",
                },
                sha256 = "fa59c1beef8995f27c4d71c1df227587189315d3e6faff1bb4306e61b0c530eb",
            },
            ["16.1.0"] = {
                url = {
                    GLOBAL = "https://gcc.gnu.org/pub/gcc/releases/gcc-16.1.0/gcc-16.1.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-16.1.0/gcc-16.1.0.tar.xz",
                },
                sha256 = "50efb4d94c3397aff3b0d61a5abd748b4dd31d9d3f2ab7be05b171d36a510f79",
            },
        },
        -- Apple Silicon; Xcode's clang, make, m4 and perl in /usr/bin.
        macosx = {
            deps = {
                build = { "arm-none-eabi-binutils@2.43.1" },
            },
            ["latest"] = { ref = "14.2.0" },
            ["14.2.0"] = {
                url = {
                    GLOBAL = "https://ftpmirror.gnu.org/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz",
                },
                sha256 = "a7b39bc69cbf9e25826c5a60ab26477001f7c08d85cec04bc0e29cabed6f3cc9",
            },
            ["15.3.0"] = {
                url = {
                    GLOBAL = "https://gcc.gnu.org/pub/gcc/releases/gcc-15.3.0/gcc-15.3.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-15.3.0/gcc-15.3.0.tar.xz",
                },
                sha256 = "fa59c1beef8995f27c4d71c1df227587189315d3e6faff1bb4306e61b0c530eb",
            },
            ["16.1.0"] = {
                url = {
                    GLOBAL = "https://gcc.gnu.org/pub/gcc/releases/gcc-16.1.0/gcc-16.1.0.tar.xz",
                    CN = "https://mirrors.ustc.edu.cn/gnu/gcc/gcc-16.1.0/gcc-16.1.0.tar.xz",
                },
                sha256 = "50efb4d94c3397aff3b0d61a5abd748b4dd31d9d3f2ab7be05b171d36a510f79",
            },
        },
    },
}

import("xim.libxpkg.pkginfo")
import("xim.libxpkg.system")
import("xim.libxpkg.log")
import("xim.libxpkg.xvm")

import("xim.pkgindex.arm_gcc")

function install()
    local runtime_dir = path.directory(pkginfo.install_file())
    local srcdir = path.join(runtime_dir, "gcc-" .. pkginfo.version())
    -- runtimedir is shared by every package: keep this one's files apart.
    local workdir = path.join(runtime_dir, package.name .. "-" .. pkginfo.version() .. "-build")
    local prefix = pkginfo.install_dir()

    local binutils = pkginfo.build_dep("arm-none-eabi-binutils")
    if not binutils or not os.isdir(binutils.path) then
        raise("arm-none-eabi-gcc: build dependency arm-none-eabi-binutils not found")
    end

    os.tryrm(prefix)
    log.info("building arm-none-eabi-gcc %s (logs: %s)", pkginfo.version(), workdir)
    local sysroot = is_host("linux") and system.subos_sysrootdir() or "-"
    arm_gcc.build(srcdir, prefix, workdir, sysroot, binutils.path)

    -- The driver finds as/ld in <prefix>/arm-none-eabi/bin and cc1 under libexec,
    -- relative to itself; a payload missing either installs cleanly and fails at
    -- the first compile.
    local libexec = "libexec/gcc/arm-none-eabi/" .. pkginfo.version()
    for _, f in ipairs({
        "bin/arm-none-eabi-gcc", "arm-none-eabi/bin/as", "arm-none-eabi/bin/ld",
        libexec .. "/cc1", libexec .. "/cc1plus",
    }) do
        if not os.isfile(path.join(prefix, f)) then
            raise("arm-none-eabi-gcc: the payload is missing " .. f)
        end
    end
    os.tryrm(workdir)
    return true
end

function config()
    local bindir = path.join(pkginfo.install_dir(), "bin")
    local binding = package.name .. "@" .. pkginfo.version()
    -- The package's name is its C compiler; the other programs bind to it.
    xvm.add(package.name, { bindir = bindir })
    for _, prog in ipairs(package.programs) do
        if prog ~= package.name then
            xvm.add(prog, { bindir = bindir, binding = binding })
        end
    end
    return true
end

function uninstall()
    for _, prog in ipairs(package.programs) do
        xvm.remove(prog)
    end
    return true
end
