---
title: Economy
parent: Playing Manvel
nav_order: 7
---

# Economy
{: .no_toc }

Every number that sets how Manvel pays, side by side with the base game and another popular US map, read straight from the files each one ships. [Prices and yields]({{ site.baseurl }}/play/prices/) explains where Manvel's numbers come from; this page is the full list.

1. TOC
{:toc}

## How to read it

- **Prices are on Hard**, the real-price setting. Normal pays 1.8× and Easy 3× for what you sell; contracts pay 1.1× on Normal and 1.2× on Easy. What you buy (seed, fertilizer, fuel) costs the same on every setting.
- **Sale prices are year averages.** Each crop's price moves through the year; these are the average of its twelve months.
- **Gross per acre** is the crop's base yield × 1.7 (a typically managed field: 85% of the full management bonus) × its year-average price. It leaves out costs.
- **% of base** is each map's number as a share of the base game's.
- **Another map** is a popular community map of the US Midwest, included for comparison. Where it doesn't set a number, it uses the base game's.
- Numbers as of {{ site.data.economy.generated }}.

{% for sec in site.data.economy.sections %}
## {{ sec.title }}

{% case sec.id %}
{% when "crop-gross-per-acre" %}What a typically managed acre brings in before costs, on Hard.
{% when "crop-price-per-unit" %}Sale price in the unit the crop is really sold in.
{% when "crop-yield" %}The crop file's base yield in liters per square meter. Soil and management move the real harvest from here.
{% when "crop-price" %}Sale price per liter, the game's own unit.
{% when "inputs" %}Buy prices. These aren't scaled by difficulty.
{% when "forage" %}Hay, silage, straw and the rest, per liter.
{% when "animal-products" %}What animals produce. The animals themselves are under [Scaled at load](#scaled-at-load).
{% when "greenhouse" %}Greenhouse crops, per liter.
{% when "production-outputs" %}A sample of production chain outputs. Each moves with what it's made from.
{% when "energy" %}Also what electric and methane vehicles pay to refuel, so these stay at base.
{% when "contracts" %}What a contract pays per hectare (wrapping per bale), before the difficulty bonus.
{% when "harvest-contracts-by-crop" %}Harvest contracts pay by crop.
{% when "scaled-at-load" %}What a map file can't set: animal prices, and crops and products that come with DLCs. Manvel's script multiplies them by these factors when the map loads; anything from a DLC you don't own is skipped.
{% endcase %}

{% if sec.id == "crop-gross-per-acre" %}
<div class="econ-bars" role="img" aria-label="Gross per acre on Hard by crop: base game, another map and Manvel">
  <div class="econ-legend"><span class="map-base">Base game</span><span class="map-other">Another map</span><span class="map-manvel">Manvel</span></div>
  {% for r in sec.rows %}
  <div class="econ-bar-row">
    <div class="econ-bar-label">{{ r.item }}</div>
    <div class="econ-bar-group">
      <div class="econ-bar map-base" style="width: {{ r.bar_base }}%"><span>{{ r.base }}</span></div>
      <div class="econ-bar map-other" style="width: {{ r.bar_other }}%"><span>{{ r.other }}</span></div>
      <div class="econ-bar map-manvel" style="width: {{ r.bar_manvel }}%"><span>{{ r.manvel }}</span></div>
    </div>
  </div>
  {% endfor %}
</div>
{% endif %}

<div class="table-wrapper econ">
<table>
  <thead>
    <tr>
      <th rowspan="2">Item</th>
      <th rowspan="2" class="map-base">Base game</th>
      <th colspan="2" class="map-other">Another map</th>
      <th colspan="2" class="map-manvel">Manvel</th>
    </tr>
    <tr>
      <th class="map-other">Value</th><th class="map-other">% of base</th>
      <th class="map-manvel">Value</th><th class="map-manvel">% of base</th>
    </tr>
  </thead>
  <tbody>
  {% for r in sec.rows %}
    <tr>
      <td class="item">{{ r.item }}<span class="unit">{{ r.unit }}</span>{% if r.note != "" %}<span class="note">{{ r.note }}</span>{% endif %}</td>
      <td class="num map-base">{{ r.base }}</td>
      <td class="num map-other">{{ r.other }}</td><td class="num map-other pct">{{ r.other_pct }}</td>
      <td class="num map-manvel">{{ r.manvel }}</td><td class="num map-manvel pct">{{ r.manvel_pct }}</td>
    </tr>
  {% endfor %}
  </tbody>
</table>
</div>


{% endfor %}
