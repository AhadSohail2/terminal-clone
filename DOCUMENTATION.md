# TerminalClone — Student Documentation

This guide explains **what each part of the project does** and **how the pieces connect**, so you can read the code with confidence and use it for a course project.

---

## 1. What this program does

Your program is a **mini shell**: it prints a prompt, reads a line you type, splits it into words, and either:

- runs one of **your custom commands** (written in C++), or  
- passes the whole line to the **real operating system shell** using `system()`.

It is **not** a full terminal (no pipes like `|`, no redirection like `>`). That keeps the code small and easy to follow.

---

## 2. Big picture: how data flows

```mermaid
flowchart LR
    A[You type a line] --> B[Terminal::run]
    B --> B2[Save line in history]
    B2 --> C[Parser::parse]
    C --> D[Command name + args]
    D --> E[Executor::execute]
    E --> F{Known command?}
    F -->|yes| G[C++ code runs it]
    F -->|no| H[system whole line]
```

**In words:**

1. **`main.cpp`** creates a **`Terminal`** object and calls **`run()`**.
2. **`Terminal`** reads one line with **`getline`**. If the line is not empty, it **adds that line to `history_`** (so **`history`** and **`clear history`** can work later).
3. **`Parser`** builds a **`Command`**: the **first word** is **`name`**, every **following word** is pushed into **`args`**.
4. **`Executor`** looks at **`cmd.name`** and sometimes **`cmd.args[0]`**, **`cmd.args[1]`**, … to recognize **multi-word commands** like **`show files`** or **`create file`**. If nothing matches, it rebuilds the original line and calls **`system()`**.

---

## 3. Startup welcome screen

When **`Terminal::run()`** starts, it runs **before** the main command loop:

1. **`showStartupBanner()`** — prints a **double-line Unicode box** (`╔` `═` `╗`, `║`, `╚` `╝`) with **yellow** borders and **bright white** text (ANSI colors), containing:
   - **Smart Interactive Terminal v1.0**
   - **GIKI · OOP Lab · 2nd Semester**
2. **`askUserName()`** — prints **`Enter your name:`** in **green** and reads your name with **`getline`**.  
   If you press Enter with an empty line, it uses **`USER`** from the environment, or **`Guest`** if **`USER`** is not set.
3. **`showWelcomeBanner()`** — prints a second colored box with the project title and **OOP Based Console Application** / **GIKI · Computer Engineering · OOP Lab**.
4. **`printStatusLines()`** — prints **Logged in as** (green label, white name), **Working dir:** (green label, yellow path) using **`std::filesystem::current_path()`**, then a **cyan** line suggesting **`help`**. Each block ends with **` \033[0m`** (reset).

After that, the shell uses a **colorful prompt**: magenta brackets, **yellow** user name, **`]@SIT`** in magenta, then a **green** **`>`**.

The box-drawing helpers live in **`Terminal.cpp`** (they are plain **`std::cout`**). Your terminal font must support **UTF-8** so the borders line up.

---

## 4. Why four classes? (Object-oriented design)

| Class | Role | Analogy |
|--------|------|--------|
| **`Terminal`** | The **user interface loop**: prompt, input, history list, parser, executor. | The “face” of the shell. |
| **`Parser`** | **Text processing**: one string → words. | Turns a sentence into tokens. |
| **`Command`** | **Data container**: first word + the rest as a vector. | What you understood from the line. |
| **`Executor`** | **Actions**: run built-ins, custom commands, or **`system()`**. | The “brain” that decides what runs. |

Each class has **one main idea**, so you can change parsing without breaking execution, and add commands mostly inside **`Executor`**.

---

## 5. Multi-word commands (important for beginners)

Many commands use **two or more words**. The **`Parser` does not treat them as one string** — it still splits on spaces.

**Example:** you type:

```text
show files
```

The **`Command`** looks like this:

| Field | Value |
|--------|--------|
| **`name`** | `"show"` |
| **`args`** | `{ "files" }` |

So in **`Executor`**, you recognize **`show files`** with:

