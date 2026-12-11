#!/bin/sh
# Публикация собранного калькулятора на GitHub Pages (в этот репозиторий).
#
#   ./publish.sh <папка репозитория калькулятора> [имя папки сайта]
#
# Имя папки сайта по умолчанию — имя репозитория калькулятора на GitHub;
# сайт открывается по адресу https://savage070l.github.io/<имя>/.
# Что копируется:
#   калькуляторы на Vite  — <репо>/docs/  (сначала npm run build:pages);
#   nsj-form-preview      — <репо>/dist/  (сначала npm run build);
#   nsj-*-calc            — сам репозиторий без .git и .github.
# usd-rate.json не трогается: курс обновляет бот (.github/workflows/update-usd-rate.yml).
set -eu

SITE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "${1:?Укажите папку репозитория калькулятора}" && pwd)
NAME=${2:-$(git -C "$SRC" remote -v 2>/dev/null \
  | sed -n 's#.*github\.com[:/][Ss]avage070[Ll]/\([^ ]*\) (push)$#\1#p' | sed 's#\.git$##' | head -n 1)}
[ -n "$NAME" ] || { echo "Не нашёл репозиторий GitHub в $SRC — укажите имя папки сайта вторым аргументом" >&2; exit 1; }

case "$NAME" in
  nsj-form-preview) FROM="$SRC/dist/" ;;
  nsj-prolife-calc|nsj-saqtau-invest-calc|nsj-saqtau-senim-calc) FROM="$SRC/" ;;
  *) FROM="$SRC/docs/"
     [ -f "${FROM}index.html" ] && ! grep -q "/$NAME/" "${FROM}index.html" &&
       echo "Внимание: в ${FROM}index.html нет путей /$NAME/ — проверьте --base при сборке" >&2 ;;
esac
[ -f "${FROM}index.html" ] || { echo "Нет ${FROM}index.html — сначала соберите сайт" >&2; exit 1; }

git -C "$SITE" pull -q --rebase --autostash origin main
mkdir -p "$SITE/$NAME"
rsync -a --delete --exclude .git --exclude .github --exclude .gitignore --exclude usd-rate.json \
  "$FROM" "$SITE/$NAME/"

cd "$SITE"
git add -A -- "$NAME"
if git diff --cached --quiet; then
  echo "Без изменений: $NAME"
  exit 0
fi
REV=$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo '?')
git commit -q -m "$NAME: публикация ($REV)"
git push -q origin HEAD:main
echo "Опубликовано: https://savage070l.github.io/$NAME/ — обновится примерно через минуту"
