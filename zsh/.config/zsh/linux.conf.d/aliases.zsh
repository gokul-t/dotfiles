# Open a file or URL with the desktop's default handler.
#
# This used to be `alias open='xdg-open &>/dev/null'`. The redirect hid every
# error, so a cancelled picker, an unregistered MIME type, or a bad path all
# looked like success. It is now a function so the failure paths can report.
#
# zsh refuses to define a function over an existing alias, so drop the old one.
unalias open 2>/dev/null

open() {
  local -a files
  [[ $1 == -- ]] && shift
  if (( $# )); then
    files=( "$@" )
  else
    # zsh does not word-split $(...), so split the newline-separated picks
    # explicitly and quote them to survive spaces in paths.
    files=( ${(f)"$(fzf -m --walker=file,dir,follow,hidden)"} )
  fi

  (( $#files )) || { print -ru2 -- "open: nothing selected"; return 130; }

  local file ret=0
  for file in "${files[@]}"; do
    if [[ ! -e $file ]]; then
      print -ru2 -- "open: no such file: $file"
      ret=1
      continue
    fi
    # xdg-open has no `--`, so protect paths that would parse as an option.
    [[ $file == -* ]] && file="./$file"
    xdg-open "$file" || ret=1
  done
  return $ret
}
