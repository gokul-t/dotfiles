# Neovim (LazyVim)

LazyVim configuration. Customizations live in:

- `lua/config/{options,keymaps}.lua` — options and keymaps
- `lua/plugins/` — plugin specs and overrides
- `lazyvim.json` — enabled LazyVim extras
- `lazy-lock.json` — pinned plugin versions

Targets Neovim 0.13+. Java and Cucumber share `lua/project/context.lua`: the
nearest build identifies the module; Gradle settings and Maven reactor/wrapper
anchors identify its workspace. Discovery stays inside the Git checkout
(including worktrees), or the home/filesystem boundary when outside Git.
Independent nested builds stay separate, and executable wrappers take
precedence over tools on PATH.

JDK discovery runs only when Java tooling needs it. Installed JDKs and per-project
mise selections are cached; common mise configuration changes invalidate the
project selection. Use `:JavaJdkRefresh` after installing a JDK or changing
nonstandard mise configuration. New attachments/tasks use the refreshed
selection; existing Java servers must be restarted to change their JVM.

### Java troubleshooting

Run `:checkhealth java` from a Java buffer to see the detected project
root, task JDK, attached JDTLS root and launcher, configured runtimes, and
Mason package status. A launcher may be undetermined when JDTLS uses a
wrapper. A missing Mason package does not rule out a separately installed tool.
If the root is unexpected, check the project's build files and wrappers. If
the JDK is missing or unexpected, check `JAVA_HOME` and the project's mise
selection, then use `:JavaJdkRefresh`; restart the Java server to apply changes
to an existing attachment. If JDTLS is not attached, open a Java file and
check `:LspInfo` and `:Mason`.

Java tests use Neotest (including a separate Cucumber adapter); Java debugging
uses nvim-dap, and Overseer provides Maven and Gradle tasks. A healthy report
does not verify that a project imported successfully or that tests and
debugging work.

Neotest's Java adapter only checks `.java` files, avoiding expensive Java test
checks for payload files; Cucumber discovery yields between feature files.

Cucumber Scenario Outlines retain one Neotest test per Examples data row,
including multiple Examples blocks. Runs use an isolated JSON report to match
results by feature path and source line, not scenario names. Fresh, unambiguous
JUnit XML remains a compatibility fallback. Build/report failures expose the
process output instead of silently losing results. Per-test output includes
step/hook details and the full process log's path; file/outline output keeps
the full console output without duplicating it for every example.
Feature discovery recognizes English and the German, Spanish, French, Italian,
Dutch, and Portuguese dialects when declared with a `# language:` directive.
Runner discovery and project JDK lookup for Cucumber runs happen asynchronously
so Neovim remains responsive. `<leader>tS` also cancels a run while it is
preparing.

The JSON formatter is added at runtime without editing project files. Existing
annotation formatters, `cucumber.properties` plugin settings and
`CUCUMBER_PLUGIN` are retained; add any other required formatters with
`vim.g.cucumber_plugins = { "pretty", "html:target/cucumber.html" }`.

Overseer's built-in npm/package-manager, Cargo and Make providers supply their
task menus; hooks retain docked output. A small fallback handles `makefile` and
`GNUmakefile`, which the built-in provider does not discover. Java custom-task
arguments support quotes and escapes but never shell expansion. Cargo now
follows upstream workspace/default-member semantics instead of always forcing
`--workspace`; choose a workspace task when offered.
