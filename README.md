<div align="center">

# Clack

**You copied it. Then you copied something else.<br>Clack still has it.**

A tiny clipboard history for your Mac.

[**Download Clack**](../../releases/latest) (free, under 1 MB)

<img src="docs/images/panel.png" width="560" alt="The Clack window: a search box above a list of recently copied text, shown as keyboard keys">

</div>

## How it works

<img src="docs/images/how-it-works.png" alt="Step 1: hold Shift and Command. Step 2: tap V until you reach the clip. Step 3: let go, and it is pasted.">

That is the whole app. Everything below is extra.

## Install

1. [Download the latest `.dmg`](../../releases/latest) and open it.
2. Drag **Clack** into **Applications**.
3. Open Clack. macOS blocks it the first time. Click **Done**.
4. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

You do this once. macOS blocks Clack because it has no paid Apple developer account.

**First paste:** pick a clip, and macOS asks for **Accessibility** permission. Turn on Clack.
Clack needs it to press Command-V for you.

Needs macOS 14 or newer. Works on Apple silicon and Intel.

## Cheat sheet

| I want to | Do this |
|---|---|
| Paste a recent copy | Hold **Shift-Command**, tap **V**, let go |
| See everything | Press **Shift-Command-V** once |
| Find something | Open Clack and type |
| Paste from the list | Click it, or press **Return** |
| Keep something forever | Select it, press **Command-P** |
| Close | **Esc** |

Forget all of this? Click the keyboard icon in your menu bar.

## Why you might like it

- **Nothing to organize.** No folders, no tags, no setup.
- **You can hear it.** Each tap clacks, so you can count without looking.
- **You can see it worked.** A big stamp says PASTED.
- **It stays out of the way.** It gives your keyboard back the moment you pick.
- **It is quiet when you need quiet.** Turn off sounds or effects in the menu.
- **It is light.** About 30 MB of memory, and almost no CPU when idle.

## Privacy

- Clack never connects to the internet.
- Your history stays on your Mac, in one plain text file. It is **not encrypted**.
- Clack skips passwords when your password manager marks them as private. Most do.
- Copying something secret? Choose **Pause recording** in the menu first.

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

- Clack saves text only, not images or files.
- Check that **Pause recording** is off in the menu.
- Open **System Settings > Privacy & Security > Paste from Other Apps**. If Clack is there, allow it.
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
