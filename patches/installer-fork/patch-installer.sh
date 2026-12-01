#!/bin/bash
# Adapta o cutefish-installer oficial (originalmente Debian) para Arch Linux,
# mantendo 100% da UI, arquitetura D-Bus/Polkit e traduções oficiais.
set -euo pipefail
PW=archuser

cd ~/cutefish/cutefish-installer
git checkout -- .

python3 - <<'PY'
from pathlib import Path

# 1. src/main.cpp: aceitar /run/archiso/bootmnt além de /run/live/medium no --autostart
p = Path('src/main.cpp')
s = p.read_text()
old = 'if (parser.isSet("autostart") && !std::filesystem::exists("/run/live/medium"))'
new = 'if (parser.isSet("autostart") && !std::filesystem::exists("/run/archiso/bootmnt") && !std::filesystem::exists("/run/live/medium"))'
assert old in s, "main.cpp autostart anchor not found"
p.write_text(s.replace(old, new, 1))

# 1b. data/cutefish-installer.desktop: usar o logo oficial do Cutefish em vez da engrenagem genérica
p = Path('data/cutefish-installer.desktop')
s = p.read_text()
if 'Icon=system-software-install' in s:
    p.write_text(s.replace('Icon=system-software-install', 'Icon=/usr/share/cutefish-installer/logo.svg', 1))

# 1c. daemon/cutefish-installer.service.in: aceitar /run/archiso/bootmnt (Archiso) além de /run/live/medium (Debian)
p = Path('daemon/cutefish-installer.service.in')
s = p.read_text()
old_svc = 'ConditionPathExists=/run/live/medium'
new_svc = 'ConditionPathExists=|/run/archiso/bootmnt\nConditionPathExists=|/run/live/medium'
assert old_svc in s, "cutefish-installer.service.in anchor not found"
p.write_text(s.replace(old_svc, new_svc, 1))

# 1d. WelcomePage: badge discreto "Arch Linux Edition" / "Versão Arch Linux" centralizado abaixo do subtítulo
p = Path('src/pages.h')
s = p.read_text()
old_wh = '''class WelcomePage : public Page
{
public:
    WelcomePage();
};'''
new_wh = '''class WelcomePage : public Page
{
public:
    WelcomePage();

    double contentHeight() const override;

protected:
    void layoutContent() override;

private:
    cutefish::ui::View* m_editionBadge = nullptr;
};'''
assert old_wh in s, "pages.h WelcomePage anchor not found"
p.write_text(s.replace(old_wh, new_wh, 1))

p = Path('src/pages.cpp')
s = p.read_text()
old_wc = '''WelcomePage::WelcomePage()
    : Page(Kind::Hero)
{
    setIcon(std::make_unique<Picture>(dataPath("logo.svg")), kLogoWidth, kLogoHeight);
    setTitle(tr("Welcome to Cutefish"));
    setSubtitle(tr("Try Cutefish without changing your computer, or install it now."));
}'''
new_wc = '''class EditionPill : public View
{
public:
    explicit EditionPill(std::string text)
    {
        m_label = addLabel(this, std::move(text), 13, 500);
        m_label->setColor(Color::rgb(0x1793D1));
    }

    double preferredWidth() const { return std::ceil(m_label->sizeHint().width) + 28; }
    static constexpr double kHeight = 28;

protected:
    void layout() override
    {
        const RectF r = localRect();
        const SizeF sz = m_label->sizeHint();
        m_label->setGeometry({rounding::centeredStart(r.width, sz.width),
                              rounding::centeredStart(r.height, sz.height), sz.width, sz.height});
    }

    void paint(Painter& painter) override
    {
        const Color archBlue = Color::rgb(0x1793D1);
        const double alpha = Theme::current().darkMode ? 0.22 : 0.11;
        painter.fillRoundedRect(localRect(), kHeight / 2.0, archBlue.withAlpha(alpha));
    }

private:
    Label* m_label = nullptr;
};

WelcomePage::WelcomePage()
    : Page(Kind::Hero)
{
    setIcon(std::make_unique<Picture>(dataPath("logo.svg")), kLogoWidth, kLogoHeight);
    setTitle(tr("Welcome to Cutefish"));
    setSubtitle(tr("Try Cutefish without changing your computer, or install it now."));
    m_editionBadge = content()->addChild<EditionPill>(std::string("▲  ") + tr("Arch Linux Edition"));
}

double WelcomePage::contentHeight() const
{
    return EditionPill::kHeight;
}

void WelcomePage::layoutContent()
{
    if (!m_editionBadge)
        return;
    auto* pill = static_cast<EditionPill*>(m_editionBadge);
    const RectF bounds = content()->localRect();
    const double w = std::min(bounds.width, pill->preferredWidth());
    pill->setGeometry({rounding::centeredStart(bounds.width, w), 0, w, EditionPill::kHeight});
}'''
assert old_wc in s, "pages.cpp WelcomePage anchor not found"
p.write_text(s.replace(old_wc, new_wc, 1))

