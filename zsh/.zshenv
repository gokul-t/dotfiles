export AI_CLAUDE_AGENT=claude
export AI_COPILOT_AGENT="copilot --autopilot --model auto"
export AI_OPENCODE_AGENT=opencode

if [[ -d $HOME/Documents/notes ]]; then
 export AI_CLAUDE_AGENT="claude --add-dir ${(q)HOME}/Documents/notes"
 export AI_COPILOT_AGENT="copilot --autopilot --model auto --add-dir ${(q)HOME}/Documents/notes"
fi

export AI_AGENT=$AI_CLAUDE_AGENT

# worktrunk: default LLM commit message generation via Claude Code
export WORKTRUNK_COMMIT__GENERATION__COMMAND="MAX_THINKING_TOKENS=0 claude -p --no-session-persistence --model=haiku --tools='' --safe-mode --setting-sources='user' --system-prompt=''"

for env_file in ~/.config/zsh/env.d/*.zsh(N) ~/.config/zsh/user-env.d/*.zsh(N); do
 source "$env_file"
done

case "$OSTYPE" in
 darwin*)
   for env_file in ~/.config/zsh/darwin.env.d/*.zsh(N) ~/.config/zsh/user-darwin.env.d/*.zsh(N); do
     source "$env_file"
   done
   ;;
 linux*)
   for env_file in ~/.config/zsh/linux.env.d/*.zsh(N) ~/.config/zsh/user-linux.env.d/*.zsh(N); do
     source "$env_file"
   done
   ;;
esac

typeset -U path
