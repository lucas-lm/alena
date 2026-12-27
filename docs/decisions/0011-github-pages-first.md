# 0011: The game is on GitHub Pages first

- Status: Accepted
- Date: 2026-12-27

## Why

The owner wants to validate the game before it is on itch.io, Steam and Google Play.

## Decision

`.github/workflows/web.yml` tests and exports every pull request, and publishes every push to `main` on GitHub Pages.
Nothing is published when a test fails.

## What follows

- The page is public, also while the repository is private.
- What is merged into `main` is live a few minutes later, so `main` must always be playable.
- The stores need their own exports later. Only the web export is set up.