# 1e. po/pt_BR.po: traduzir "Arch Linux Edition" -> "Versão Arch Linux"
po = Path('po/pt_BR.po')
po_s = po.read_text()
if 'msgid "Arch Linux Edition"' not in po_s:
    po.write_text(po_s.rstrip() + '\n\n#: src/pages.cpp\nmsgid "Arch Linux Edition"\nmsgstr "Versão Arch Linux"\n')

# 2. daemon/installjob.h: caminhos padrão do Archiso
p = Path('daemon/installjob.h')
s = p.read_text()
old = '''        std::string squashfs = "/run/live/medium/live/filesystem.squashfs";
        // Where the medium's package pool is.
        std::string medium = "/run/live/medium";'''
new = '''        std::string squashfs = "/run/archiso/bootmnt/arch/x86_64/airootfs.sfs";
        // Where the medium is mounted.
        std::string medium = "/run/archiso/bootmnt";'''
assert old in s, "installjob.h paths anchor not found"
p.write_text(s.replace(old, new, 1))

# 3. daemon/plan.cpp: adicionar grupos padrão do Arch (wheel, input, storage, network, lp, optical)
p = Path('daemon/plan.cpp')
s = p.read_text()
old = '''    static const std::vector<std::string> groups {"sudo", "adm", "audio", "video", "plugdev", "netdev",
                                                  "bluetooth", "lpadmin", "scanner", "cdrom", "dip"};'''
new = '''    static const std::vector<std::string> groups {"wheel", "sudo", "adm", "audio", "video", "input",
                                                  "storage", "network", "lp", "optical", "plugdev", "netdev",
                                                  "bluetooth", "lpadmin", "scanner", "cdrom", "dip"};'''
assert old in s, "plan.cpp userGroups anchor not found"
p.write_text(s.replace(old, new, 1))

# 4. daemon/installjob.cpp: adaptar locale, createUser, removeLivePackages, installBootloader e initramfs para Arch
p = Path('daemon/installjob.cpp')
s = p.read_text()

# 4a. install(): usar mkinitcpio no Arch (se update-initramfs não existir)
old_initrd = '''    progress(installer::kStageFinish, kBootable);
    if (!chroot({"update-initramfs", "-u", "-k", "all"}))
        return false;'''
new_initrd = '''    progress(installer::kStageFinish, kBootable);
    if (fs::exists(inTarget("/usr/sbin/update-initramfs"))) {
        if (!chroot({"update-initramfs", "-u", "-k", "all"}))
            return false;
    }'''
assert old_initrd in s, "installjob.cpp update-initramfs anchor not found"
s = s.replace(old_initrd, new_initrd, 1)

# 4b. configure(): copiar /etc/locale.conf e /etc/vconsole.conf, e detectar /usr/bin/locale-gen
old_cfg = '''    for (const char* path : {"/etc/default/locale", "/etc/locale.gen", "/etc/default/keyboard"}) {
        if (fs::exists(path))
            fs::copy_file(path, inTarget(path), fs::copy_options::overwrite_existing, error);
    }
    if (!m_options.language.empty() && !writeLanguage(m_paths.target, m_options.language))
        return fail("Cannot set the language to " + m_options.language + '.');
    if (fs::exists(inTarget("/usr/sbin/locale-gen")) && !chroot({"locale-gen"}))
        return false;'''
new_cfg = '''    for (const char* path : {"/etc/locale.conf", "/etc/default/locale", "/etc/locale.gen", "/etc/vconsole.conf", "/etc/default/keyboard"}) {
        if (fs::exists(path))
            fs::copy_file(path, inTarget(path), fs::copy_options::overwrite_existing, error);
    }
    if (!m_options.language.empty() && !writeLanguage(m_paths.target, m_options.language))
        return fail("Cannot set the language to " + m_options.language + '.');
    if ((fs::exists(inTarget("/usr/bin/locale-gen")) || fs::exists(inTarget("/usr/sbin/locale-gen")))
        && !chroot({"locale-gen"}))
        return false;'''
assert old_cfg in s, "installjob.cpp configure anchor not found"
s = s.replace(old_cfg, new_cfg, 1)

