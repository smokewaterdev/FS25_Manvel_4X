---
title: Dev journal
nav_order: 3
has_children: true
permalink: /journal/
---

# Dev journal

How Manvel got built, written up after the fact. Each page covers one system: what we were after, how it's done, and what went wrong on the way.

The short version of the method: start from real data wherever it exists (USDA soil survey, county land sales, OpenStreetMap, NDSU crop guidance), turn it into map data with a script so it can be rebuilt, and check the result in-game, because GIANTS Editor and FS25 are both very good at failing without telling you.

The scripts live in the repo's [`tools/`](https://github.com/smokewaterdev/FS25_Manvel_4X/tree/main/tools) folder. Each one has a README with the exact command to rerun it.
