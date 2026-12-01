# Cutefish OS (Arch Linux)

Versão do **Cutefish Desktop Environment** rodando sobre **Arch Linux**, mantendo fidelidade total ao visual, stack nativa e experiência da distribuição oficial do Cutefish, com adições voltadas para produtividade e facilidade de uso.

## Arquitetura de Repositórios

Apenas os 3 componentes modificados possuem forks próprios (branch padrão `arch`, mantendo `main` sincronizada com o upstream `cutefishos/*`). Todos os demais ~19 repositórios são compilados diretamente do upstream `cutefishos`.

| Repositório | Função |
|---|---|
| [`mmlo/cutefish-arch`](https://github.com/mmlo/cutefish-arch) | Build da ISO (`archiso`), catálogo remoto do App Center (`catalog/apps.json`), wrappers/sudoers e scripts de automação |
| [`mmlo/cutefish-settings`](https://github.com/mmlo/cutefish-settings) | Fork de `cutefishos/settings` — **App Center** (catálogo remoto, aba **Atualizações**, Pacman/AUR, EN/PT-BR) + atalhos editáveis em *Configurações → Atalhos* |
| [`mmlo/cutefish-compositor`](https://github.com/mmlo/cutefish-compositor) | Fork de `cutefishos/cutefish-compositor` — 4 atalhos padrão (`Win+Shift+Enter`, `Ctrl+Shift+F`, `Win+Shift+/`, `Win+Enter`) com navegador padrão dinâmico |
| [`mmlo/cutefish-installer`](https://github.com/mmlo/cutefish-installer) | Fork de `cutefishos/cutefish-installer` — suporte ao Arch Linux (`airootfs.sfs`, `/etc/locale.conf`, grupo `wheel`, `mkinitcpio -P`, `grub-install`/`grub-mkconfig`) |

## Diferenciais desta versão

- **Base Arch Linux** com suporte nativo a `pacman`, `yay` (AUR) e `pacman-contrib` (`checkupdates`)
- **Stack oficial do Cutefish:** `cutefish-dm` (login nativo), Plymouth `cutefish-logo`, tema oficial do GRUB (`800x600`, `timeout=1` oculto), fontes oficiais (Inter OTF + Noto Mono) e menu global no Firefox
- **App Center integrado às Configurações (EN / PT-BR):**
  - **Catálogo remoto (*cache-first*):** carrega instantaneamente do cache local e sincroniza em background a partir de [`catalog/apps.json`](https://raw.githubusercontent.com/mmlo/cutefish-arch/main/catalog/apps.json)
  - **Aba Atualizações:** checa updates oficiais (`checkupdates`), AUR (`yay -Qua`) e CLIs npm (`npm outdated -g`), exibe contador na aba, destaca apps curados com update disponível e oferece **Atualizar tudo** (com `pacman -Syu` completo)
  - **Instalados / Pacman / AUR:** busca virtualizada com proteção contra remoção de pacotes essenciais do sistema
- **Atalhos padrão (editáveis em *Configurações → Atalhos → Geral*):**
  - `Win + Shift + Enter` — Abrir navegador padrão
  - `Ctrl + Shift + F` — Abrir gerenciador de arquivos
  - `Win + Shift + /` — Abrir 1Password
  - `Win + Enter` — Abrir terminal

## Atualizando o catálogo de apps remotamente

Basta editar `catalog/apps.json` neste repositório. Apps declarativos (`"source": "pacman" | "aur" | "npm"` + `"package"`) são detectados, baixados com ícone e instalados automaticamente pelo App Center sem recompilar nada.

## Build & Teste da ISO

```bash
# Dentro da VM Arch de build:
bash ~/build-iso.sh

# No host (testar a ISO em VM limpa com disco virtual de 40 GB):
bash scripts/test-iso.sh
```
