---
layout: base.njk
title: Privacy
description: Klaku apps collect nothing. Your notes stay on your device, as files you can see.
permalink: /privacy/
---

Klaku apps collect nothing about you. No accounts, no analytics, no crash
reports, no ads. What you make stays on your device.

Last changed December 11, 2026.

## Klaku Notes

Each note is a plain text file in a folder on your device: `~/Notes` on a
computer, `Documents/Notes` on Android, or another folder you choose. Its
settings, and where each note sits on screen, are kept on your device too.
None of it is sent anywhere. On Android the app does not even ask to use
the internet.

### Storage access on Android

Klaku Notes asks for access to your files (on Android 11 and later, "All
files access") so it can keep your notes in an ordinary folder. That way
you can open them in other apps and sync them with your own tools. The app
uses this access only to read and write notes in your notes folder. It does
not look at, copy or send any other file.

### Syncing

Klaku Notes does not sync notes itself. If you sync your notes folder with
another app, such as Syncthing or a cloud drive, that app's privacy policy
covers what it does with them.

## Klaku Keyboard

A keyboard sees everything you type, so Android warns you before you turn
one on. Klaku Keyboard keeps only the words it learns from you, and
whether you have it correct typos. It learns a word not in its built-in
list only when you keep it: by tapping it, as you typed it, above the
keys, or by taking back a correction with backspace. It never learns from
password fields, or from fields that ask for no suggestions.
These words are kept in a file on your phone, in the app's own storage,
left out of Android's backups and of moving to a new phone. You can see
them all in the app, delete any of them, or add your own. The emoji you
used last are remembered only until the keyboard closes.

The app does not ask to use the internet, so it has no way to send what
you type, or the words it learns, anywhere.

## Agents

An AI agent you connect can read what is on screen in a Klaku app and act
in it, once you turn that on; see [Agents](/agents/). The app sends
nothing anywhere. The agent may send what it reads to its provider, whose
privacy policy covers it.

## This website

klaku.org sets no cookies and runs no analytics or tracking scripts. It is
hosted by Netlify, whose servers handle each request and may keep logs, as
any web host does. See [Netlify's privacy
policy](https://www.netlify.com/privacy/).

## Changes

If this policy changes, the new version will be here, with its date.

## Questions

Ask on [GitHub](https://github.com/klaku-org/klaku/issues).
