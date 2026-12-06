---
title: Home
layout: landing
nav_order: 1
permalink: /
description: "Manvel 4X — a Red River Valley farm map for Farming Simulator 25."

hero: /assets/images/hero-farmstead.jpg
coords: "Grand Forks County, ND · 48.094° N, 97.111° W"
headline: "Manvel, ND"
lede: "A Red River Valley farm map for Farming Simulator 25. Flat black dirt, real soil under it, land priced off real county auctions, and a crop calendar a Grand Forks County farmer would recognize."

facts:
  - value: "4096 m"
    label: "square map, about 6.5 square miles"
  - value: "40"
    label: "fields to buy, merge and work"
  - value: "9"
    label: "regional crops on the contract board"
  - value: "$6,500"
    label: "an acre for normal ground, priced off 2026 sales"

iron:
  title: "Big equipment, big fields"
  paras:
    - "Manvel started with one question: is there a US map where running a NEXAT actually makes sense? On most maps the fields are too small and too chopped up for wide-span machines, or for a big four-wheel drive pulling a 60-foot planter. Red River Valley ground isn't like that, and neither is this map."
    - "NEXAT isn't required, and nothing on the map assumes it. Bring whatever big iron you run: articulated four-wheel drives, wide planters and drills, long booms, big draper headers. Or start with the starter fleet and grow into it."
  image: /assets/images/big-equipment.jpg
  alt: "A NEXAT harvesting wheat on a big Manvel field, with a combine and a grain truck working in the distance"
  caption: "A NEXAT cutting wheat. Running one is optional; the room to run one isn't."
  points:
    - value: "~210 ac"
      label: "the biggest field"
    - value: "15"
      label: "fields over 80 acres"
    - value: "~3,000 ac"
      label: "of cropland on the mile grid"
    - value: "Merge"
      label: "neighboring fields once you own both"

ground:
  title: "The ground is real"
  intro: "The map covers the farmland just northeast of Manvel, with the Red River and the Minnesota line running through the middle. We started from real data wherever it existed."
  points:
    - title: "USDA soil survey under every field"
      text: "With Precision Farming, wet river-bottom clay and good levee ground yield differently, because they do."
    - title: "Land priced from its own soil"
      text: "Every parcel's price comes from the soil it covers, anchored to real Grand Forks County auction results."
    - title: "A Red River Valley calendar"
      text: "Spring wheat, barley, canola, soybeans, corn, beets, potatoes and sunflowers, on the months they're actually planted and cut here."
  image: /assets/images/overview.jpg
  alt: "The in-game overview map of Manvel: fields on a mile grid, the Red River winding north through the middle"
  caption: "The in-game map. North is up; the river is the state line."

paths:
  - title: "Playing Manvel"
    url: /play/
    text: "Get it running and get through your first season."
    links:
      - { title: "Install", url: /play/install/ }
      - { title: "Around the map", url: /play/map/ }
      - { title: "Starting farm", url: /play/starting-farm/ }
      - { title: "Crops and calendar", url: /play/crops/ }
      - { title: "Prices and yields", url: /play/prices/ }
      - { title: "How real is it?", url: /play/realism/ }
  - title: "Dev journal"
    url: /journal/
    text: "How it was built, and what broke on the way."
    links:
      - { title: "Soil map and land prices", url: /journal/soil-and-land/ }
      - { title: "Traffic network", url: /journal/traffic/ }
      - { title: "The biogas plant that wouldn't sell", url: /journal/biogas/ }
      - { title: "The 15-minute load", url: /journal/load-times/ }
  - title: "Modding notes"
    url: /modding/
    text: "For map makers: the traps, and the scripts that avoid them."
    links:
      - { title: "GIANTS gotchas", url: /modding/gotchas/ }
      - { title: "The tools folder", url: /modding/tools/ }
---

## It's a sandbox

You start with a working grain farm: a yard, three fields, wheat ready to cut and beans coming on. Everything past that is yours. Several homestead sites sit empty on purpose, waiting for whatever operation you want to build.

## Found a problem?

Report it on [GitHub Issues](https://github.com/smokewaterdev/FS25_Manvel_4X/issues). A copy of your `log.txt` (in `Documents/My Games/FarmingSimulator2025/`) is the most useful thing you can attach. What changed in each version is in the [changelog](https://github.com/smokewaterdev/FS25_Manvel_4X/blob/main/CHANGELOG.md).

## A note on AI

Claude (Anthropic) helped build a good share of Manvel: XML and Lua, GIANTS Editor wrangling, the traffic network, the soil and pricing pipelines, and drafts of these pages. Every change was reviewed and tested in-game before it shipped.
