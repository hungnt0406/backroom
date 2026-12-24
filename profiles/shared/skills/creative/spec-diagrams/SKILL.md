---
name: spec-diagrams
description: Use when writing a Backroom spec, or playing an idea back to the owner before one. Says which diagrams a spec needs, how they must look, and how to check them. Draw them with the drawio skill.
---

# Diagrams in a spec

The pictures are for the owner. Someone who reads only the pictures and the
line under each should understand the idea.

## Which diagrams

Every spec has a concept picture. Add another only when the feature needs it;
most specs need one or two more.

| Diagram | Question it answers | Include it when | Name ends in |
|---|---|---|---|
| Concept | What changes for me, and why? | Always, under Summary | `-concept` |
| User flow | What does the user do, and where can it branch? | The feature has steps or decisions | `-flow` |
| Architecture | Which parts exist, and which are new? | Parts or their connections change | `-architecture` |
| Sequence | Who calls whom, in what order, and what if it fails? | Three or more parts talk to each other | `-sequence-<flow>` |
| State | What stages does a thing go through? | Something has a status | `-states` |
| Screen sketch | What will it look like? | There is a UI | `-screen-<name>` |
| Data model | What is stored, and how is it linked? | Stored data changes | `-data` |

The concept picture shows Before on the left and After on the right, from the
owner's side: what they do and what they get. No component names. Start from
`concept-example.drawio`, next to this file. If nothing exists today, Before
shows how the owner copes without the feature.

## Rules

- One question per diagram, written as its title.
- About nine boxes at most. If it needs more, split it.
- Plain words in the boxes ("Reviewer checks the branch"), never file or
  function names.
- One accent colour, only for what this feature adds or changes: fill
  `#dbeafe`, line `#2563eb`. Everything else is white or light grey with dark
  grey lines and black text. Start the label of an accented box with "New:" or
  "Changed:", so colour is not the only sign.
- Text at 14 px or larger, titles at 18 px.
- Solid arrows for the main path, dashed for replies and side paths. Top to
  bottom, except Before and After, which sit side by side.
- A sequence diagram has an alt frame for each failure path in Failure
  handling.
- Under each picture, one sentence saying what to notice.

## Draw, look, fix

1. Draw the `.drawio` source with the `drawio` skill.
2. Export a PNG to a temporary folder and look at it:
   `drawio -x -f png -s 2 -b 10 -o <tmp>/<name>.png <name>.drawio`
3. Fix overlaps, cut-off or tiny text, and lines that cross boxes. Export and
   look again until it is clean.
4. Export the picture the spec shows:
   `drawio -x -f svg -e -b 10 -o <name>.drawio.svg <name>.drawio`
5. Keep the `.drawio`, even where the `drawio` skill says to delete the source
   after an export. Commit it and the `.drawio.svg` together with the spec.

If draw.io is not installed, tell the owner the diagrams could not be drawn and
how to install it (`brew install --cask drawio` on macOS), and wait. Never go
on without the concept picture.
