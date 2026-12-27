#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="/etc/xdg/quickshell/caelestia"

FILES=(
    "modules/bar/components/StatusIcons.qml"
    "modules/bar/popouts/Content.qml"
    "modules/dashboard/Performance.qml"
    "modules/launcher/AppList.qml"
    "modules/launcher/Content.qml"
    "modules/launcher/ContentList.qml"
    "modules/launcher/WallhavenView.qml"
    "modules/launcher/items/ProcessItem.qml"
    "modules/launcher/items/WallhavenItem.qml"
    "modules/launcher/items/WallpaperItem.qml"
    "modules/launcher/services/Actions.qml"
    "modules/launcher/services/Processes.qml"
    "modules/launcher/services/Wallhaven.qml"
)

cd "$REPO_DIR"

if [[ "${1:-}" != "--no-sync" ]]; then
    echo "==> Fetching upstream/main..."
    git fetch upstream

    echo "==> Merging upstream/main into $(git branch --show-current)..."
    git merge upstream/main

    echo "==> Pushing to origin..."
    git push origin "$(git branch --show-current)"
fi

echo "==> Deploying ${#FILES[@]} custom files to $TARGET_DIR..."
for f in "${FILES[@]}"; do
    sudo install -Dm644 "$REPO_DIR/$f" "$TARGET_DIR/$f"
done

echo "==> Done! Restart Caelestia Shell to apply changes:"
echo "    pkill -x qs; caelestia shell -d"
