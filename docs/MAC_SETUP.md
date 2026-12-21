# Mac: instalace a ovládání z Windows

Postup od vybaleného Macu po Clauda Code, který na Macu staví aplikaci a Martin ho ovládá z Windows.
Příkazy se spouštějí v Terminálu na Macu, pokud není napsáno jinak. TestFlight navazuje v `docs/TESTFLIGHT.md`.

## 1. Systém

1. Aktualizovat macOS a přihlásit se Apple ID.
2. **Vzdálené přihlášení (SSH):** nabídka Apple → Nastavení systému → Obecné → Sdílení → ⓘ u „Vzdálené
   přihlášení“ (Remote Login) → zapnout, přístup jen pro svůj účet
   ([Apple](https://support.apple.com/guide/mac-help/allow-a-remote-computer-to-access-your-mac-mchlp1066/mac)).
3. **Sdílení obrazovky** (Screen Sharing) zapnout na stejném místě. Z Windows se k němu připojíš VNC
   klientem. V ⓘ u Sdílení obrazovky je potřeba povolit ovládání VNC klientům heslem. Obrazovku potřebuješ
   jen pro kroky v Xcode (první podpis, Archive, Distribute).
4. **Neuspávat:** Nastavení systému → Energie (u notebooku Baterie → Volby) → zakázat automatické uspání.
   Nebo `sudo pmset -c sleep 0` (jen na napájení z adaptéru). Kontrola: `pmset -g`.
5. Jméno Macu v síti: `scutil --get LocalHostName` → připojuješ se na `<jméno>.local`.

## 2. Nástroje

1. **Xcode 26 nebo novější** z App Storu, jednou spustit. Pak:
   ```sh
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -license accept
   xcodebuild -runFirstLaunch
   xcodebuild -downloadPlatform iOS
   xcodebuild -downloadPlatform watchOS
   ```
2. **Homebrew** podle [brew.sh](https://brew.sh) a pak udělat, co instalátor vypíše v „Next steps“ (cesta
   v `~/.zprofile`). Potom:
   ```sh
   brew install xcodegen node tmux
   xcodegen --version
   ```
   CI používá XcodeGen ve verzi `XCODEGEN_VERSION` z `.github/workflows/ci-apple.yml`, Homebrew dá
   nejnovější. Když se projekt na Macu chová jinak než v CI, stáhni přesně verzi z CI (krok „Install XcodeGen“).
3. **Claude Code** ([návod](https://code.claude.com/docs/en/setup)):
   ```sh
   curl -fsSL https://claude.ai/install.sh | bash
   ```
   Otevřít nový terminál, `claude --version`, pak `claude` a přihlásit se.
4. **MCP server pro Xcode.** Projekt dřív nesl název XcodeBuildMCP, teď se jmenuje MobileBuildMCP
   (xcodebuildmcp.com přesměruje na mobilebuildmcp.com). Potřebuje macOS 14.5+, Xcode 16+ a Node 18+
   ([MobileBuildMCP](https://github.com/getsentry/MobileBuildMCP)). V repu (krok 3):
   ```sh
   claude mcp add MobileBuildMCP -- npx -y mobilebuildmcp@latest mcp
   ```

## 3. Repo

1. `git config --global user.name "…"` a `user.email`.
2. Klonovat:
   ```sh
   git clone https://github.com/vaduram/FootballBuddy.git ~/FootballBuddy
   ```
   Na dotaz na heslo zadat stejný druh PAT jako na Windows (fine-grained, jen toto repo: Contents, Actions
   a Workflows čtení i zápis). Git na Macu si ho uloží do klíčenky. Stejný token používá `scripts/ci.sh`.
3. Ověřit, že všechno staví (stejné příkazy jako CI):
   ```sh
   cd ~/FootballBuddy
   swift test --package-path Packages/AppCore
   xcodegen generate
   xcodebuild -project FootballBuddy.xcodeproj -scheme iOSApp -destination 'generic/platform=iOS Simulator' \
     -derivedDataPath build CODE_SIGNING_ALLOWED=NO build
   mkdir -p shots
   bash scripts/sim-screenshot.sh build/Build/Products/Debug-iphonesimulator/iOSApp.app \
     com.martin.footballbuddy iPhone shots/ios today
   ```

## 4. Ovládání z Windows

1. SSH klíč (PowerShell na Windows):
   ```powershell
   ssh-keygen -t ed25519
   type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh <účet>@<jméno>.local "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
   ```
2. **Varianta A, VS Code:** rozšíření Remote - SSH → Connect to Host → `<účet>@<jméno>.local` → otevřít
   `~/FootballBuddy` → v terminálu `claude`.
3. **Varianta B, terminál:** `ssh <účet>@<jméno>.local`, pak `tmux new -A -s fb`, `cd ~/FootballBuddy`, `claude`.
   Odpojení `Ctrl+B` a `D`, Claude běží dál. Návrat stejným `tmux new -A -s fb`.
4. Podepsaný build přes SSH může selhat na zamčené klíčence. Pomůže
   `security unlock-keychain ~/Library/Keychains/login.keychain-db`. Builds pro simulátor podpis nepotřebují.

## 5. Po instalaci

- **Na vlastní iPhone a hodinky i bez placeného účtu:** Xcode → Settings → Accounts → bezplatné Apple ID,
  v projektu vybrat „Personal Team“ a spustit na připojeném iPhonu. Build platí 7 dní (CLAUDE.md, „Instalace
  na zařízení“). Které schopnosti bezplatný účet podepíše (App Group pro widgety, HealthKit), zatím nikdo
  neověřil. Apple to uvádí v tabulce
  [Supported capabilities](https://developer.apple.com/help/account/reference/supported-capabilities-ios).
- Screenshoty a kontrola obrazovek („smyčka B“) poběží na simulátoru na Macu. `ci-apple.yml` zůstává
  jako kontrola.
- **Soukromé repo** (CLAUDE.md, „Repo“): macOS běhy CI pak nejsou zdarma. GitHub Free má v ceně asi 190 macOS
  minut měsíčně a běh se spustí jen s `paid_run` (CLAUDE.md, kapitola o CI). Kdy repo přepnout, rozhoduje Martin.
- **Claude na Macu nemá paměť z Windows.** Pravidla spolupráce, která zatím zná jen Claude na Windows, je
  potřeba před přechodem přenést do `CLAUDE.md`.
- Dál podle `docs/TESTFLIGHT.md`.

## 6. Nová verze z GitHubu

```sh
bash ~/FootballBuddy/scripts/mac-update.sh
```

Skript stáhne novou verzi (`git pull`) a znovu vygeneruje `FootballBuddy.xcodeproj`. Bez toho Xcode nevidí
nové soubory. Tým a přejmenované bundle id komplikace nastavené v Xcode si přečte ze starého projektu
a uloží do `~/.footballbuddy-signing` (mimo repo), takže po generování zůstanou.
Když XcodeGen na Macu chybí, stáhne verzi z CI do `~/xcodegen-dist`. Pak v Xcode jen Run.
