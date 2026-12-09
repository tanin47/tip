![Programmable Tooltip icon](./readme/app-icon.png) Programmable Tooltip
==============

[![CI](https://github.com/tanin47/tip/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/tanin47/tip/actions/workflows/ci.yml?query=branch%3Amain)
[![License: MIT](https://img.shields.io/github/license/tanin47/tip)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/tanin47/tip)](https://github.com/tanin47/tip/releases)
[![GitHub stars](https://img.shields.io/github/stars/tanin47/tip)](https://github.com/tanin47/tip/stargazers)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-blue)

**Select text in any Mac app, press a shortcut, and get instant actions for it.** Convert a timestamp, decode base64, open a JIRA ticket from its ID, or jump from a stack trace line to the file on GitHub, all without leaving the keyboard.

It's like PopClip, but you decide exactly what shows up, with no code or with a script in any language. It's also more private: Tip runs in Apple's App Sandbox and never asks for the Accessibility permission, so it only ever sees the text you select. And it's **free and open source**.

[Demo](https://github.com/user-attachments/assets/1411cd1e-2a5b-4681-94ef-73efdbd4dae2)

Requires macOS 15 or later · [Download the latest release](https://github.com/tanin47/tip/releases/latest) · Formerly *Universal Tip* · As featured on [Hacker News](https://news.ycombinator.com/item?id=22919843), [ifun.de](https://www.ifun.de/nerd-spielzeug-universal-tip-programmierbarer-tooltip-fuer-macos-152982/), and [AAPL Ch.](https://applech2.com/archives/post-90727.html?amp=1)

[Why Tip](#why-tip) · [Examples](#examples) · [Installation](#installation) · [Set up your shortcut](#set-up-your-shortcut) · [Usage](#usage) · [Make your own tips](#make-your-own-tips) · [Privacy](#privacy) · [FAQ](#faq)


Why Tip
--------

* **Works everywhere**: Chrome, Terminal, Slack, your editor. If you can select text, Tip works there.
* **No code needed**: add built-in tips with one click, or build your own from a URL template like `https://www.google.com/search?q={input}`.
* **Fully programmable when you want it**: write a provider script in Ruby, Python, Bash, or any language to show exactly the actions you need.
* **Private by design**: Tip runs in Apple's App Sandbox, asks for no extra permissions, and only ever sees the text you select. [More on privacy](#privacy).
* **Free and open source**: MIT licensed. No subscription, no in-app purchase.

Some things people use Tip for:

* Convert a Unix timestamp like `1577733633` to a readable date
* Encode or decode base64
* Open a JIRA ticket, GitHub issue, or internal dashboard from an ID
* Search Google, GitHub code, or a dictionary for the selected text
* Open the file on GitHub from a stack trace line
* Count the characters in a piece of text
* Run any shell command on the selection, for example `curl -v {input}`


Examples
---------

### Search GitHub code for the selected text

Tip used in Sublime Text.

![Open GitHub code search with the selected text](./readme/github-code-search.gif)

<details>
<summary><b>More examples</b>: open a file from a stack trace, open a JIRA ticket</summary>

### Open a file on GitHub from a stack trace line

Tip used in Terminal.

![Open a file on GitHub from a stack trace line](./readme/github-file-from-stacktrace.gif)

### Open a JIRA ticket from the selected text

Tip used in Terminal.

![Open JIRA with the selected text](./readme/open-jira.gif)

</details>

These examples come from the [example provider script](./scripts/provider.script). Copy it, tweak it, and make it yours.


Installation
-------------

1. Install with [Homebrew](https://brew.sh):

   ```sh
   brew install programmabletooltip
   ```

   Or download `ProgrammableTooltip.app` from [the latest release](https://github.com/tanin47/tip/releases/latest) (`arm64` for a Mac with Apple silicon, `x64` for a Mac with an Intel processor) and move it to `/Applications`. It updates itself.
2. Open the app and go to **Settings > General**. It walks you through setting up the shortcut and lets you test the tooltip.

That's it. Select `1577733633` and press your shortcut to try it.


Set up your shortcut
---------------------

Tip opens with a keyboard shortcut, `Cmd + 7` by default. To set it up or change it by hand:

1. Open **System Settings > Keyboard > Keyboard Shortcuts > Services**.
2. Expand the **Text** section and turn on **Programmable Tooltip: Open the tooltip**.
3. Optionally, double-click the shortcut to change it.

Keep the Command key in your shortcut: [shortcuts without the Command key](https://apple.stackexchange.com/questions/260683/keyboard-shortcut-for-service-only-works-after-i-manually-run-the-service) may only work after you activate Tip once from the menu (**application menu > Services > Programmable Tooltip: Open the tooltip**). Pick a combination no other app uses. I use `Cmd + F3`.

### Recommended: open Tip with a mouse button or a 3-finger touch

Tip is most useful when opening it takes no effort at all. I recommend mapping your shortcut to:

* **a 3-finger touch on the trackpad**, and
* **a designated extra button on your mouse**.

Then you select text with the mouse or trackpad and open Tip right away, without reaching for the keyboard.

[Noo](https://github.com/tanin47/noo), another free and open-source app of mine, does exactly this. It maps mouse buttons and multi-touch gestures to any key combination.

1. Install Noo from the [Mac App Store](https://apps.apple.com/us/app/noo-mouse/id1514904040).
2. Grant Noo access in **System Settings > Privacy & Security > Accessibility**.
3. In Noo, map a 3-finger touch to your Tip shortcut (for example, `Cmd + F3`).
4. Map an extra mouse button to the same shortcut.

If a 3-finger gesture in **System Settings > Trackpad** (such as **Look up & data detectors**) gets in the way, turn it off or switch it to a different gesture.


Usage
------

1. Select some text in any app.
2. Press your [shortcut](#set-up-your-shortcut). You can also right-click and choose **Services > Programmable Tooltip: Open the tooltip**.
3. The tooltip appears next to your mouse pointer.
4. Use the arrow keys, `Ctrl + N` / `Ctrl + P`, or `J` / `K` to choose an item and press Enter, or click an item.

An item can do one of four things:

* **Text**: copy the text to the clipboard
* **URL**: open the URL
* **Execute**: run a command, which can show more items
* **AI chat**: open a chat with Claude Code or Codex about the selected text, for example to revise it


Make your own tips
-------------------

### Without code: the Built-in Tips tab

Go to **Settings > Built-in Tips** to add tips without writing a script:

* **Built-in tips**: ready-made tips you can add with one click
* **Open URL**: open a URL built from the selected text, for example `https://www.google.com/search?q={input}`
* **Execute bash**: run a shell command with the selected text, for example `curl -v {input}`
* **AI chat**: open a chat with Claude Code or Codex installed on your Mac, starting with a prompt such as "Revise the text below: {input}". The reply streams into a chat window, and you can keep chatting about it. Choose a folder, such as a project, to let Claude Code and Codex read the CLAUDE.md, AGENTS.md, skills and files in it. You can also pick the model and fast mode, and see which account the agent is logged in with.

Each tip has a match rule (every text, starts with, or contains), so it only shows up when it's relevant.

> [!WARNING]
> **Execute bash** puts the selected text into the command exactly as it is, and bash runs the result. If the selection contains shell syntax, for example `; rm -rf ~`, bash runs that too. Putting quotes around `{input}` doesn't prevent it, because the selection can contain quotes as well. Only pick an Execute bash tip for text you trust, and use a match rule to narrow down when it shows up. The command runs only when you pick the tip, not when the tooltip appears.

### With code: a provider script

For full control, write a provider script in any language. Tip runs it with the selected text and shows the items it prints as JSON:

```
~/Library/Application\ Scripts/tanin.tip/provider.script [selected-text] --bundle-identifier [bundle-id-of-the-app-you-used-tip-in]
```

```json
[
  {"type": "text", "value": "Some text"},
  {"type": "url", "label": "Go to JIRA", "value": "https://your-jira-url/JIRA-0001"}
]
```

The easiest way to start is the button in **Settings > Programmable Tips**, which installs an example script for you. You can also copy one of the examples by hand:

* [Ruby](./scripts/provider.script) (used in the examples above)
* [Python](./scripts/provider.script.py)

```sh
curl -o ~/Library/Application\ Scripts/tanin.tip/provider.script --create-dirs https://raw.githubusercontent.com/tanin47/tip/main/scripts/provider.script
chmod 755 ~/Library/Application\ Scripts/tanin.tip/provider.script
```

Tip combines your script's items with the tips from the Built-in Tips tab. See [PROVIDER_SCRIPT.md](PROVIDER_SCRIPT.md) for the full JSON format.


Privacy
---------

Three macOS features let Tip keep a high degree of privacy: [App Sandbox](https://developer.apple.com/app-sandboxing/), [NSServices](https://developer.apple.com/design/human-interface-guidelines/macos/extensions/services/), and [NSUserUnixTask](https://developer.apple.com/documentation/foundation/nsuserunixtask?language=objc).

1. Tip runs in the App Sandbox without asking for extra permissions. It can only read and write files in [a few predefined directories](https://developer.apple.com/library/archive/documentation/Security/Conceptual/AppSandboxDesignGuide/AppSandboxInDepth/AppSandboxInDepth.html) and can *only* execute (not write) files in `~/Library/Application\ Scripts/tanin.tip`. That's why the provider script lives there.
2. Tip is a [macOS Service](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/introduction.html#//apple_ref/doc/uid/10000101-SW1). It doesn't (and can't) see the content of other apps. When you trigger Tip, macOS gives it only the selected text.
3. Tip uses NSUserUnixTask, which is meant for running user-supplied scripts and runs them outside the app's sandbox. That lets your provider script do much more.

Great design by Apple. It's a huge win for privacy.

Official releases send anonymous usage events (for example, "a tooltip was opened" and how many tips it showed) to [Aptabase](https://aptabase.com) so we can see how the app is used. Builds from source send nothing unless built with an Aptabase app key. It never sends the selected text, your provider script's output, or anything that identifies you. The version from GitHub Releases also checks GitHub for updates. See [the privacy policy](PRIVACY_POLICY) for exactly what is sent.


Why I built this
-----------------

I'm prone to [repetitive strain injury](https://www.nhs.uk/conditions/repetitive-strain-injury-rsi/) and [carpal tunnel syndrome](https://www.webmd.com/pain-management/carpal-tunnel/carpal-tunnel-syndrome). Tip cuts down on hand movement, which helps reduce the risk of injury. I'd love for you to try it!

Questions or ideas? Please don't hesitate to open [a GitHub issue](https://github.com/tanin47/tip/issues).


FAQ
----

### Is it really free?

Yes. Programmable Tooltip is free and open source under the [MIT license](LICENSE).

### Do I need to know how to code?

No. The Built-in Tips tab lets you add built-in tips, URL templates, and shell commands without writing a script. A provider script is only needed if you want full control.

### Is it the same app as Universal Tip?

Yes. Universal Tip was renamed to Programmable Tooltip.

### The tooltip doesn't open in some apps. Why?

Programmable Tooltip is a [macOS Service](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/introduction.html), so it only works in apps that pass the selected text to Services. Some apps draw their own text and don't pass it on, for example Preview and Telegram. To check an app, select some text, right-click, and look for **Services > Programmable Tooltip: Open the tooltip**. If it isn't there, the app doesn't support Services, and only the app's developers can fix that.

### The tooltip doesn't open when I press my shortcut. What should I check?

* **Programmable Tooltip: Open the tooltip** is turned on in **System Settings > Keyboard > Keyboard Shortcuts > Services**, under **Text**.
* No other app uses the same shortcut. If you're not sure, pick a different combination.
* The shortcut includes the Command key. See [Set up your shortcut](#set-up-your-shortcut).
* The app supports Services. See the question above.


Press
------

* [Nerd-Spielzeug „Universal Tip“: Programmierbarer Tooltip für macOS](https://www.ifun.de/nerd-spielzeug-universal-tip-programmierbarer-tooltip-fuer-macos-152982/) (ifun.de)
* [PopClipのように、macOSのツールチップにRubyでプログラム可能なアクションを表示することが出来る「Universal Tip」がリリース。](https://applech2.com/archives/post-90727.html?amp=1) (AAPL Ch.)
* [Show HN: A programmable tooltip on Mac OS](https://news.ycombinator.com/item?id=22919843) (Hacker News)


Contributing
-------------

Contributions are welcome! Please open an issue to discuss bigger changes first. See [DEVELOP.md](DEVELOP.md) for how to build the app and run the tests.

Project layout:

* `mac-app/`: the macOS app (Swift and SwiftUI)
* `scripts/`: example provider scripts
* `PROVIDER_SCRIPT.md`: how to write a provider script


License
--------

[MIT License](LICENSE)
