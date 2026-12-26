<div align="center">

# Clack

**You copied it. Then you copied something else.<br>Clack still has it.**

A tiny, free, open source clipboard manager for Mac.

[**Download Clack**](../../releases/latest) (free, under 1 MB)

<img src="docs/images/demo.gif" width="720" alt="Silent 10-second demo: copy three things, hold Shift and Command, tap V three times, let go, and the first one is pasted">

[Download this video with sound](docs/clack-demo.mp4?raw=true) (10 seconds, under 1 MB)

</div>

## How it works

<img src="docs/images/how-it-works.png" alt="Step 1: hold Shift and Command. Step 2: tap V until you reach the clip, so three taps for the third one. Step 3: let go, and it is pasted.">

Your newest copy is number 1. Tap twice for the one before it.

That is the whole app. Everything below is extra.

## Install

1. [Download the latest `.dmg`](../../releases/latest) and open it.
2. Drag **Clack** into **Applications**.
3. Open Clack. macOS blocks it the first time. Click **Done**.
4. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

You do this once for each version you download.
macOS blocks Clack because it has no paid Apple developer account.

**First paste:** pick a clip, and macOS asks for **Accessibility** permission. Turn on Clack.
Clack needs it to press Command-V for you.

Needs macOS 14 or newer. Works on Apple silicon and Intel.

## Cheat sheet

| I want to | Do this |
|---|---|
| Paste a recent copy | Hold **Shift-Command**, tap **V** two or more times, let go |
| See everything | Press **Shift-Command-V** once |
| Find something | Open Clack and type |
| Paste from the list | Click it, press **Return**, or press **Command-1** to **Command-9** |
| Keep something forever | Select it, press **Command-P** |
| Delete something | Select it, click the **x** |
| Close | **Esc** |

Forget all of this? Click the keyboard icon in your menu bar.

<img src="docs/images/panel.png" width="560" alt="The Clack window: a search box above a list of recently copied text, shown as keyboard keys">

## Why you might like it

- **Nothing to organize.** No folders, no tags, no account.
- **You can hear it.** Each tap clacks, so you can count without looking.
- **You can see it worked.** A big stamp says PASTED.
- **It stays out of the way.** It gives your keyboard back the moment you pick.
- **It is quiet when you need quiet.** Turn off sounds or effects in the menu.
- **It is light.** About 30 MB of memory, and almost no CPU when idle.

## Privacy

- Clack never connects to the internet.
- Your history stays on your Mac, in one plain text file. It is **not encrypted**.
- Clack skips passwords that your password manager marks as private.
- Copying something secret? Choose **Pause recording** in the menu first.
- Clack keeps your last 1,000 copies, plus everything you pin. **Clear history** in the menu removes everything except pins.

## Something wrong?

<details>
<summary><b>It says COPIED, not PASTED</b></summary>

Clack does not have permission to paste. Your text is still copied, so press Command-V.

To fix it, click the Clack menu bar icon and choose **Allow pasting**.
If Clack is already in the list, remove it and add it again.
</details>

<details>
<summary><b>Shift-Command-V does something else in my app</b></summary>

Some apps use it for "paste without formatting".
Click the Clack menu bar icon, open **Shortcut**, and pick another one.
</details>

<details>
<summary><b>Clack is not recording what I copy</b></summary>

- Clack saves text only, not images or files. It skips text longer than 100,000 characters.
- Check that **Pause recording** is off in the menu.
- Open **System Settings > Privacy & Security > Paste from Other Apps**. If Clack is there, allow it.
</details>

<details>
<summary><b>How do I update Clack?</b></summary>

Clack never goes online, so it cannot tell you about updates.
On GitHub, choose **Watch > Custom > Releases** to hear about new versions.

1. Choose **Quit Clack** in the menu.
2. Install the new version the same way as the first one.

Your history stays.
</details>

<details>
<summary><b>How do I remove Clack?</b></summary>

1. In the Clack menu, turn off **Start at login**, then choose **Quit Clack**.
2. Move Clack to the Trash.
3. To delete your history too, delete the folder `~/Library/Application Support/Clack`.
</details>

## Build it yourself

This also avoids the macOS warning. You need Apple's free Command Line Tools: `xcode-select --install`.

Download this repository, open Terminal in its folder, and run:

```
bash build.sh
```

Want to change something? See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Use it, change it, share it.
