Write a provider script
========================

A provider script is a program you write that decides which tips Programmable Tooltip (Tip) shows for the selected text. Tip runs the script with the selected text, and the script prints the tips as JSON.

This page is the full contract. It's written for people and for AI agents that are asked to write a provider script.


Quick start
------------

1. Create the file `~/Library/Application Scripts/tanin.tip/provider.script`:

    ```ruby
    #!/usr/bin/env ruby

    require 'json'
    require 'cgi'

    # Tip runs the script without a locale, so Ruby reads the arguments as raw bytes. They're UTF-8.
    args = ARGV.map { |arg| arg.dup.force_encoding(Encoding::UTF_8) }
    input = args[0].to_s.strip

    items = [
      {type: 'text', value: "You selected: #{input}"},
      {type: 'url', label: 'Search on Google', value: "https://google.com/search?q=#{CGI.escape(input)}"}
    ]

    puts items.to_json
    ```

2. Make it executable:

    ```sh
    chmod 755 ~/Library/Application\ Scripts/tanin.tip/provider.script
    ```

3. Try it in Terminal. It must print a JSON array:

    ```sh
    ~/Library/Application\ Scripts/tanin.tip/provider.script "hello" --bundle-identifier com.apple.Safari
    ```

4. Select some text in any app and open the tooltip (the default shortcut is `Cmd + 7`). If the tooltip doesn't open, turn it on in **Settings > General**, or in **System Settings > Keyboard > Keyboard Shortcuts > Services > Text > Programmable Tooltip: Open the tooltip**.

![Example](./readme/example.png)

You can also install an example script from **Settings > Programmable Tips**.


The contract
-------------

### Where the script lives

| | |
|---|---|
| Folder | `~/Library/Application Scripts/tanin.tip/` |
| File name | `provider.script` (exactly this name, whatever the language) |
| Permissions | executable, for example `chmod 755` |
| Language | anything that can be executed: a script with a `#!` line, or a compiled binary |

