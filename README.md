![Programmable Tooltip icon](./readme/app-icon.png) Programmable Tooltip
==============

[![License: GPL v3](https://img.shields.io/github/license/tanin47/tip)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/tanin47/tip)](https://github.com/tanin47/tip/releases)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-blue)

Programmable Tooltip (or Tip for short) is a free, open-source tooltip for macOS that works in any app. Select some text, press a shortcut, and a tooltip shows useful actions for that text: copy a converted value, open a URL, or run a command.

You decide what shows up. Start with the built-in tips, or write a script in your favourite programming language to make your own.

I'm prone to [repetitive strain injury](https://www.nhs.uk/conditions/repetitive-strain-injury-rsi/) and [carpal tunnel syndrome](https://www.webmd.com/pain-management/carpal-tunnel/carpal-tunnel-syndrome). Tip cuts down on hand movement, which helps reduce the risk of injury. I'd love for you to try it!

Questions? Please don't hesitate to open [a GitHub issue](https://github.com/tanin47/tip/issues).

[Examples](#examples) · [Installation](#installation) · [Usage](#usage) · [Make your own tips](#make-your-own-tips) · [Privacy](#privacy) · [Contributing](#contributing)


Examples
---------

### Convert seconds since the epoch to a readable time and copy it

Tip used in Chrome. Try it on this number once you've installed Tip: `1577733633`

![Convert seconds since the epoch to a time and copy it](./readme/epoch-to-time.gif)

### Search GitHub code for the selected text

Tip used in Sublime Text.

![Open GitHub code search with the selected text](./readme/github-code-search.gif)

### Open a file on GitHub from a stack trace line

Tip used in Terminal.

![Open a file on GitHub from a stack trace line](./readme/github-file-from-stacktrace.gif)

### Open a JIRA ticket from the selected text

Tip used in Terminal.

![Open JIRA with the selected text](./readme/open-jira.gif)

These examples come from the [example provider script](./scripts/provider.script). You can make your own; the possibilities are endless!


Installation
-------------

1. Install Programmable Tooltip from the [Mac App Store](https://apps.apple.com/us/app/universal-tip/id1495732622), or download `ProgrammableTooltip.app` from [the latest release](https://github.com/tanin47/tip/releases) and move it to `/Applications`.

   [![Download from Mac App Store](./readme/download-button.svg)](https://apps.apple.com/us/app/universal-tip/id1495732622)

2. Open the app and go to **Settings > General**. It walks you through setting up the shortcut and lets you test the tooltip.

If you prefer to set up the shortcut by hand:

1. Open **System Settings > Keyboard > Keyboard Shortcuts > Services**.
2. Expand the **Text** section and turn on **Programmable Tooltip: Open the tooltip**.
3. Optionally, double-click the shortcut to change it (the default is `Cmd + 7`).


Usage
------

1. Select some text in any app.
2. Press your shortcut. You can also right-click and choose **Services > Programmable Tooltip: Open the tooltip**.
3. The tooltip appears next to your mouse pointer.
4. Use the arrow keys to choose an item and press Enter, or click an item.

An item can do one of three things:

* **Text**: copy the text to the clipboard
* **URL**: open the URL
* **Execute**: run a command, which can show more items

### Choosing a good shortcut

If [your shortcut doesn't include the Command key](https://apple.stackexchange.com/questions/260683/keyboard-shortcut-for-service-only-works-after-i-manually-run-the-service), you may need to activate Tip once from the menu (**application menu > Services > Programmable Tooltip: Open the tooltip**) before the shortcut works.

I've found that `Cmd + F3` is a good shortcut, because I haven't found an app that uses it. My setup:

* An extra mouse button sends `Cmd + F3`
* A 4-finger touch on the trackpad sends `Cmd + F3`

I use [Noo.app](https://github.com/tanin47/noo) to configure my mouse buttons and trackpad.


Make your own tips
-------------------

### Without code: the Configuration tab

Go to **Settings > Configuration** to add tips without writing a script:

* **Pre-configured tips**: ready-made tips you can add with one click
* **Open URL**: open a URL built from the selected text, for example `https://www.google.com/search?q={input}`
* **Execute bash**: run a shell command with the selected text, for example `curl -v {input}`

Each tip has a match rule (every text, starts with, or contains), so it only shows up when it's relevant.

### With code: a provider script

For full control, write a provider script in any language. Tip runs it with the selected text and shows the items it prints as JSON.

The easiest way to start is the button in **Settings > Configuration**, which installs an example script for you. You can also copy one of the examples by hand:

* [Ruby](./scripts/provider.script) (used in the examples above)
* [Python](./scripts/provider.script.py)

```sh
curl -o ~/Library/Application\ Scripts/tanin.tip/provider.script --create-dirs https://raw.githubusercontent.com/tanin47/tip/main/scripts/provider.script
chmod 755 ~/Library/Application\ Scripts/tanin.tip/provider.script
```

See [PROVIDER.md](PROVIDER.md) for how to write a provider script and the JSON format.


Privacy
---------

Three macOS features let Tip keep a high degree of privacy: [App Sandbox](https://developer.apple.com/app-sandboxing/), [NSServices](https://developer.apple.com/design/human-interface-guidelines/macos/extensions/services/), and [NSUserUnixTask](https://developer.apple.com/documentation/foundation/nsuserunixtask?language=objc).

1. Tip runs in the App Sandbox without asking for extra permissions. It can only read and write files in [a few predefined directories](https://developer.apple.com/library/archive/documentation/Security/Conceptual/AppSandboxDesignGuide/AppSandboxInDepth/AppSandboxInDepth.html) and can *only* execute (not write) files in `~/Library/Application\ Scripts/tanin.tip`. That's why the provider script lives there.
2. Tip is a macOS Service. It doesn't (and can't) see the content of other apps. When you trigger Tip, macOS gives it only the selected text.
3. Tip uses NSUserUnixTask, which is meant for running user-supplied scripts and runs them outside the app's sandbox. That lets your provider script do much more.

Great design by Apple. It's a huge win for privacy.

Tip sends anonymous usage events (for example, "a tooltip was opened" and how many tips it showed) to [Aptabase](https://aptabase.com) so we can see how the app is used. It never sends the selected text, your provider script's output, or anything that identifies you. See [the privacy policy](PRIVACY_POLICY) for exactly what is sent.


How it works
-------------

Tip is a [macOS Service](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/introduction.html#//apple_ref/doc/uid/10000101-SW1). When you select text and press the shortcut, macOS sends the selected text to Tip. Tip then runs your provider script with the selected text as the first argument:

```
~/Library/Application\ Scripts/tanin.tip/provider.script [selected-text] --bundle-identifier [bundle-id-of-the-app-you-used-tip-in]
```

The script decides which items to show and prints them as JSON:

```json
[
  {"type": "text", "value": "Some text"},
  {"type": "url", "label": "Go to JIRA", "value": "https://your-jira-url/JIRA-0001"}
]
```

Tip combines these items with the tips from the Configuration tab and shows the tooltip next to your mouse pointer.


Contributing
-------------

Contributions are welcome! Please open an issue to discuss bigger changes first. See [DEVELOP.md](DEVELOP.md) for how to build the app and run the tests.

Project layout:

* `mac-app/`: the macOS app (Swift and SwiftUI)
* `scripts/`: example provider scripts
* `PROVIDER.md`: how to write a provider script


Press
------

* [Nerd-Spielzeug „Universal Tip“: Programmierbarer Tooltip für macOS](https://www.ifun.de/nerd-spielzeug-universal-tip-programmierbarer-tooltip-fuer-macos-152982/) (ifun.de)
* [PopClipのように、macOSのツールチップにRubyでプログラム可能なアクションを表示することが出来る「Universal Tip」がリリース。](https://applech2.com/archives/post-90727.html?amp=1) (AAPL Ch.)
* [Show HN: A programmable tooltip on Mac OS](https://news.ycombinator.com/item?id=22919843) (Hacker News)


FAQ
----

### What does Tip mean?

Tip is a Thai word that means magical and divine. It comes from the word *divya*, which exists in both Pali and Sanskrit.

### Is it really free?

Yes. Programmable Tooltip is free and open source under the [GPLv3 license](LICENSE).


License
--------

[GNU General Public License v3.0](LICENSE)
