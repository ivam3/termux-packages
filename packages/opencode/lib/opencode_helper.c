#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>

/*
 * Native bootstrapper for opencode v1 on Termux (Android/Bionic).
 *
 * The real binary (opencode.real) is a glibc/Bun executable whose ELF
 * interpreter is patched to the Termux glibc loader by the postinst script.
 * It MUST be exec'd directly:
 *
 *   execv(real_bin, argv)
 *
 * Running the loader explicitly ([loader, --library-path, ..., real_bin])
 * leaves /proc/self/exe pointing at the loader, so when Bun re-execs itself
 * to start the background server it ends up invoking the loader with the
 * program name "serve" and dies with:
 *
 *   serve: error while loading shared libraries: serve: cannot open shared object file
 *
 * (the famous "Server process exited with code 127").
 */

// True when the variable points at opencode v2's isolated XDG tree.
static int points_to_v2(const char *key) {
    const char *value = getenv(key);
    return value != NULL && strstr(value, ".opencode-v2") != NULL;
}

int main(int argc, char **argv) {
    // 1. Clear conflicting Android Bionic preloads and search paths
    unsetenv("LD_PRELOAD");
    unsetenv("LD_LIBRARY_PATH");

    // 2. Go resolver and CA bundle for the Termux environment
    setenv("GODEBUG", "netdns=cgo", 1);
    setenv("SSL_CERT_FILE", "/data/data/com.termux/files/usr/etc/tls/cert.pem", 1);

    // 2b. No self-update: an upstream update replaces opencode.real without
    // the patched ELF interpreter, which brings back the "serve: cannot open
    // shared object file" (exit 127) failure. Updates come from the .deb.
    setenv("OPENCODE_DISABLE_AUTOUPDATE", "1", 1);

    // 3. If the shell exports the isolated XDG dirs used by opencode v2,
    // drop them: otherwise v1 shares state, logs and the service registry
    // with v2 and `opencode service ...` can stop or hijack v2's server.
    const char *xdg[] = {
        "XDG_DATA_HOME",
        "XDG_CONFIG_HOME",
        "XDG_CACHE_HOME",
        "XDG_STATE_HOME",
    };
    for (unsigned int i = 0; i < sizeof(xdg) / sizeof(xdg[0]); i++) {
        if (points_to_v2(xdg[i])) {
            unsetenv(xdg[i]);
        }
    }

    // 4. Exec the real binary directly (its interpreter is already patched)
    char real_bin[] = "/data/data/com.termux/files/home/.local/share/opencode/opencode.real";

    execv(real_bin, argv);

    // If execv returns, an error occurred
    perror("execv");
    return 1;
}
