# Halkyon

Practice the coding scenarios in your [Halkyon](https://halkyon.app/learn) studysets: a Git
repository in trouble, a test that fails, a script to fix. Halkyon's extension sets each
one up in a virtual machine on your computer, checks your solution, and brings it back
before you forget it.

## What you need

- Halkyon on this computer, running while you practice.
- [Multipass](https://canonical.com/multipass/install) 1.17 or later, which runs the
  virtual machines.
- An extension that opens folders over SSH: Open Remote - SSH in VSCodium, Remote - SSH in
  VS Code.

## Getting started

1. In Halkyon, open Settings and choose **Pair an editor**.
2. Here, run **Halkyon: Pair** from the command palette and paste the code.
3. Open Halkyon in the activity bar and choose a studyset.

## What runs where

Scenarios come from studysets, which others may have written. Their scripts run only in the
virtual machine, and no folder of your computer is shared with it. Before one is made, you
see what it sets up and are asked. Halkyon adds one line to `~/.ssh/config`, after asking,
so that the editor finds its virtual machines.

Free software under the AGPL-3.0-or-later.
