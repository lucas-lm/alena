# 0022: The loading screen is the title screen

- Status: Accepted
- Date: 2026-12-28

## Why

The first visit loads for about 11 seconds at 10 Mbit/s, and showed only a plain green page with a thin bar.
A playtest suggested the logo, a landscape and a bar in the colours of the game, and the owner wanted to explore that.

## Decision

- While the game loads, the page shows the title screen in the garden, with a bar where the Play button will be.
- When the game is there, the real title screen fades in over the same picture, so nothing jumps. On a repeat visit, which takes about a
  second, there is no other screen that flashes by.

## What follows

- The page is drawn by `addons/loading_screen/loading.html`, before Godot is there. It has the sizes of the title screen
  a second time, so a change to that layout has to be made in both.
- The pictures come from `art/` during the export and add about 90 KB to the page.
