#include "exec.hpp"
#include "globals.hpp"

#include <hyprland/src/plugins/PluginAPI.hpp>

#include <fcntl.h>
#include <sys/wait.h>
#include <unistd.h>

void notify(const std::string& msg, bool err) {
    try {
        if (G_EXITING.load() || !PHANDLE)
            return;
        bool want = true;
        try {
            want = C_NOTIFY ? C_NOTIFY->value() : true;
        } catch (...) { want = true; }
        if (!want && !err)
            return;
        CHyprColor col = err ? CHyprColor{1.0, 0.25, 0.25, 1.0} : CHyprColor{0.25, 0.8, 0.5, 1.0};
        HyprlandAPI::addNotification(PHANDLE, "[wallswitcher] " + msg, col, 3500);
    } catch (...) {}
}

void runDetached(const std::string& cmd) {
    try {
        if (cmd.empty() || G_EXITING.load())
            return;

        // Double fork: the grandchild is adopted by init / systemd user session
        // and has its own completely independent process address space.
        // This avoids any background execution touching wallswitcher.so code
        // after dlclose() / plugin unload.
        pid_t pid = ::fork();
        if (pid < 0)
            return;
        if (pid == 0) {
            // First child: fork grandchild and terminate immediately
            pid_t pid2 = ::fork();
            if (pid2 == 0) {
                ::setsid();
                int fd = ::open("/dev/null", O_RDWR);
                if (fd >= 0) {
                    ::dup2(fd, STDIN_FILENO);
                    ::dup2(fd, STDOUT_FILENO);
                    ::dup2(fd, STDERR_FILENO);
                    ::close(fd);
                }
                ::execl("/bin/sh", "sh", "-c", cmd.c_str(), (char*)nullptr);
                ::_exit(127);
            }
            ::_exit(0);
        }
        // Parent: reap the intermediate child immediately
        ::waitpid(pid, nullptr, 0);
    } catch (...) {}
}
