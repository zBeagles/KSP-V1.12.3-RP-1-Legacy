# .ks formatting guide

This is the one place for formatting rules. Write your own under **My rules**; they override everything below it.

## My rules

_None yet. Type rules here in plain words, or name an example `.ks` file to copy the style of._

## Inferred from the existing scripts (correct as needed)

Only lines that a pull request adds or changes are judged. Existing code is left alone.

### Checked automatically on every pull request (`check.py`)

1. Indent with tabs, never spaces.
2. No spaces or tabs at the end of a line.
3. `{` goes on the same line as `if`, `else`, `until`, `for` or `function`. The library load loop (`+ gv_ext)` then `{`) is allowed.
4. A new function in `Library/` is named `ff_...` (called from outside) or `hf_...` (helper).
5. Files are UTF-8 without a byte order mark.

### Checked only when Claude reviews

6. Global names use `gl_` (lock or value), `gv_` (variable) or `sv_` (ship variable).
7. A `runMode` block opens with `if runMode = X.1 {`, prints the runmode and sets the next one.
8. Shared code goes into the existing `Library/` files, in their style. No new library files.
9. A library file keeps its header list of functions up to date.
10. Comments use `//`. Keep the `/////` banner lines between library functions.
11. Keyword case follows the surrounding code. The scripts mix `set`, `Set` and `SET`, so none is required.

Not required: a final newline, a maximum line length, or `@LAZYGLOBAL OFF`.
