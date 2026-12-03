{pkgs, ...}: {
  packages = with pkgs; [
    gh
    udisks2
  ];

  scripts = {
    fetch.exec =
      # bash
      ''
        set -euo pipefail
        RUN_ID=$(gh run list --commit "$(git rev-parse HEAD)" --json databaseId -q '.[0].databaseId')

        [ -z "''${RUN_ID:-}" ] && echo "No workflow run found (did you git push?)" && exit 1
        while [ "$(gh run view "$RUN_ID" --json status -q .status)" != "completed" ]; do
          printf "."
          sleep 3
        done
        [ "$(gh run view "$RUN_ID" --json conclusion -q .conclusion)" != "success" ] && echo "Build failed" && exit 1

        rm -rf /tmp/zmk-fw
        gh run download "$RUN_ID" -D /tmp/zmk-fw | cat
      '';

    flash.exec =
      # bash
      ''
        set -euo pipefail
        FILE=$(find /tmp/zmk-fw -name "sofle_choc_pro_bt_''${1:-}.uf2" 2>/dev/null | head -n1)
        DEV="''${2:-}"

        if [ -z "$FILE" ] || [ ! -b "$DEV" ]; then
          echo "Usage: flash <target> <device>"
          echo && echo "Available targets:"
          find /tmp/zmk-fw -name "*.uf2" 2>/dev/null | sed -E 's|.*/sofle_choc_pro_bt_(.*)\.uf2|  \1|' | sort
          exit 1
        fi

        udisksctl mount --no-user-interaction -b "$DEV" >/dev/null 2>&1 || true
        cp "$FILE" "$(lsblk -no MOUNTPOINT "$DEV" | head -n1)/"
        echo "Flashed $(basename "$FILE") to $DEV"
      '';
  };
}