- **`cmd.name == "show"`** and  
- **`cmd.args` is not empty** and **`cmd.args[0] == "files"`**

Another example:

```text
create file notes.txt
```

| **`name`** | **`args`** |
|-------------|------------|
| `"create"` | `{ "file", "notes.txt" }` |

Here the “real” command is **`create` + `file`**, and **`notes.txt`** is the **file name** ( **`cmd.args[1]`** ).

**Rule of thumb:** the **first word** is always **`cmd.name`**. The **rest** are **`cmd.args`**, in order. Your **`Executor`** checks **`name`** and **`args`** to rebuild what the user meant.

---

## 6. File-by-file guide

### `main.cpp`

- Creates **`Terminal terminal`**
- Calls **`terminal.run()`**
- Returns `0` when the program ends normally

---

### `Command.h`

Defines **`Command`**:

- **`std::string name`** — first word on the line.
- **`std::vector<std::string> args`** — all remaining words.

The **`Command`** object only **stores** data; it does not run anything.

---

### `Parser.h` / `Parser.cpp`

**`Parser::parse`** reads words with **`>>`** from an **`istringstream`**.  
Empty input → **`Command("", {})`**.

---

### `Terminal.h` / `Terminal.cpp`

**`Terminal::run()`**:

1. Runs the **welcome sequence** (see **§3**): startup banner → **Enter your name** → welcome banner → cyan status (**logged in**, **working dir**, **help** hint).
2. Main loop: prints **`[userName_]@SIT > `** as the prompt.
3. **`getline(std::cin, line)`** — if it fails (e.g. **Ctrl+D**), stop the loop. If you close input during the **name** prompt with **Ctrl+D**, **`run()`** returns immediately (no shell loop).
4. If **`line`** is not empty, **`history_.push_back(line)`** — stores **exactly what the user typed** (one string per command).
5. **`Parser::parse(line)`** → **`Command`**.
6. **`executor_.execute(cmd, history_)`** — **`Executor`** can **read** history (for **`history`**) or **clear** it (for **`clear history`**). If it returns **`false`** (**`exit`**), the loop stops.

**Member **`userName_`**:** set at startup; used in the prompt and in **Logged in as**.

---

### `Executor.h` / `Executor.cpp`

**`bool Executor::execute(const Command& cmd, std::vector<std::string>& history)`**

| Return value | Meaning |
|----------------|--------|
| **`true`** | Keep running; show the prompt again. |
| **`false`** | Stop the shell (**`exit`**). |

**Rough order of checks** (see source for the exact order):

1. Empty **`name`** → do nothing.
2. Single-word commands: **`exit`**, **`help`**, **`whoami`**, **`pwd`**, **`history`**, **`clear`** (screen), etc.
3. **`clear history`** — must be checked **before** plain **`clear`**: first word **`clear`**, second word **`history`** → clear the **`history`** vector.
4. Multi-word commands like **`go back`**, **`show files`**, **`create file`**, …
5. **Shortcuts** (**`mkfile`**, **`mkfolder`**, **`delete`** with one argument) for fewer words.
6. Anything else → **`system(rebuiltLine)`**.

Helpers inside **`Executor.cpp`** (in an **anonymous namespace**) keep **`execute`** readable:

- **`rebuildShellLine`** — joins **`name`** and **`args`** back into one string for **`system()`**.
- **`joinArgsFrom`** — joins **`args`** from index **2** onward into one string (**`write file`** text).

---

## 7. Command reference (matches the project menu)

### File operations

| What you type | Meaning |
|----------------|--------|
| **`show files`** | List files and folders in the **current directory** (`std::filesystem`). |
| **`show`** | Shortcut: same as **`show files`**. |
| **`create file <name>`** | Create an empty file. |
| **`mkfile <name>`** | Shortcut for **`create file`**. |
| **`delete file <name>`** | Delete **one file** (`fs::remove`). |
| **`rename file <old> <new>`** | Rename a file (`fs::rename`). |
| **`write file <name> <text...>`** | Write **text** to a file (**replaces** the whole file). All words after the file name become the content, with spaces between them. |
| **`read file <name>`** | Print the file contents to the screen. |
| **`file info <name>`** | Show absolute path, size (for regular files), type, and **last modified** time (using **`std::filesystem`** + a small **`chrono`** conversion). |

