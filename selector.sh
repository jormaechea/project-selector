#!/bin/bash

DIRNAME=$(dirname $0)

if [ ! -z $BASH_SOURCE ]; then
	DIRNAME=$(dirname $BASH_SOURCE)
fi

BASE_PATH=/var/www

if command -v fzf >/dev/null 2>&1; then

	# Git projects up to 2 levels deep (skips repos nested inside another repo)
	# Runs in bash explicitly so glob behaviour is the same when sourced from zsh
	fzfOutput=$(
		bash -c '
			shopt -s nullglob
			for gitDir in "$1"/*/.git "$1"/*/*/.git; do
				projectDir=${gitDir%/.git}
				parentDir=${projectDir%/*}
				[ "$parentDir" != "$1" ] && [ -e "$parentDir/.git" ] && continue
				echo "${projectDir#$1/}"
			done
		' _ "$BASE_PATH" \
			| sort \
			| fzf \
				--prompt='Select a project: ' \
				--header='enter: cd | tab: open Claude | ctrl-o: open in editor' \
				--scheme=path \
				--height=60% \
				--reverse \
				--expect=ctrl-o,tab \
				--preview="git -C $BASE_PATH/{} -c color.status=always status -sb && echo && git -C $BASE_PATH/{} log --oneline --color=always -10" \
				--preview-window=right,60%
	)

	pressedKey=$(printf '%s\n' "$fzfOutput" | sed -n 1p)
	proyectDirectory=$(printf '%s\n' "$fzfOutput" | sed -n 2p)

	if [ ! -z "$proyectDirectory" ] && [ "$pressedKey" = "ctrl-o" ]; then
		# Editor priority: zed > $VISUAL > $EDITOR > vi
		if command -v zed >/dev/null 2>&1; then
			zed "$BASE_PATH/$proyectDirectory"
		else
			# eval so editors with arguments (ex: "code -w") work
			eval "${VISUAL:-${EDITOR:-vi}} \"\$BASE_PATH/\$proyectDirectory\""
		fi
		proyectDirectory=''
	fi

	unset fzfOutput

else
	node $DIRNAME/index.js
	proyectDirectory=$(cat $DIRNAME/.selected-project 2>/dev/null)
fi

if [ ! -z "$proyectDirectory" ] && [ -d "$BASE_PATH/$proyectDirectory" ]; then
	cd "$BASE_PATH/$proyectDirectory"

	if [ "$pressedKey" = "tab" ]; then
		unset proyectDirectory BASE_PATH pressedKey
		# eval so the `cl` alias is expanded at runtime
		if command -v cl >/dev/null 2>&1; then
			eval cl
		else
			claude
		fi
	fi
fi

unset proyectDirectory BASE_PATH pressedKey