# 4c. writeLanguage(): escrever /etc/locale.conf (Arch) e /etc/default/locale
old_lang = '''bool InstallJob::writeLanguage(const std::string& root, const std::string& locale)
{
    const std::string defaultLocale = root + "/etc/default/locale";
    const std::string localeGen = root + "/etc/locale.gen";
    if (!file::writeAtomically(defaultLocale, plan::defaultLocale(file::read(defaultLocale).value_or(""), locale))
        || !file::writeAtomically(localeGen, plan::localeGen(file::read(localeGen).value_or(""), locale)))
        return false;
    ::chmod(defaultLocale.c_str(), 0644);
    ::chmod(localeGen.c_str(), 0644);
    return true;
}'''
new_lang = '''bool InstallJob::writeLanguage(const std::string& root, const std::string& locale)
{
    const std::string localeConf = root + "/etc/locale.conf";
    const std::string defaultLocale = root + "/etc/default/locale";
    const std::string localeGen = root + "/etc/locale.gen";
    const std::string content = plan::defaultLocale(file::read(localeConf).value_or(""), locale);
    if (!file::writeAtomically(localeConf, content)
        || !file::writeAtomically(localeGen, plan::localeGen(file::read(localeGen).value_or(""), locale)))
        return false;
    ::chmod(localeConf.c_str(), 0644);
    ::chmod(localeGen.c_str(), 0644);
    if (fs::is_directory(root + "/etc/default")) {
        file::writeAtomically(defaultLocale, content);
        ::chmod(defaultLocale.c_str(), 0644);
    }
    return true;
}'''
assert old_lang in s, "installjob.cpp writeLanguage anchor not found"
s = s.replace(old_lang, new_lang, 1)

# 4d. createUser(): usar /bin/zsh se disponível e garantir %wheel no sudoers
old_user = '''    std::vector<std::string> command {"useradd", "--create-home", "--shell", "/bin/bash", "--comment",
                                      gecos(m_options.fullName)};'''
new_user = '''    const std::string shell = fs::exists(inTarget("/bin/zsh")) ? "/bin/zsh" : "/bin/bash";
    std::vector<std::string> command {"useradd", "--create-home", "--shell", shell, "--comment",
                                      gecos(m_options.fullName)};'''
assert old_user in s, "installjob.cpp createUser anchor not found"
s = s.replace(old_user, new_user, 1)

old_user_end = r'''    if (!chroot({"chpasswd"}, m_options.userName + ':' + m_options.password + '\n'))
        return false;
    return setUserPicture();'''
new_user_end = r'''    if (!chroot({"chpasswd"}, m_options.userName + ':' + m_options.password + '\n'))
        return false;
    std::error_code sudoErr;
    fs::create_directories(inTarget("/etc/sudoers.d"), sudoErr);
    writeFile(inTarget("/etc/sudoers.d/99-wheel"), "%wheel ALL=(ALL:ALL) ALL\n", 0440);
    return setUserPicture();'''
assert old_user_end in s, "installjob.cpp createUser end anchor not found"
s = s.replace(old_user_end, new_user_end, 1)

