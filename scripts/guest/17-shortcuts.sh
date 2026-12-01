#!/bin/bash
# Adiciona 4 ações de atalho ao compositor (idempotente) com navegador padrão dinâmico.
set -euo pipefail
PW=archuser
cd ~/cutefish/cutefish-compositor
git checkout -- .

python3 - <<'PY'
from pathlib import Path

# 1) enum
p = Path('src/accelerators/accelerator_actions.h')
s = p.read_text()
old = '    KeyboardBrightnessUp,\n};'
new = '''    KeyboardBrightnessUp,

    OpenDefaultBrowser,
    OpenFileManager,
    OpenOnePassword,
    OpenTerminal,
};'''
assert old in s, "accelerator_actions.h anchor not found"
p.write_text(s.replace(old, new, 1))

# 2) nomes (usados pelo D-Bus org.cutefish.Shortcuts1 e Configurações -> Atalhos)
p = Path('src/accelerators/accelerator_actions.cpp')
s = p.read_text()
s = s.replace('std::array<std::pair<AcceleratorAction, const char *>, 51>',
              'std::array<std::pair<AcceleratorAction, const char *>, 55>')
old = '        {AcceleratorAction::KeyboardBrightnessUp, "keyboard-brightness-up"},\n}};'
new = '''        {AcceleratorAction::KeyboardBrightnessUp, "keyboard-brightness-up"},
        {AcceleratorAction::OpenDefaultBrowser, "open-default-browser"},
        {AcceleratorAction::OpenFileManager, "open-file-manager"},
        {AcceleratorAction::OpenOnePassword, "open-one-password"},
        {AcceleratorAction::OpenTerminal, "open-terminal"},
}};'''
assert old in s, "accelerator_actions.cpp anchor not found"
p.write_text(s.replace(old, new, 1))

# 3) bindings padrão (editáveis pelo usuário em Configurações -> Atalhos)
p = Path('src/accelerators/accelerator_table.h')
s = p.read_text()
old = '        {false, XKB_KEY_Super_L, NoModifier, AcceleratorAction::ToggleAppList},'
new = '''        {false, XKB_KEY_Super_L, NoModifier, AcceleratorAction::ToggleAppList},
        {true, XKB_KEY_Return, MetaDown | ShiftDown, AcceleratorAction::OpenDefaultBrowser},
        {true, XKB_KEY_f, ControlDown | ShiftDown, AcceleratorAction::OpenFileManager},
        {true, XKB_KEY_slash, MetaDown | ShiftDown, AcceleratorAction::OpenOnePassword},
        {true, XKB_KEY_Return, MetaDown, AcceleratorAction::OpenTerminal},'''
assert old in s, "accelerator_table.h anchor not found"
p.write_text(s.replace(old, new, 1))

# 4) comandos launchApp e openDefaultBrowser (respeita Aplicativos Padrão + fallback)
p = Path('src/accelerators/accelerator_commands.h')
s = p.read_text()
old = 'void keyboardBrightnessUp(const CommandContext &context);'
new = '''void keyboardBrightnessUp(const CommandContext &context);
void launchApp(const CommandContext &context, const std::string &program);
void openDefaultBrowser(const CommandContext &context);'''
assert old in s, "accelerator_commands.h anchor not found"
p.write_text(s.replace(old, new, 1))

p = Path('src/accelerators/accelerator_commands.cpp')
s = p.read_text()
s = s.replace('#include "accelerators/accelerator_delegate.h"',
              '#include "accelerators/accelerator_delegate.h"\n#include "base/process.h"')
s += r'''
namespace cutefish::accelerators::commands {
void launchApp(const CommandContext &, const std::string &program)
{
    base::Process::startDetached(program);
}

void openDefaultBrowser(const CommandContext &)
{
    // Respeita o navegador padrão definido pelo usuário (mimeapps / xdg-settings)
    // com fallback automático para os navegadores instalados.
    const std::string script =
        "d=$(xdg-settings get default-web-browser 2>/dev/null || true); "
        "if [ -n \"$d\" ]; then "
        "  for dir in \"$HOME/.local/share/applications\" /usr/local/share/applications /usr/share/applications; do "
        "    if [ -f \"$dir/$d\" ]; then "
        "      exec gio launch \"$dir/$d\" 2>/dev/null || true; "
        "    fi; "
        "  done; "
        "fi; "
        "for b in brave firefox chromium google-chrome-stable vivaldi-stable opera microsoft-edge-stable; do "
        "  if command -v \"$b\" >/dev/null 2>&1; then exec \"$b\"; fi; "
        "done";
    base::Process::startDetached("/bin/sh", {"-c", script});
}
} // namespace cutefish::accelerators::commands
'''
p.write_text(s)

# 5) controller: canPerform + performAction
p = Path('src/accelerators/accelerator_controller.cpp')
s = p.read_text()
old = '    case AcceleratorAction::KeyboardBrightnessUp:\n        return true;'
new = '''    case AcceleratorAction::KeyboardBrightnessUp:
    case AcceleratorAction::OpenDefaultBrowser:
    case AcceleratorAction::OpenFileManager:
    case AcceleratorAction::OpenOnePassword:
    case AcceleratorAction::OpenTerminal:
        return true;'''
assert old in s, "accelerator_controller.cpp canPerform anchor not found"
s = s.replace(old, new, 1)

old = '''    case AcceleratorAction::KeyboardBrightnessUp:
        commands::keyboardBrightnessUp(m_context);
        break;'''
new = '''    case AcceleratorAction::KeyboardBrightnessUp:
        commands::keyboardBrightnessUp(m_context);
        break;
    case AcceleratorAction::OpenDefaultBrowser:
        commands::openDefaultBrowser(m_context);
        break;
    case AcceleratorAction::OpenFileManager:
        commands::launchApp(m_context, "cutefish-filemanager");
        break;
    case AcceleratorAction::OpenOnePassword:
        commands::launchApp(m_context, "1password");
        break;
    case AcceleratorAction::OpenTerminal:
        commands::launchApp(m_context, "cutefish-terminal");
        break;'''
assert old in s, "accelerator_controller.cpp performAction anchor not found"
s = s.replace(old, new, 1)
p.write_text(s)

print('PATCH_OK')
PY

echo "===== Rebuild compositor ====="
cd ~/cutefish
cmake -S cutefish-compositor -B build/cutefish-compositor \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
cmake --build build/cutefish-compositor --parallel 2
echo "$PW" | sudo -S cmake --install build/cutefish-compositor
echo SHORTCUTS_OK
