#!/bin/zsh
# publish            -> push every change in the site to the internet
# publish <file>     -> turn a draft into a post on /writing/, then push
#                       (the title comes from the file name; today's date is used)
# publish --preview  -> view the site on this Mac at http://localhost:4000 first
set -e
SITE="${0:A:h}"
cd "$SITE"

if [[ "$1" == "--preview" ]]; then
  exec /opt/homebrew/lib/ruby/gems/*/bin/jekyll(N[1]) serve --livereload
fi

if [[ -n "$1" ]]; then
  SRC="${1:A}"
  [[ -f "$SRC" ]] || { echo "No such file: $1"; exit 1; }
  TITLE="${${SRC:t}:r}"
  SLUG=$(print -r -- "$TITLE" | iconv -f UTF-8 -t ASCII//TRANSLIT | tr 'A-Z' 'a-z' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')
  DEST="_posts/$(date +%Y-%m-%d)-$SLUG.md"
  [[ -e "$DEST" ]] && { echo "A post already exists at $DEST"; exit 1; }
  if [[ "$(head -1 "$SRC")" == "---" ]]; then
    cp "$SRC" "$DEST"                      # already has its own title/settings
  else
    { print -- "---"; print -r -- "title: \"${TITLE//\"/\\\"}\""; print -- "---"; print; cat "$SRC"; } > "$DEST"
  fi
  echo "New post: $TITLE  ->  lucdodgeterra.com/writing/$SLUG/"
fi

git add -A
if git diff --cached --quiet; then echo "Nothing new to publish."; exit 0; fi
echo "\nThese changes will go live:"; git diff --cached --stat | sed 's/^/  /'
read -q "?Publish? [y/N] " || { echo "\nCancelled - nothing was pushed."; git reset -q; [[ -n "$DEST" ]] && rm -f "$DEST"; exit 0; }
echo
git commit -q -m "${TITLE:+Publish: $TITLE}${TITLE:-Update site}"
git push -q && echo "Done. Live in about a minute."
[[ -n "$SRC" && "$SRC" == "$SITE/drafts/"* ]] && rm "$SRC" && echo "(Removed the draft; the post is now in _posts/.)"
exit 0