# 4e. removeLivePackages(): limpar artefatos live no Arch Linux
old_live = r'''bool InstallJob::removeLivePackages()
{
    std::vector<std::string> query {"dpkg-query", "-W", "-f", "${db:Status-Abbrev} ${Package}\\n"};
    query.insert(query.end(), plan::livePackages().begin(), plan::livePackages().end());
    std::string output;
    // dpkg-query fails for the names it does not know, which most are.
    chroot(query, {}, &output);
    const std::vector<std::string> installed = plan::installedPackages(output);
    if (!installed.empty()) {
        std::vector<std::string> purge {"apt-get", "--yes", "purge"};
        purge.insert(purge.end(), installed.begin(), installed.end());
        if (!chroot(purge))
            return false;
    }
    std::error_code error;
    fs::remove_all(inTarget("/usr/lib/live"), error);
    return true;
}'''
new_live = r'''bool InstallJob::removeLivePackages()
{
    std::error_code error;
    if (fs::exists(inTarget("/usr/bin/dpkg-query"))) {
        std::vector<std::string> query {"dpkg-query", "-W", "-f", "${db:Status-Abbrev} ${Package}\\n"};
        query.insert(query.end(), plan::livePackages().begin(), plan::livePackages().end());
        std::string output;
        chroot(query, {}, &output);
        const std::vector<std::string> installed = plan::installedPackages(output);
        if (!installed.empty()) {
            std::vector<std::string> purge {"apt-get", "--yes", "purge"};
            purge.insert(purge.end(), installed.begin(), installed.end());
            if (!chroot(purge))
                return false;
        }
        fs::remove_all(inTarget("/usr/lib/live"), error);
        return true;
    }

    // Arch Linux live cleanup: remove live user, live autologin, live installer hooks.
    chroot({"userdel", "-r", "cutefish"});
    m_error.clear();
    for (const char* path : {
             "/etc/cutefish-dm.conf",
             "/etc/sddm.conf.d/autologin.conf",
             "/etc/sudoers.d/cutefish-live",
             "/etc/xdg/autostart/cutefish-installer.desktop",
             "/usr/share/applications/cutefish-installer.desktop",
             "/etc/systemd/system/multi-user.target.wants/cutefish-live-setup.service",
             "/usr/lib/systemd/system/cutefish-live-setup.service",
             "/usr/lib/sysusers.d/cutefish-live.conf",
             "/usr/local/bin/cutefish-live-setup",
             "/etc/polkit-1/rules.d/49-cutefish-installer.rules",
             "/var/lib/cutefish-live-setup-done",
             "/etc/systemd/system/etc-pacman.d-gnupg.mount",
             "/etc/systemd/system/pacman-init.service",
             "/etc/systemd/system/multi-user.target.wants/pacman-init.service",
         }) {
        fs::remove(inTarget(path), error);
    }
    fs::remove_all(inTarget("/etc/systemd/system/getty@tty1.service.d"), error);
    fs::remove_all(inTarget("/etc/mkinitcpio.conf.d"), error);

    // Initialize permanent pacman keyring on the installed system (offline from archlinux-keyring)
    if (!fs::exists(inTarget("/etc/pacman.d/gnupg/trustdb.gpg"))) {
        chroot({"pacman-key", "--init"});
        chroot({"pacman-key", "--populate", "archlinux"});
        m_error.clear();
    }
    return true;
}'''
assert old_live in s, "installjob.cpp removeLivePackages anchor not found"
s = s.replace(old_live, new_live, 1)

