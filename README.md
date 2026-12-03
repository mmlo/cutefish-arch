# Cutefish OS (Arch Linux) — Beta 1

<p><strong>Languages:</strong> <a href="#english">🇺🇸 English</a> · <a href="#português-br">🇧🇷 Português (BR)</a></p>

> ### ⬇️ Download — Beta 1 (`2026.12.02`)
> - **[Direct ISO Download (2.4 GB — x86_64 UEFI/BIOS)](https://huggingface.co/datasets/mmlo/cutefish-arch-iso/resolve/main/beta1/cutefish-arch-2026.12.02-x86_64.iso?download=true)**
> - **[Release `v0.1-beta1` & Release Notes](https://github.com/mmlo/cutefish-arch/releases/tag/v0.1-beta1)** · **[SHA256SUMS.txt](https://huggingface.co/datasets/mmlo/cutefish-arch-iso/resolve/main/beta1/SHA256SUMS.txt?download=true)**

---

## English

**Cutefish Desktop Environment** ported to **Arch Linux**, staying faithful to the official Cutefish visual identity, native stack, and UX while adding **Reef** (native macOS `.app`/`.dmg`/`.pkg` compatibility preinstalled out of the box), a standalone App Center with Arch Linux, AUR, Android, Windows, and 2-in-1 tablet support.

### Repository Architecture

`cutefish-settings` and all other ~20 official components are built **directly from upstream [`cutefishos/*`](https://github.com/cutefishos)** with zero patches. Only the components below are maintained specifically for the Arch Linux edition:

| Repository | Purpose |
|---|---|
| [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) | ISO build (`archiso`), remote App Center catalog (`catalog/apps.json`), hardened wrappers, 2-in-1 tablet tools, and automation scripts |
| [`mmlo/cutefish-appcenter`](https://github.com/mmlo/cutefish-appcenter) | Standalone native **App Center** in C++20/`CutefishToolkit` (Pacman, AUR, npm, Android/Waydroid, Windows/Wine, macOS/Reef Homebrew Cask, EN/PT-BR) |
| [`mmlo/cutefish-compositor`](https://github.com/mmlo/cutefish-compositor) | Fork of `cutefishos/cutefish-compositor` — 4 default shortcuts (`Win+Shift+Enter`, `Ctrl+Shift+F`, `Win+Shift+/`, `Win+Enter`) with dynamic default browser |
| [`mmlo/cutefish-installer`](https://github.com/mmlo/cutefish-installer) | Fork of `cutefishos/cutefish-installer` — full Arch Linux support (`airootfs.sfs`, `/etc/locale.conf`, `wheel` group, `pacman-key`, `mkinitcpio -P`, UEFI/BIOS GRUB) |

### Key Highlights

- **Arch Linux rolling base** with `[multilib]` enabled, `pacman`, `yay` (AUR), `pacman-contrib` (`checkupdates`), `zram-generator` (`zstd` compressed swap + tuned `sysctl`), and stripped Cutefish binaries/libraries
- **Official Cutefish stack (synced to Dec 2, 2026 upstream):** `cutefish-dm`, Plymouth `cutefish-logo` with *"▲ Arch Linux Edition"* badge, official GRUB theme, floating glass notifications, File Manager permissions panel, `libghostty-vt` Terminal, Clock & Disk Utility, dynamic Calendar icon, official fonts (Inter OTF + Noto Mono), and unmodified upstream `cutefish-settings`
- **Reef — macOS App Compatibility (preinstalled out of the box):** native Mach-O loader, clean-room Cocoa/AppKit/SwiftUI/Metal frameworks (`BSD-3-Clause`), `cutefish-webkit`, `.dmg` mounting via `org.cutefish.Mounts1`, `.pkg` installer, `/Applications` & `/Volumes` ready, with isolated runtime compatibility libs under `/usr/lib/cutefish-reef/compat` (zero conflicts with Arch system packages)
- **Standalone App Center (`cutefish-appcenter`, EN / PT-BR):**
  - **Cache-first remote catalog:** instant startup (~12 ms) with background sync from [`catalog/apps.json`](https://raw.githubusercontent.com/mmlo/cutefish-arch/main/catalog/apps.json)
  - **Android (Waydroid) & Windows (Wine 11 WoW64):** on-demand install, native double-click `.apk` GUI installer and `.exe`/`.msi` runner (enabled only when Waydroid/Wine is installed)
  - **Rich store experience across all tabs:** explicit **Featured** highlights headers in **Pacman** (`archlinux-appstream-data` icons & previews), **AUR** (live votes & popularity), and **macOS** (Reef-verified + top 30d Homebrew Cask installs), plus an **App Details modal** with 64×64 icons, full descriptions, license/size/votes metadata, website link, and a **screenshot carousel**
  - **macOS (Reef / Homebrew Cask) tab:** built-in search across 3,900+ Homebrew Cask apps (`formulae.brew.sh/api/cask.json`), automatic Intel `x86_64`/Universal release selection, `.dmg`/`.zip`/`.pkg` extraction into `/Applications`, Mach-O & `reef --list-missing` verification, and unified `macOS` filter in **Installed** & **Updates**
  - **Updates & unified Installed tabs:** dynamic filters (`All | Android | Windows | macOS | Packages`) covering catalog apps, sideloaded `.apk` files, Aurora/F-Droid installs, Wine apps, and `/Applications/*.app` macOS bundles
  - **Direct AUR `rpc/v5` search:** IPv6/Happy Eyeballs support plus automatic `git clone` + `makepkg` fallback on HTTP 429 rate limits
  - **Hardened security:** privileged actions isolated behind `pacman-wrapper.sh`
- **2-in-1 / Tablet support (e.g. One-Netbook T1):**
  - **Auto-rotation (`iio-sensor-proxy` + `cutefish-autorotate`):** active only when an accelerometer is present (0% CPU on desktops/VMs), rotation lock via `cutefish-rotate-lock` or OSK `⟳` button, axis offset via `~/.config/cutefish/autorotate.offset`
  - **Virtual Keyboard (`cutefish-osk`):** focus-safe floating touch keyboard injecting real kernel key events via `/dev/uinput` across Wayland, XWayland, Firefox, Waydroid, and Wine
  - **Hardware & Stylus:** `thermald` (Intel), `alsa-ucm-conf` + `sof-firmware` + PipeWire, `fprintd` (fingerprint), native Firefox touch gestures (`MOZ_USE_XINPUT2=1`), **Xournal++** and **Rnote** in App Center, and `cutefish-tablet-check` diagnostics

### Beta 1 Notes

- **Intel & AMD GPUs:** work out of the box (Mesa + Vulkan + VA-API).
- **NVIDIA GPUs:** boot with open-source `nouveau` on Live media; after installing to disk, install `nvidia-open` (or `nvidia`) from the App Center's **Pacman** tab.
- **Printing (CUPS):** not preinstalled in Beta 1; install `cups` on demand from the App Center.
- **USB Boot:** hybrid UEFI/BIOS ISO (Fedora Media Writer, GNOME Disks, Rufus DD mode, BalenaEtcher, Ventoy). Disable **Secure Boot** in UEFI before booting.

---

## Português (BR)

Versão do **Cutefish Desktop Environment** rodando sobre **Arch Linux**, mantendo fidelidade total ao visual, stack nativa e experiência oficial do Cutefish — agora com **Reef** (compatibilidade nativa com apps macOS `.app`/`.dmg`/`.pkg` pré-instalado), loja de aplicativos independente com suporte a Arch Linux, AUR, Android, Windows e tablets 2-em-1.

### Arquitetura de Repositórios

O `cutefish-settings` e todos os demais ~20 componentes oficiais são compilados **diretamente do upstream [`cutefishos/*`](https://github.com/cutefishos)**, sem patches. Apenas os módulos abaixo são mantidos para a edição Arch Linux:

| Repositório | Função |
|---|---|
| [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) | Build da ISO (`archiso`), catálogo remoto (`catalog/apps.json`), wrappers endurecidos, ferramentas 2-em-1 e scripts de automação |
| [`mmlo/cutefish-appcenter`](https://github.com/mmlo/cutefish-appcenter) | Aplicativo independente **Central de Aplicativos** em C++20/`CutefishToolkit` (Pacman, AUR, npm, Android/Waydroid, Windows/Wine, macOS/Reef Homebrew Cask, EN/PT-BR) |
| [`mmlo/cutefish-compositor`](https://github.com/mmlo/cutefish-compositor) | Fork de `cutefishos/cutefish-compositor` — 4 atalhos padrão (`Win+Shift+Enter`, `Ctrl+Shift+F`, `Win+Shift+/`, `Win+Enter`) com navegador padrão dinâmico |
| [`mmlo/cutefish-installer`](https://github.com/mmlo/cutefish-installer) | Fork de `cutefishos/cutefish-installer` — suporte completo ao Arch Linux (`airootfs.sfs`, `/etc/locale.conf`, grupo `wheel`, `pacman-key`, `mkinitcpio -P`, GRUB UEFI/BIOS) |

### Diferenciais desta versão

- **Base Arch Linux** com `[multilib]` habilitado, `pacman`, `yay` (AUR), `pacman-contrib` (`checkupdates`), `zram-generator` (swap comprimido em `zstd` + tuning de `sysctl`) e binários/bibliotecas do Cutefish otimizados com `strip`
- **Stack oficial do Cutefish (atualizada com commits de 02/12/2026):** `cutefish-dm` (login nativo), Plymouth `cutefish-logo` com selo *"▲ Arch Linux Edition"*, tema oficial do GRUB, notificações em vidro flutuante, painel de Permissões no Gerenciador de Arquivos, Terminal com `libghostty-vt`, Relógio & Utilitário de Disco, ícone dinâmico do Calendário, fontes oficiais (Inter OTF + Noto Mono) e `cutefish-settings` 100% original do upstream
- **Reef — Compatibilidade com apps macOS (pré-instalado out-of-the-box):** carregador Mach-O nativo, frameworks clean-room Cocoa/AppKit/SwiftUI/Metal (`BSD-3-Clause`), `cutefish-webkit`, montagem de `.dmg` via `org.cutefish.Mounts1`, instalador `.pkg` e pastas `/Applications` e `/Volumes` prontas, com runtime de compatibilidade isolado em `/usr/lib/cutefish-reef/compat` (zero conflito com bibliotecas do Arch)
- **Central de Aplicativos independente (`cutefish-appcenter`, EN / PT-BR):**
  - **Catálogo remoto (*cache-first*):** carrega instantaneamente (~12 ms) e sincroniza em background a partir de [`catalog/apps.json`](https://raw.githubusercontent.com/mmlo/cutefish-arch/main/catalog/apps.json)
  - **Compatibilidade Android (Waydroid) & Windows (Wine 11 WoW64):** instalação sob demanda, duplo clique nativo em `.apk` (interface gráfica do App Center) e `.exe`/`.msi` (ativados apenas quando Waydroid/Wine estiver instalado)
  - **Experiência completa de loja em todas as abas:** cabeçalhos explícitos de **Destaques** em **Pacman** (ícones e prints via `archlinux-appstream-data`), **AUR** (ranking real de votos/popularidade) e **macOS** (verificados no Reef + top 30d do Homebrew Cask), além de **modal de Detalhes** ao clicar em qualquer app com ícone 64×64, descrição completa, licença/tamanho/votos, link do site oficial e **carrossel de capturas de tela**
  - **Aba macOS (Reef / Homebrew Cask):** busca direta em mais de 3.900 apps do Homebrew Cask (`formulae.brew.sh/api/cask.json`), seleção automática de builds Intel `x86_64`/Universal, montagem/extração automática de `.dmg`/`.zip`/`.pkg` em `/Applications`, validação Mach-O + `reef --list-missing` e suporte em **Instalados** e **Atualizações**
  - **Aba Atualizações & Aba Instalados unificada:** filtros dinâmicos (`Todos | Android | Windows | macOS | Pacotes`) permitindo desinstalar inclusive `.apk`, `.exe` e `.app` instalados manualmente fora do catálogo
  - **Busca AUR direta via `rpc/v5`:** suporte a IPv6/Happy Eyeballs e fallback automático via `git clone` + `makepkg` caso o IPv4 sofra rate limit (HTTP 429)
  - **Segurança:** privilégios isolados via `pacman-wrapper.sh`
- **Suporte 2-em-1 / Tablets (ex.: One-Netbook T1):**
  - **Auto-rotação (`iio-sensor-proxy` + `cutefish-autorotate`):** ativa automaticamente apenas quando há acelerômetro (0% CPU em desktops/VMs); trava rápida via `cutefish-rotate-lock` ou botão `⟳` do teclado virtual; ajuste de eixo via `~/.config/cutefish/autorotate.offset`
  - **Teclado Virtual (`cutefish-osk`):** teclado touch flutuante no Launcher que não rouba foco e injeta teclas via `/dev/uinput` em apps Wayland, XWayland, Firefox, Waydroid e Wine
  - **Touchscreen, caneta stylus e biometria:** `thermald` (Intel), `alsa-ucm-conf` + `sof-firmware` + PipeWire, `fprintd`, gestos touch no Firefox (`MOZ_USE_XINPUT2=1`), **Xournal++** e **Rnote** na loja e diagnóstico `cutefish-tablet-check`

### Notas da Beta 1

- **GPUs Intel e AMD:** funcionam out-of-the-box (Mesa + Vulkan + VA-API).
- **GPUs NVIDIA:** iniciam com driver livre `nouveau` na sessão Live; após instalar no disco, recomenda-se instalar `nvidia-open` (ou `nvidia`) pela aba **Pacman** da Central de Aplicativos.
- **Impressoras (CUPS):** não pré-instalado na ISO Beta 1; instalável sob demanda (`cups`) pela Central de Aplicativos.
- **Boot via pendrive:** ISO híbrida UEFI/BIOS (Fedora Media Writer, Discos/GNOME Disks, Rufus modo DD, BalenaEtcher ou Ventoy). Desative o **Secure Boot** na UEFI antes de iniciar.

---

## Build & Test ISO

```bash
# Inside the Arch build VM:
bash ~/build-iso-in-vm.sh

# On host (boot a clean 40 GB virtual disk):
bash vm-arch/test-iso.sh
```

---

<sub>Cutefish OS Arch Linux Port maintained by [`@mmlo`](https://github.com/mmlo) · [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) · [`mmlo/cutefish-appcenter`](https://github.com/mmlo/cutefish-appcenter)</sub>