### Directory operations

| What you type | Meaning |
|----------------|--------|
| **`make dir <name>`** | Create one directory (`fs::create_directory`). |
| **`mkfolder <name>`** | Shortcut for **`make dir`**. |
| **`change dir <path>`** | Change current directory (`fs::current_path`). |
| **`go back`** | Go to the parent folder (`..`). |
| **`pwd`** | Print the **full** current path. |

### Terminal

| What you type | Meaning |
|----------------|--------|
| **`history`** | Print numbered lines you typed (non-empty lines only). |
| **`clear history`** | Empty the history list (does **not** clear the screen). |
| **`clear`** | Clear the screen (`system("clear")`). |
| **`whoami`** | Prints **`USER`** from the environment (`getenv`). |
| **`help`** | Prints this command list (short form). |
| **`exit`** | Quit the program. |

### Same commands in roman Urdu, Pashto roman, Saraiki roman

Other commands stay **plain English**. These six phrases are **aliases** (same behavior as the English command in the third column):

| Language | What you type | Same as English |
|-----------|----------------|------------------|
| **Roman Urdu** | **`band karo`** | **`exit`** |
| **Roman Urdu** | **`saf karo`** | **`clear`** (screen) |
| **Pashto roman English** | **`wada gra`** or **`wada gar`** | **`go back`** |
| **Pashto roman English** | **`daa cheerta`** | **`pwd`** |
| **Saraiki roman English** | **`vekho sab`** | **`show files`** |
| **Saraiki roman English** | **`madad`** | **`help`** |

The **`Parser`** still splits on spaces: e.g. **`band karo`** → **`name`** = **`band`**, **`args[0]`** = **`karo`**.

### Extra shortcut

| What you type | Meaning |
|----------------|--------|
| **`delete <path>`** | (**One** argument only.) Deletes a **file or folder** (`fs::remove_all`). Not the same as **`delete file`** (two-word form). |

---

## 8. Important C++ ideas used here

| Topic | Where it appears |
|--------|------------------|
| **`std::vector<std::string>&`** | **`Executor::execute(..., history)`** — **reference** so **`Executor`** can **`clear`** history for **`clear history`**. |
| **Multi-word `if` chains** | **`Executor.cpp`** — compare **`cmd.name`** and **`cmd.args[...]`**. |
| **`std::filesystem`** | Paths, **`current_path`**, **`directory_iterator`**, **`rename`**, **`remove`**, … |
| **`std::getenv`** | **`whoami`** |
| **ANSI escape codes** | **`Terminal`** welcome boxes and prompt; **`help`** and **`show files`** output — strings starting with **`\\033`** |
| **`std::chrono`** | **`file info`** — convert **`last_write_time`** to a readable time (common C++17 pattern). |

---

## 9. Build and run

```bash
make
./terminal
```

If linking **`filesystem`** fails, uncomment **`-lstdc++fs`** in the **`Makefile`**.

---

## 10. How to extend the project

1. Pick a **command phrase** (e.g. **`copy file`**).
2. Decide how it splits: e.g. **`copy file a b`** → **`name`** = **`copy`**, **`args`** = **`file`**, **`a`**, **`b`**.
3. Add a new **`if`** block **before** the final **`system()`** line in **`Executor::execute`**.
4. Update **`printHelp()`** in **`Executor.cpp`** so **`help`** lists your new command.

---

## 11. Safe practice (learning)

Commands like **`delete`**, **`delete file`**, **`write file`**, and **`system()`** can change or remove files. Work inside a **test folder**, avoid **`sudo`**, and remember this project is for **learning**, not secure production use.

---

## 12. Quick reading order for the source code

1. **`main.cpp`** → **`Terminal::run`**
2. **`Parser::parse`**
3. **`Executor::execute`** — skim from top to bottom

That matches one full cycle when you type a line and press Enter.
