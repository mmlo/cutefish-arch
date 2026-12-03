# Cutefish OS (Arch Linux) — Beta 1

Versão do **Cutefish Desktop Environment** rodando sobre **Arch Linux**, mantendo fidelidade total ao visual, stack nativa e experiência oficial do Cutefish, somada a uma loja de aplicativos independente com suporte a Arch Linux, AUR, Android e Windows.

> ### ⬇️ Download — Beta 1 (`2026.12.02`)
> - **[Baixar ISO direta (2,3 GB — x86_64 UEFI/BIOS)](https://huggingface.co/datasets/mmlo/cutefish-arch-iso/resolve/main/beta1/cutefish-arch-2026.12.02-x86_64.iso?download=true)**
> - **[Ver Release `v0.1-beta1` & Notas de Lançamento](https://github.com/mmlo/cutefish-arch/releases/tag/v0.1-beta1)** · **[SHA256SUMS.txt](https://huggingface.co/datasets/mmlo/cutefish-arch-iso/resolve/main/beta1/SHA256SUMS.txt?download=true)**

## Arquitetura de Repositórios

O `cutefish-settings` e todos os demais ~20 componentes oficiais são compilados **diretamente do upstream [`cutefishos/*`](https://github.com/cutefishos)**, sem patches. Apenas os módulos abaixo são mantidos para a edição Arch Linux:

| Repositório | Função |
|---|---|
| [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) | Build da ISO (`archiso`), catálogo remoto (`catalog/apps.json`), wrappers endurecidos e scripts de automação |
| [`mmlo/cutefish-appcenter`](https://github.com/mmlo/cutefish-appcenter) | Aplicativo independente **Central de Aplicativos** em C++20/`CutefishToolkit` (Pacman, AUR, npm, Android/Waydroid, Windows/Wine, EN/PT-BR) |
| [`mmlo/cutefish-compositor`](https://github.com/mmlo/cutefish-compositor) | Fork de `cutefishos/cutefish-compositor` — 4 atalhos padrão (`Win+Shift+Enter`, `Ctrl+Shift+F`, `Win+Shift+/`, `Win+Enter`) com navegador padrão dinâmico |
| [`mmlo/cutefish-installer`](https://github.com/mmlo/cutefish-installer) | Fork de `cutefishos/cutefish-installer` — suporte completo ao Arch Linux (`airootfs.sfs`, `/etc/locale.conf`, grupo `wheel`, `pacman-key`, `mkinitcpio -P`, GRUB UEFI/BIOS) |

## Diferenciais desta versão

- **Base Arch Linux** com `[multilib]` habilitado, `pacman`, `yay` (AUR) e `pacman-contrib` (`checkupdates`)
- **Stack oficial do Cutefish:** `cutefish-dm` (login nativo), Plymouth `cutefish-logo` com selo *"▲ Arch Linux Edition"*, tema oficial do GRUB, fontes oficiais (Inter OTF + Noto Mono) e `cutefish-settings` 100% original do upstream
- **Central de Aplicativos independente (`cutefish-appcenter`, EN / PT-BR):**
  - **Catálogo remoto (*cache-first*):** carrega instantaneamente do cache local (~12 ms) e sincroniza em background a partir de [`catalog/apps.json`](https://raw.githubusercontent.com/mmlo/cutefish-arch/main/catalog/apps.json)
  - **Compatibilidade Android (Waydroid) & Windows (Wine 11 WoW64):** instalação sob demanda, duplo clique nativo em arquivos `.apk` (via interface gráfica do App Center) e `.exe`/`.msi` (ativados apenas quando Waydroid/Wine estiver instalado)
  - **Aba Atualizações:** verifica updates oficiais (`checkupdates`), AUR (`yay -Qua`), CLIs npm, Android e Windows, com atualização individual ou **Atualizar tudo**
  - **Aba Instalados unificada:** filtros dinâmicos (`Todos | Android | Windows | Pacotes`) permitindo desinstalar inclusive `.apk` e `.exe` instalados fora do catálogo
  - **Busca AUR direta via `rpc/v5`:** suporte a IPv6/Happy Eyeballs e fallback automático via `git clone` + `makepkg` caso o IPv4 sofra rate limit (HTTP 429)
  - **Segurança:** privilégios isolados via `pacman-wrapper.sh` (sem `cp`/`rm`/`tar`/`npm`/`bash` abertos no `sudoers`)

## Notas da Beta 1

- **Hardware suportado out-of-the-box:** GPUs Intel e AMD (Mesa + Vulkan + VA-API), Wi-Fi (`NetworkManager` + `linux-firmware`), Bluetooth (`bluez`), áudio (`PipeWire` + `WirePlumber` + `sof-firmware` + `alsa-ucm-conf`), microcode Intel/AMD e controle térmico Intel (`thermald`).
- **Suporte 2-em-1 / Tablets (ex.: One-Netbook T1):**
  - **Auto-rotação (`iio-sensor-proxy` + `cutefish-autorotate`):** ativa automaticamente apenas quando há acelerômetro (0% CPU em desktops/VMs); trava rápida via `cutefish-rotate-lock` ou botão `⟳` do teclado virtual; ajuste de eixo via `~/.config/cutefish/autorotate.offset`.
  - **Teclado Virtual (`cutefish-osk`):** teclado touch flutuante no Launcher que não rouba foco e injeta teclas via `/dev/uinput` em apps Wayland, XWayland, Firefox, Waydroid e Wine.
  - **Touchscreen, caneta stylus e biometria:** `libinput` + `libwacom`, toque nativo no Firefox (`MOZ_USE_XINPUT2=1`), `fprintd` integrado à página *Impressão Digital*, apps **Xournal++** e **Rnote** na Central de Aplicativos e comando `cutefish-tablet-check` para diagnóstico rápido.
- **GPUs NVIDIA:** iniciam com driver livre `nouveau` na sessão Live; após instalar no disco, recomenda-se instalar `nvidia-open` (ou `nvidia`) pela aba **Pacman** da Central de Aplicativos.
- **Impressoras (CUPS):** não pré-instalado na ISO Beta 1; pode ser instalado sob demanda (`cups`) pela Central de Aplicativos.
- **Apps Android (Waydroid):** utiliza o kernel padrão do Arch Linux (que já inclui `binder` nativo) e imagem LineageOS Vanilla; apps que exigem Google Play Services podem ser instalados via Aurora Store / F-Droid diretamente pela Central.

## Build & Teste da ISO

```bash
# Dentro da VM Arch de build:
bash ~/build-iso-in-vm.sh

# No host (testar a ISO em VM limpa com disco virtual de 40 GB):
bash vm-arch/test-iso.sh
```

---

<sub>Cutefish OS Arch Linux Port mantido por [`@mmlo`](https://github.com/mmlo) · [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) · [`mmlo/cutefish-appcenter`](https://github.com/mmlo/cutefish-appcenter)</sub>
