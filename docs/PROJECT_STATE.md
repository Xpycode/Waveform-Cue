# Waveform Cue

Last updated: 2026-12-02

## Now

**Phase:** Implementation. <!-- Phase changed: 2026-11-28 -->

Current machine: **M4 Pro, macOS 15.8.1**. Next is drafting the Waveform Cue listing in App-Websites on the M1 Max. The public download still needs release packaging. The physical Finder drop check is open, and the second EVS comparison is deferred. [Current handoff](sessions/2026-12-02.md#resume-after-github-publication)

**Execution:** [Appearance panes plan](IMPLEMENTATION_PLAN-appearance-panes.md), 13/13 implementation tasks complete. Resume operator and EVS acceptance (PX1) after the show. VoiceOver (PX2) and macOS 27 picture hashes (PX3) remain open. PU1 is approved.

**Earlier plan:** [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) 26/26 tasks done. X1 passed; X2 partly passed (AVC-Intra exports ingest on EVS); X3 and X4 open.

## Recent

- Build 21 adds monitor drops during export. The GitHub README now shows the app and links to a frame from an exported MXF. [Gallery](sessions/2026-12-02.md#publication-screenshots)
- The Release build succeeded from the renamed WaveformCue folder. All 17 linked worktrees are usable again. [Path checks](sessions/2026-12-02.md#project-folder-rename)
- Build 20 shows which end the clock counts to in preview and export. All 344 tests passed. [Verified build](sessions/2026-12-02.md#build-20-handoff)
- The operator confirmed a successful export. Build 19 passed both reported safe-zone transitions with the operator’s fonts in Atlas. [Screenshots](sessions/2026-11-28.md#build-19-and-operator-export)
- The custom Bottom reserve now moves the close-up 10 px at the measured boundary. The prior build moved it 165 px. [Preview and export measurements](sessions/evidence/safe-zone-jump/README.md)