# 4f. installBootloader(): suporte Arch (copiar kernel da mídia archiso, mkinitcpio -P, grub-install + grub-mkconfig)
old_boot = r'''bool InstallJob::installBootloader()
{
    // The live image carries the boot loader's programs; the packages that
    // keep it up to date come from the medium's pool where it has one.
    const std::vector<std::string> missing = missingPackages(plan::bootloaderPackages(m_uefi));
    if (!missing.empty() && fs::is_directory(m_paths.medium + "/dists")) {
        if (!installPackagesFromMedium(missing))
            return false;
    } else if (!missing.empty()) {
        log("The medium has no package pool; " + strings::join(missing, " ") + " stay uninstalled.\n");
    }

    std::vector<std::string> command;
    if (m_uefi) {
        command = {"grub-install", "--target=" + plan::efiTarget(), "--efi-directory=/boot/efi", "--bootloader-id=debian",
                   "--recheck"};
        // The removable media path boots firmware that forgets its entries;
        // on a shared EFI system partition it belongs to the other system.
        if (m_freshEsp)
            command.push_back("--force-extra-removable");
        if (!m_paths.nvram)
            command.push_back("--no-nvram");
    } else {
        command = {"grub-install", "--target=i386-pc", "--recheck", m_options.disk};
    }
    if (!chroot(command))
        return false;
    // The boot menu lists the other systems on this computer.
    std::error_code error;
    fs::create_directories(inTarget("/etc/default/grub.d"), error);
    if (!writeFile(inTarget("/etc/default/grub.d/cutefish-installer.cfg"), "GRUB_DISABLE_OS_PROBER=false\n"))
        return false;
    return chroot({"update-grub"});
}'''
new_boot = r'''bool InstallJob::installBootloader()
{
    std::error_code error;
    if (!fs::exists(inTarget("/usr/bin/dpkg-query"))) {
        // Arch Linux: mkarchiso strips /boot/vmlinuz-linux from airootfs.sfs,
        // so restore it from the ISO medium before running mkinitcpio and grub-mkconfig.
        const std::string liveKernel = m_paths.medium + "/arch/boot/x86_64/vmlinuz-linux";
        if (!fs::exists(inTarget("/boot/vmlinuz-linux")) && fs::exists(liveKernel)) {
            fs::create_directories(inTarget("/boot"), error);
            if (!fs::copy_file(liveKernel, inTarget("/boot/vmlinuz-linux"),
                               fs::copy_options::overwrite_existing, error))
                return fail("Cannot copy kernel image: " + error.message());
        }
        // Ensure /etc/vconsole.conf exists (required by sd-vconsole hook) and standard Arch
        // mkinitcpio.conf (with plymouth, without archiso live hook or chroot-unsafe autodetect)
        if (!fs::exists(inTarget("/etc/vconsole.conf")))
            writeFile(inTarget("/etc/vconsole.conf"), "KEYMAP=us\n");
        writeFile(inTarget("/etc/mkinitcpio.conf"),
                  "MODULES=()\n"
                  "BINARIES=()\n"
                  "FILES=()\n"
                  "HOOKS=(base systemd microcode modconf kms keyboard sd-vconsole plymouth block filesystems fsck)\n");
        fs::create_directories(inTarget("/etc/mkinitcpio.d"), error);
        writeFile(inTarget("/etc/mkinitcpio.d/linux.preset"),
                  "ALL_kver=\"/boot/vmlinuz-linux\"\n"
                  "PRESETS=('default')\n"
                  "default_image=\"/boot/initramfs-linux.img\"\n");
        if (!chroot({"mkinitcpio", "-P"}))
            return false;

        if (m_uefi) {
            std::vector<std::string> cmd {"grub-install", "--target=" + plan::efiTarget(),
                                          "--efi-directory=/boot/efi", "--bootloader-id=Cutefish", "--recheck"};
            if (!m_paths.nvram)
                cmd.push_back("--no-nvram");
            if (!chroot(cmd))
                return false;
            // Arch GRUB uses --removable (not Debian's --force-extra-removable)
            // to populate /EFI/BOOT/BOOTX64.EFI on a fresh ESP.
            if (m_freshEsp || !m_paths.nvram) {
                if (!chroot({"grub-install", "--target=" + plan::efiTarget(),
                             "--efi-directory=/boot/efi", "--removable", "--no-nvram", "--recheck"}))
                    return false;
            }
        } else {
            if (!chroot({"grub-install", "--target=i386-pc", "--recheck", m_options.disk}))
                return false;
        }

        // Official Cutefish GRUB theme & quiet splash defaults
        writeFile(inTarget("/etc/default/grub"),
                  "GRUB_DEFAULT=0\n"
                  "GRUB_TIMEOUT=1\n"
                  "GRUB_TIMEOUT_STYLE=hidden\n"
                  "GRUB_DISTRIBUTOR=\"Cutefish\"\n"
                  "GRUB_GFXMODE=800x600\n"
                  "GRUB_GFXPAYLOAD_LINUX=keep\n"
                  "GRUB_THEME=\"/usr/share/grub/themes/cutefish/theme.txt\"\n"
                  "GRUB_CMDLINE_LINUX_DEFAULT=\"quiet loglevel=3 splash plymouth.force-scale=1 rd.udev.log_level=3\"\n"
                  "GRUB_CMDLINE_LINUX=\"\"\n"
                  "GRUB_DISABLE_SUBMENU=y\n"
                  "GRUB_DISABLE_RECOVERY=true\n"
                  "GRUB_DISABLE_OS_PROBER=false\n");
        return chroot({"grub-mkconfig", "-o", "/boot/grub/grub.cfg"});
    }

    // Debian path (upstream original)
    const std::vector<std::string> missing = missingPackages(plan::bootloaderPackages(m_uefi));
    if (!missing.empty() && fs::is_directory(m_paths.medium + "/dists")) {
        if (!installPackagesFromMedium(missing))
            return false;
    } else if (!missing.empty()) {
        log("The medium has no package pool; " + strings::join(missing, " ") + " stay uninstalled.\n");
    }

    std::vector<std::string> command;
    if (m_uefi) {
        command = {"grub-install", "--target=" + plan::efiTarget(), "--efi-directory=/boot/efi", "--bootloader-id=debian",
                   "--recheck"};
        if (m_freshEsp)
            command.push_back("--force-extra-removable");
        if (!m_paths.nvram)
            command.push_back("--no-nvram");
    } else {
        command = {"grub-install", "--target=i386-pc", "--recheck", m_options.disk};
    }
    if (!chroot(command))
        return false;
    fs::create_directories(inTarget("/etc/default/grub.d"), error);
    if (!writeFile(inTarget("/etc/default/grub.d/cutefish-installer.cfg"), "GRUB_DISABLE_OS_PROBER=false\n"))
        return false;
    return chroot({"update-grub"});
}'''
assert old_boot in s, "installjob.cpp installBootloader anchor not found"
s = s.replace(old_boot, new_boot, 1)

p.write_text(s)
print('INSTALLER_PATCH_OK')
PY

cd ~/cutefish
cmake -S cutefish-installer -B build/cutefish-installer \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
cmake --build build/cutefish-installer --parallel 2
echo "$PW" | sudo -S cmake --install build/cutefish-installer
echo INSTALLER_FORK_OK
