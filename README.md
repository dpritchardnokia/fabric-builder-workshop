# Fabric-Builder partner workshop: lab environment

Run the workshop labs in your browser. Nothing to install, any Mac or Windows laptop.

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/dpritchardnokia/fabric-builder-workshop?quickstart=1)

Machine: 4 cores, 16 GB RAM. With a free personal GitHub account this uses about 16 of the
120 free core hours you get each month for a 4-hour workshop.

## Before the workshop (Lab 0, about 10 minutes)

1. Sign in to GitHub (create a free account at github.com if you don't have one).
2. Click **Open in GitHub Codespaces** above, then **Create codespace**. It opens VS Code in your browser.
3. In the terminal at the bottom, run:

   ```bash
   ./check.sh
   ```

   Every line should start with `OK`.
4. Close the browser tab. The codespace stops on its own after 30 minutes idle and is kept for later.
   On the day, reopen it from [github.com/codespaces](https://github.com/codespaces).

## On the day (Lab 5)

1. In Fabric-Builder, download the Containerlab export (Designer > Export) and the configs
   (Implementation > Config > SR Linux > Download all configs).
2. Drag both files from your laptop into the `exports` folder in the Explorer panel on the left.
3. In the terminal:

   ```bash
   ./build-lab.sh            # 8 switches
   ./build-lab.sh --light    # 4 switches, if the full lab is slow
   ./build-lab.sh --example  # the facilitator's example files, if yours don't work
   ```

4. Log in to a switch: `ssh admin@leaf-01` (password `NokiaSrl1!`).
5. When you're done: `containerlab destroy -t lab.clab.yml --cleanup`.

## What's in here

| File | Purpose |
| --- | --- |
| `.devcontainer/devcontainer.json` | Containerlab 0.83.0 dev container, 4 cores / 16 GB |
| `lab.env` | SR Linux image tag and the light-lab switch list |
| `check.sh` | Lab 0 check, pulls the SR Linux image |
| `build-lab.sh` | Builds the lab from your exports and deploys it |
| `fb2clab.py` | Joins the Designer topology and Implementation configs |
| `exports/` | Your Fabric-Builder files go here |
| `examples/` | The example design, plus the facilitator's fallback configs |

About cost: GitHub sets your Codespaces spending limit to $0 by default,
so a codespace stops instead of charging you when the free hours run out.