Tip runs in the [App Sandbox](https://developer.apple.com/app-sandboxing/) and is only allowed to execute files in that folder, so the script can't live anywhere else. The script itself runs outside the sandbox, as you, so it can read files, call other programs, and use the network.

Tip runs the script again every time the tooltip opens. After you edit the script, you don't need to restart Tip.

### How Tip runs it

When you open the tooltip:

```
provider.script <selected-text> --bundle-identifier <bundle-id>
```

| Argument | Meaning |
|---|---|
| `<selected-text>` | The selected text, as one argument. It can contain spaces and newlines, and it isn't trimmed. |
| `<bundle-id>` | The bundle identifier of the app you were using, for example `com.google.Chrome`. It can be an empty string. |

When you pick an `execute` item (see below), Tip runs the script again with only that item's `args`:

```
provider.script <args...>
```

The script isn't started from your login shell, so your shell profile isn't loaded. If the script needs a program that isn't in a standard location, call it by its full path.

The script also runs without a locale (`LANG` isn't set). The arguments are UTF-8, but some languages can't tell. Ruby reads them as raw bytes, and `to_json` then fails on text such as `’` or an emoji with `Encoding::UndefinedConversionError`. Mark them as UTF-8 first: `args = ARGV.map { |arg| arg.dup.force_encoding(Encoding::UTF_8) }`. Python 3 already reads them as UTF-8.

### What the script must print

The script prints one JSON array of items on stdout and exits with status 0. Tip shows the items in the order they're printed.

```json
[
  {"type": "text", "value": "Some text"},
  {"type": "url", "label": "Go to JIRA", "value": "https://your-jira-url/JIRA-0001"},
  {"type": "execute", "label": "Run something", "args": ["--execute", "some-more-arg"]}
]
```

| `type` | Required fields | Optional fields | When you pick it |
|---|---|---|---|
| `text` | `value` | `label` | Tip copies `value` to the clipboard. The tooltip stays open. |
| `url` | `label`, `value` | `autoExecuteIfFirst` | Tip opens `value` and closes the tooltip. `value` can use any URL scheme that an app on your Mac handles, for example `https://` or `idea://`. |
| `execute` | `label`, `args` | `autoExecuteIfFirst` | Tip runs `provider.script <args...>` and replaces the tooltip's items with what that run prints. If that run prints `[]`, the tooltip closes. |
| `ai_chat` | `label`, and `agent` or `args` | `value`, `autoExecuteIfFirst` | Tip closes the tooltip and opens a chat window. See [AI chat items](#ai-chat-items-chat-with-an-ai-agent). |

Fields:

| Field | Type | Meaning |
|---|---|---|
| `type` | string | `text`, `url`, `execute` or `ai_chat`. Any other value makes the whole output invalid. |
| `label` | string | What the tooltip shows. For `text`, it defaults to `value`. |
| `value` | string | The text to copy, or the URL to open. For `ai_chat`, the first message of the chat. |
| `args` | array of strings | The arguments for the second run of an `execute` item, or for every turn of an `ai_chat` item. |
| `agent` | string | For `ai_chat`: `claude` (Claude Code) or `codex` (Codex). |
| `folder` | string | For `ai_chat` with an `agent`: the folder to run the agent in, for example `~/projects/my-app`. |
| `model` | string | For `ai_chat` with an `agent`: the model to use, for example `opus` for Claude Code or `gpt-6.2-astra` for Codex. Without it, the agent's default model. |
| `fast` | boolean | For `ai_chat` with an `agent`: `true` to ask for the agent's fast mode. If the agent doesn't use it, for example because your plan doesn't include it, the chat says so. |
| `autoExecuteIfFirst` | boolean | If `true` and the item is the first one in the tooltip, Tip performs it right away instead of waiting for you to pick it. |

Rules:

* Print only the JSON array on stdout. Print debugging output on stderr; Tip shows it in its log.
* Print `[]` when the script has nothing to offer. Printing nothing at all is an error.
* The JSON must be valid. A trailing comma or an unknown `type` makes Tip show "Malformed JSON" instead of any tips.
* Give each item a different `label`.
* The script must finish within 15 seconds, or Tip shows a timed-out notice.
* Encode the selected text before you put it in a URL.

### How the items are shown

Tip combines the script's items with the tips from **Settings > Built-in Tips**. Built-in tips come first, then the script's items. Because of that, `autoExecuteIfFirst` only takes effect when no built-in tip matches the selected text.

If there are no items at all, the tooltip shows "No Tips". If the script fails, the tooltip shows only an error notice with a button to open the log.

In the tooltip, the up and down arrow keys move the selection, Return picks the selected item, and Escape closes the tooltip.


Execute items: do something, then show the result
--------------------------------------------------

An `execute` item lets the script do slow or side-effecting work only when you ask for it, and show the result in the tooltip. The script runs twice:

1. The first run offers the item. It carries everything the second run needs in `args`, because the second run doesn't receive the selected text.
2. The second run does the work and prints the items to show.

```ruby
#!/usr/bin/env ruby

require 'json'

args = ARGV.map { |arg| arg.dup.force_encoding(Encoding::UTF_8) }

if args[0] == '--word-count'
  # Second run: provider.script --word-count <selected-text>
  count = args[1].to_s.split.size
  puts [{type: 'text', label: "#{count} words", value: count.to_s}].to_json
else
  # First run: provider.script <selected-text> --bundle-identifier <bundle-id>
  input = args[0].to_s
  puts [{type: 'execute', label: 'Count words', args: ['--word-count', input]}].to_json
end
```

Choose a first argument for the second run, like `--word-count` above, that the selected text is unlikely to be.


AI chat items: chat with an AI agent
-------------------------------------

An `ai_chat` item opens a chat window. The window shows the reply as it's written, and you can keep chatting about it.

### Let Tip run Claude Code or Codex

Give the item an `agent` and the first message as `value`:

```json
{"type": "ai_chat", "label": "Revise", "agent": "claude", "value": "Revise this text. Reply with only the revised text.\n\nme and him goes to store"}
```

Tip runs the agent installed on your Mac, with your login, and keeps the conversation going when you reply.

Codex runs in its read-only sandbox, so it can't change your files. Claude Code can, with your permission:

* It reads files, searches and uses skills without asking. When it wants to run a command, change a file or open a web page, the chat shows what it wants to do with **Allow** and **Deny** buttons. **Allow** lets it carry on, and it may do exactly that again for the rest of the chat without asking.
* The menu at the top of the chat switches its permission mode: **Ask first** (the default), **Accept edits**, **Plan**, **Auto** or **Bypass permissions**, which work as they do in Claude Code. A new mode applies from your next message.

To start the chat in another mode, add `permissionMode`, one of `default`, `acceptEdits`, `plan`, `auto` and `bypassPermissions`:

```json
{"type": "ai_chat", "label": "Fact-check", "agent": "claude", "permissionMode": "acceptEdits", "value": "Fact-check this:\n\nThe Moon is 384,400 km away."}
```

To let the agent look at a project, add its `folder`:

```json
{"type": "ai_chat", "label": "Explain this error", "agent": "claude", "folder": "~/projects/my-app", "value": "Explain this error from my app:\n\nNullPointerException at HomeController.scala:34"}
```

The agent then runs in that folder and can read the `CLAUDE.md`, `AGENTS.md`, skills and files in it. If the folder doesn't exist, the chat shows an error.

To pick the model and fast mode, add `model` and `fast`:

```json
{"type": "ai_chat", "label": "Revise", "agent": "claude", "model": "opus", "fast": true, "value": "Revise this text:\n\nme and him goes to store"}
```

The chat window shows which account the agent is logged in with and which model it runs.

Tip writes a helper, `tip-agent-chat.script`, into the script folder to run them, so it needs write access to that folder: give it once from **Settings > Built-in Tips** by adding an AI chat tip.

You don't need a provider script for this: **Settings > Built-in Tips > Add: AI chat** makes the same tip without code.

### Run the chat yourself

Leave out `agent` and give `args`. `value`, if given, is shown as the first message.

```json
{"type": "ai_chat", "label": "Revise", "value": "Revise: me and him goes to store", "args": ["--revise", "me and him goes to store"]}
```

Tip runs the script for each turn of the chat:

| Turn | Command |
|---|---|
| First | `provider.script <args...>` |
| Each reply | `provider.script <args...> --chat-session <session> --chat-message <what you typed>` |

Each run prints JSON objects on stdout, **one per line**, and flushes after each line so the window can show it right away:

```
{"type": "session", "value": "4f1c2a9e"}
{"type": "text", "value": "He and I went "}
{"type": "text", "value": "to the store."}
```

| `type` | Meaning |
|---|---|
| `text` | More of the reply. Tip adds `value` to what it has shown so far. |
| `session` | Tip passes `value` back as `--chat-session` on the next turn, so the script can find the conversation, for example a Claude Code session ID. Empty until the script prints one. |
| `error` | Tip shows `value` as an error. |
| `activity` | Tip shows `value` as what the agent is doing, for example `Reading notes.txt`, until more of the reply arrives. |

Rules:

* A line that isn't JSON is shown as part of the reply.
* There's no time limit. The turn ends when the script exits. Closing the window, or pressing the stop button, closes the script's stdout, so its next write fails and it stops.
* If the script exits without printing a `text` or `error` line, Tip shows what it printed on stderr.
* The script isn't started from your login shell. To run `claude` or `codex`, call it by its full path, set `USER` (Claude Code needs it to find its login in the Keychain), and run it from the same folder every time, because both look up a session by the folder it was started in.


If you're an AI agent
----------------------

When you're asked to write or change a provider script for someone:

1. **Read the existing script first.** There is only one `provider.script`, and it serves every tip the person has. Add to it; don't replace what's there unless you're asked to.
2. **Write the file** at `~/Library/Application Scripts/tanin.tip/provider.script` and make it executable with `chmod 755`. Create the folder if it doesn't exist. Use a real file or a hard link, not a symbolic link.
3. **Prefer a language the person already has**, and use its standard library so nothing needs installing. Check that the interpreter exists before you rely on it, for example `/usr/bin/ruby` or `/usr/bin/python3`.
4. **Test it from a shell**, with the same arguments Tip uses, for every kind of selection it should handle and at least one it should ignore:

    ```sh
    ~/Library/Application\ Scripts/tanin.tip/provider.script "some text" --bundle-identifier com.apple.Safari
    ```

    Check that the output is a valid JSON array, that each item has the fields its `type` requires, and that the script prints `[]` for text it doesn't handle. For an `execute` item, also run the second step with the item's `args`.
5. **Say what you couldn't test.** A shell run doesn't show the tooltip, and it doesn't prove that a URL opens the right app. Ask the person to select some text and open the tooltip to confirm.
6. **Mention anything the script sends elsewhere.** If the script sends the selected text to an online service, say which one.


Things to watch out for
------------------------

* **Hard links, not symbolic links.** Tip can't follow a symbolic link (`ln -s`) to a file outside its script folder. If you keep the script somewhere else, use a hard link (`ln`). Some text editors save by writing a new file and renaming it, which breaks a hard link, so check that the linked file is still updated.
* **Text that isn't plain ASCII.** Test with a selection such as `it’s — done…` or an emoji. In Ruby, a script that doesn't mark `ARGV` as UTF-8 fails on it (see [How Tip runs it](#how-tip-runs-it)).
* **The script isn't executable.** The tooltip shows a notice with the path and asks you to `chmod 755` it.
* **The script doesn't exist.** Tip shows only the built-in tips, with no error.
* **Inspect before you install.** A provider script runs with your permissions. Always read the source code of a script you didn't write before using it.


Debugging
----------

* Run the script in Terminal with the same arguments Tip uses, and check that it prints a valid JSON array:

    ```sh
    ~/Library/Application\ Scripts/tanin.tip/provider.script "some text" --bundle-identifier com.apple.Safari
    ```

* Open **Show log** from Tip's menu bar icon to see the last command Tip ran, its stdout and its stderr.
* Or open Console.app and filter by the `tanin.tip` subsystem.


Examples of provider scripts
-----------------------------

* [Ruby](./scripts/provider.script)
* [Python](./scripts/provider.script.py)
* [Rust](https://github.com/hobofan/tippytap)
