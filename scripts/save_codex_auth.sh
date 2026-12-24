#!/usr/bin/env bash
# Если Codex продлил вход во время прогона — записать новый auth.json в секрет GitHub. Содержимое нигде не печатается.
set -uo pipefail
f="$HOME/.codex/auth.json"; old="$RUNNER_TEMP/codex.sha"
[ -f "$f" ] && [ -f "$old" ] || exit 0
[ "$(sha256sum "$f" | cut -d' ' -f1)" = "$(cat "$old")" ] && { echo "Вход не менялся"; exit 0; }
jq -e '.tokens.refresh_token // empty | length > 0' "$f" > /dev/null 2>&1 || { echo "Файл входа неполный — не сохраняю"; exit 0; }
if [ -n "${GH_TOKEN:-}" ]; then
  for i in 1 2 3; do
    gh secret set CODEX_AUTH_JSON --env github-pages --repo "$GITHUB_REPOSITORY" < "$f" && { echo "Обновлённый вход сохранён"; exit 0; }
    sleep "${RETRY_SLEEP:-5}"
  done
fi
python -m src.audit notify "Вход ChatGPT продлился, но не сохранился в GitHub: проверь секрет SECRETS_WRITE_TOKEN. Иначе ChatGPT скоро выпадет из совета."
exit 1
